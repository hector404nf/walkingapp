-- Nombre opcional de cada caminata y metas semanal/mensual propias.
-- Nulo = se deriva de la diaria (7× y 30×), como hasta ahora.
alter table walks add column if not exists name text;
alter table profiles add column if not exists weekly_goal int;
alter table profiles add column if not exists monthly_goal int;
