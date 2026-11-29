// Uso: node --env-file=.env.local scripts/migrate.mjs db/0001_init.sql
import { readFileSync } from "node:fs";
import pg from "pg";

const file = process.argv[2];
if (!file) throw new Error("Falta el archivo .sql");

const client = new pg.Client({ connectionString: process.env.DATABASE_URL_UNPOOLED });
await client.connect();
try {
  await client.query(readFileSync(file, "utf8"));
  const { rows } = await client.query(
    "select table_name from information_schema.tables where table_schema = 'public' order by 1",
  );
  console.log("OK", file, "-> tablas:", rows.map((r) => r.table_name).join(", "));
} finally {
  await client.end();
}
