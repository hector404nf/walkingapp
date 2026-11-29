import { attachDatabasePool } from "@neon/functions";
import { createRemoteJWKSet, jwtVerify } from "jose";
import { Pool } from "pg";

// Neon inyecta estas variables en la función desplegada.
const pool = new Pool({ connectionString: process.env.DATABASE_URL, max: 5 });
attachDatabasePool(pool);
const jwks = createRemoteJWKSet(new URL(process.env.NEON_AUTH_JWKS_URL!));
const issuer = new URL(process.env.NEON_AUTH_BASE_URL!).origin;

// La función es pública: la autenticación es el JWT de Neon Auth, no CORS.
const cors = {
  "access-control-allow-origin": "*",
  "access-control-allow-headers": "authorization, content-type",
  "access-control-allow-methods": "GET, POST, PUT, OPTIONS",
};
const json = (data: unknown, status = 200) =>
  new Response(JSON.stringify(data), {
    status,
    headers: { "content-type": "application/json", ...cors },
  });

// Reglas del juego: las aplica el servidor, la app solo muestra.
const GOAL_XP = 20;
const GOAL_COINS = 10;
const WALK_COINS = 5;
// Metas semanal (7× la diaria) y mensual (30× la diaria): una vez por periodo.
const WEEK_XP = 150;
const WEEK_COINS = 30;
const MONTH_XP = 600;
const MONTH_COINS = 100;
const walkXp = (distanceM: number) => Math.round(distanceM / 100) + 10;
// Catálogo de premios: el precio lo fija el servidor, nunca la app.
const REWARDS: Record<string, number> = { hat: 300, sunset: 500, explorer: 800 };

type User = { id: string; name: string; email: string };

async function userOf(req: Request): Promise<User | null> {
  const auth = req.headers.get("authorization");
  if (!auth?.toLowerCase().startsWith("bearer ")) return null;
  try {
    const { payload } = await jwtVerify(auth.slice(7), jwks, { issuer });
    if (!payload.sub) return null;
    return {
      id: payload.sub,
      name: String(payload.name ?? "Caminante").slice(0, 40),
      email: String(payload.email ?? ""),
    };
  } catch {
    return null;
  }
}

const ensureProfile = (u: User) =>
  pool.query(
    "insert into profiles (user_id, name) values ($1, $2) on conflict (user_id) do nothing",
    [u.id, u.name],
  );

async function profileOf(u: User) {
  await ensureProfile(u);
  const { rows } = await pool.query(
    `select p.name, p.xp, p.coins, p.streak, p.best_streak, p.daily_goal,
            coalesce(p.weekly_goal, p.daily_goal * 7) as week_goal,
            coalesce(p.monthly_goal, p.daily_goal * 30) as month_goal,
            p.last_goal_day::text as last_goal_day,
            coalesce((select sum(steps) from daily_steps where user_id = p.user_id), 0)::int as total_steps,
            (select count(*) from walks where user_id = p.user_id)::int as walks,
            coalesce((select sum(distance_m) from walks where user_id = p.user_id), 0)::int as total_distance_m,
            coalesce((select array_agg(reward_id) from user_rewards where user_id = p.user_id), '{}') as rewards
       from profiles p where p.user_id = $1`,
    [u.id],
  );
  return rows[0];
}

const int = (v: unknown, max: number, min = 0) =>
  Number.isInteger(v) && (v as number) >= min && (v as number) <= max
    ? (v as number)
    : null;

