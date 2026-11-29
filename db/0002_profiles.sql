-- Perfil de juego: XP, monedas, racha y meta diaria. Lo modifica solo la función api.ts.
create table if not exists profiles (
  user_id text primary key,
  name text not null default 'Caminante',
  xp int not null default 0 check (xp >= 0),
  coins int not null default 0 check (coins >= 0),
  streak int not null default 0 check (streak >= 0),
  best_streak int not null default 0 check (best_streak >= 0),
  daily_goal int not null default 10000 check (daily_goal between 1000 and 100000),
  -- último día en que se cumplió la meta (para la racha y para no premiar dos veces el mismo día)
  last_goal_day date
);
