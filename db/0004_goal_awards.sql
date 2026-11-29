-- Premios por meta semanal y mensual: una sola vez por semana / por mes.
-- `since` es el lunes de la semana o el día 1 del mes que se premió.
create table if not exists goal_awards (
  user_id text not null,
  period text not null check (period in ('week', 'month')),
  since date not null,
  created_at timestamptz not null default now(),
  primary key (user_id, period, since)
);
