# WalkingApp

App de caminar hecha con Flutter: cuenta pasos (Health Connect), metas diaria/semanal/mensual, gamificación (XP, monedas, racha, premios, Pipo), caminata con mapa y ruta GPS, historial y recordatorios.

- `lib/` — app Flutter (Riverpod, go_router).
- `api.ts`, `db/`, `scripts/` — backend en Neon (Auth + Postgres + función `api`).
- `design/` — tableros del diseño (HTML).
- `test/` — pruebas; las `e2e_*` corren contra Neon con `--dart-define-from-file=env.json`.

Para correrla hacen falta `env.json` (`NEON_AUTH_URL`, `NEON_API_URL`), `.env.local` (Neon) y la clave de Google Maps en `android/local.properties` (`MAPS_API_KEY=`); ninguno se sube al repositorio.
