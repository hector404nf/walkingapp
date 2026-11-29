-- WalkingApp en Neon Postgres. user_id = "sub" del JWT de Neon Auth.
-- La función api.ts siempre filtra por el usuario del token.

create table if not exists daily_steps (
  user_id text not null,
  day date not null,
  steps int not null check (steps >= 0),
  primary key (user_id, day)
);

-- ponytail: ruta como jsonb [[lat,lng],...] sin simplificar; pasar a PostGIS + Douglas-Peucker cuando pese.
create table if not exists walks (
  id uuid primary key default gen_random_uuid(),
  user_id text not null,
  started_at timestamptz not null,
  duration_s int not null check (duration_s >= 0),
  distance_m int not null check (distance_m >= 0),
  steps int not null check (steps >= 0),
  route jsonb not null default '[]',
  -- reintentar una subida no duplica la caminata
  unique (user_id, started_at)
);
create index if not exists walks_user_started on walks (user_id, started_at desc);
