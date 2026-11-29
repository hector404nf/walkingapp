-- Premios canjeados con monedas. El catálogo (ids y precios) vive en api.ts.
create table if not exists user_rewards (
  user_id text not null,
  reward_id text not null,
  created_at timestamptz not null default now(),
  -- cada premio se compra una sola vez
  primary key (user_id, reward_id)
);