// ponytail: ruteo a mano para pocos endpoints; usar Hono si crece.
// ponytail: los pasos los informa la app (confianza en el cliente); validar contra otra fuente si hay premios reales.
export default {
  async fetch(req: Request): Promise<Response> {
    if (req.method === "OPTIONS") return new Response(null, { status: 204, headers: cors });

    const user = await userOf(req);
    if (!user) return json({ error: "unauthorized" }, 401);
    const { pathname } = new URL(req.url);

    try {
      if (pathname === "/me" && req.method === "GET") {
        return json(await profileOf(user));
      }

      if (pathname === "/redeem" && req.method === "POST") {
        const b = await req.json();
        const cost = typeof b.reward_id === "string" ? REWARDS[b.reward_id] : undefined;
        if (cost === undefined) return json({ error: "unknown reward" }, 400);
        await ensureProfile(user);
        // Todo o nada: si faltan monedas se deshace y el premio no queda comprado.
        const client = await pool.connect();
        try {
          await client.query("begin");
          const got = await client.query(
            "insert into user_rewards (user_id, reward_id) values ($1, $2) on conflict do nothing returning reward_id",
            [user.id, b.reward_id],
          );
          if (got.rowCount === 0) {
            await client.query("rollback");
            return json({ error: "already owned" }, 409);
          }
          const paid = await client.query(
            "update profiles set coins = coins - $2 where user_id = $1 and coins >= $2 returning coins",
            [user.id, cost],
          );
          if (paid.rowCount === 0) {
            await client.query("rollback");
            return json({ error: "not enough coins" }, 402);
          }
          await client.query("commit");
        } catch (e) {
          await client.query("rollback").catch(() => {});
          throw e;
        } finally {
          client.release();
        }
        return json(await profileOf(user));
      }

      if (pathname === "/me" && req.method === "DELETE") {
        // Borrar la cuenta pide la contraseña: un token robado (dura 15 min) no debe bastar.
        const b = await req.json().catch(() => ({}));
        if (typeof b.password !== "string" || b.password === "" || !user.email) {
          return json({ error: "password required" }, 400);
        }
        const check = await fetch(`${process.env.NEON_AUTH_BASE_URL}/sign-in/email`, {
          method: "POST",
          // Neon Auth exige Origin; localhost viene aprobado por defecto.
          headers: { "content-type": "application/json", origin: "http://localhost:3000" },
          body: JSON.stringify({ email: user.email, password: b.password }),
        });
        if (!check.ok) return json({ error: "wrong password" }, 403);

        // Todo o nada: o se borra todo lo de esta persona o no se borra nada.
        const client = await pool.connect();
        try {
          await client.query("begin");
          for (const t of ["walks", "daily_steps", "user_rewards", "goal_awards", "profiles"]) {
            await client.query(`delete from ${t} where user_id = $1`, [user.id]);
          }
          // Códigos de verificación de su correo (no tienen relación con el usuario).
          await client.query(
            "delete from neon_auth.verification where position(lower($1) in lower(identifier)) > 0",
            [user.email],
          );
          // Borra en cascada sus sesiones, cuentas, membresías e invitaciones.
          await client.query('delete from neon_auth."user" where id = $1', [user.id]);
          await client.query("commit");
        } catch (e) {
          await client.query("rollback").catch(() => {});
          throw e;
        } finally {
          client.release();
        }
        return json({ ok: true });
      }

      if (pathname === "/goal" && req.method === "PUT") {
        // { period: 'daily' | 'week' | 'month', goal } (o el viejo { daily_goal }).
        // goal null en semana/mes vuelve a derivarla de la diaria.
        const b = await req.json();
        const period: string = b.period ?? "daily";
        const range = { daily: [1_000, 100_000], week: [7_000, 700_000], month: [30_000, 3_000_000] }[
          period as "daily" | "week" | "month"
        ];
        if (!range) return json({ error: "invalid body" }, 400);
        const col = { daily: "daily_goal", week: "weekly_goal", month: "monthly_goal" }[
          period as "daily" | "week" | "month"
        ];
        const raw = b.goal !== undefined ? b.goal : b.daily_goal;
        const goal = raw === null && period !== "daily" ? null : int(raw, range[1], range[0]);
        if (goal === null && !(raw === null && period !== "daily")) {
          return json({ error: "invalid body" }, 400);
        }
        await ensureProfile(user);
        await pool.query(`update profiles set ${col} = $2 where user_id = $1`, [user.id, goal]);
        return json(await profileOf(user));
      }

      const one = pathname.match(/^\/walks\/([0-9a-f-]{36})$/);
      if (one && req.method === "GET") {
        // Solo si la caminata es del usuario del token.
        const { rows } = await pool.query(
          `select id, name, started_at, duration_s, distance_m, steps, route
             from walks where id = $1 and user_id = $2`,
          [one[1], user.id],
        );
        return rows[0] ? json(rows[0]) : json({ error: "not found" }, 404);
      }

      if (one && req.method === "DELETE") {
        // Los puntos ya ganados se quedan: borrar una caminata no quita XP ni monedas.
        const r = await pool.query("delete from walks where id = $1 and user_id = $2", [one[1], user.id]);
        return r.rowCount ? json({ ok: true }) : json({ error: "not found" }, 404);
      }

      if (one && req.method === "PUT") {
        const b = await req.json();
        const name = typeof b.name === "string" ? b.name.trim().slice(0, 40) || null : null;
        const r = await pool.query("update walks set name = $3 where id = $1 and user_id = $2", [
          one[1],
          user.id,
          name,
        ]);
        return r.rowCount ? json({ ok: true }) : json({ error: "not found" }, 404);
      }

      if (pathname === "/walks" && req.method === "GET") {
        const { rows } = await pool.query(
          // route: ~30 puntos repartidos, solo para la miniatura de la lista.
          `select id, name, started_at, duration_s, distance_m, steps,
                  coalesce((select jsonb_agg(e order by ord)
                              from jsonb_array_elements(w.route) with ordinality t(e, ord)
                             where (ord - 1) % greatest(1, jsonb_array_length(w.route) / 30) = 0), '[]'::jsonb) as route
             from walks w where user_id = $1 order by started_at desc limit 30`,
          [user.id],
        );
        return json(rows);
      }

      if (pathname === "/walks" && req.method === "POST") {
        const b = await req.json();
        const startedAt = new Date(b.started_at);
        const duration = int(b.duration_s, 86_400);
        const distance = int(b.distance_m, 1_000_000);
        const steps = int(b.steps, 1_000_000);
        const route = b.route;
        const routeOk =
          Array.isArray(route) &&
          route.length <= 20_000 &&
          route.every(
            (p: unknown) =>
              Array.isArray(p) && p.length === 2 && p.every((n) => typeof n === "number"),
          );
        if (isNaN(startedAt.getTime()) || duration === null || distance === null || steps === null || !routeOk) {
          return json({ error: "invalid body" }, 400);
        }
        const { rows } = await pool.query(
          `insert into walks (user_id, started_at, duration_s, distance_m, steps, route)
           values ($1, $2, $3, $4, $5, $6)
           on conflict (user_id, started_at) do nothing
           returning id`,
          [user.id, startedAt.toISOString(), duration, distance, steps, JSON.stringify(route)],
        );
        const duplicate = rows.length === 0;
        let xp = 0;
        // El premio se da solo la primera vez: reenviar la misma caminata no suma de nuevo.
        if (!duplicate) {
          xp = walkXp(distance);
          await ensureProfile(user);
          await pool.query(
            "update profiles set xp = xp + $2, coins = coins + $3 where user_id = $1",
            [user.id, xp, WALK_COINS],
          );
        }
        return json({ id: rows[0]?.id ?? null, duplicate, xp }, 201);
      }

      if (pathname === "/steps" && req.method === "PUT") {
        const b = await req.json();
        const steps = int(b.steps, 1_000_000);
        if (
          typeof b.day !== "string" ||
          !/^\d{4}-\d{2}-\d{2}$/.test(b.day) ||
          isNaN(Date.parse(b.day)) ||
          steps === null
        ) {
          return json({ error: "invalid body" }, 400);
        }
        // Solo pasos de hoy (±1 día por zona horaria): así nadie infla semanas o meses ya cerrados.
        const inWindow = await pool.query(
          "select $1::date between current_date - 1 and current_date + 1 as ok",
          [b.day],
        );
        if (!inWindow.rows[0].ok) return json({ error: "day out of range" }, 400);
        await ensureProfile(user);
        await pool.query(
          `insert into daily_steps (user_id, day, steps) values ($1, $2, $3)
           on conflict (user_id, day) do update set steps = greatest(daily_steps.steps, excluded.steps)`,
          [user.id, b.day, steps],
        );
        // Meta cumplida: premio y racha, una sola vez por día. Solo hoy (±1 día por zona horaria).
        const { rows } = await pool.query(
          `update profiles set
             streak = case when last_goal_day = $2::date - 1 then streak + 1 else 1 end,
             best_streak = greatest(best_streak, case when last_goal_day = $2::date - 1 then streak + 1 else 1 end),
             xp = xp + $4, coins = coins + $5, last_goal_day = $2::date
           where user_id = $1 and daily_goal <= $3
             and $2::date between current_date - 1 and current_date + 1
             and (last_goal_day is null or last_goal_day < $2::date)
           returning streak`,
          [user.id, b.day, steps, GOAL_XP, GOAL_COINS],
        );
        // Metas semanal y mensual: se suman los pasos del periodo y se premia una sola vez.
        const {
          rows: [t],
        } = await pool.query(
          `select
             coalesce(sum(s.steps) filter (where s.day >= date_trunc('week', $2::date)
               and s.day < date_trunc('week', $2::date) + interval '7 days'), 0)::int as week,
             coalesce(sum(s.steps) filter (where s.day >= date_trunc('month', $2::date)
               and s.day < date_trunc('month', $2::date) + interval '1 month'), 0)::int as month,
             (select coalesce(weekly_goal, daily_goal * 7) from profiles where user_id = $1) as wgoal,
             (select coalesce(monthly_goal, daily_goal * 30) from profiles where user_id = $1) as mgoal
           from daily_steps s where s.user_id = $1`,
          [user.id, b.day],
        );
        // Un solo comando: el registro del premio y los puntos van juntos o no van.
        const award = async (
          period: "week" | "month",
          total: number,
          goal: number,
          xp: number,
          coins: number,
        ) => {
          if (total < goal) return false;
          const r = await pool.query(
            `with a as (
               insert into goal_awards (user_id, period, since)
               values ($1, $2::text, date_trunc($2::text, $3::date)::date)
               on conflict do nothing returning 1)
             update profiles set xp = xp + $4, coins = coins + $5
              where user_id = $1 and exists (select 1 from a)`,
            [user.id, period, b.day, xp, coins],
          );
          return (r.rowCount ?? 0) > 0;
        };
        const weekReached = await award("week", t.week, t.wgoal, WEEK_XP, WEEK_COINS);
        const monthReached = await award("month", t.month, t.mgoal, MONTH_XP, MONTH_COINS);
        return json({ ok: true, goalReached: rows.length > 0, weekReached, monthReached });
      }

      return json({ error: "not found" }, 404);
    } catch (e) {
      console.error(e);
      return json({ error: "server error" }, 500);
    }
  },
};
