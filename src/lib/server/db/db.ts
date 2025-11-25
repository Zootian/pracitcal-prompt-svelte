import { env } from "$env/dynamic/private";
import { drizzle } from "drizzle-orm/node-postgres";
import { Pool } from "pg";

if (!env.DATABASE_URL) throw new Error("DATABASE_URL is not set");

// Create a connection pool
const pool = new Pool({
  connectionString: env.DATABASE_URL,
  ssl: env.DATABASE_SSL === "true",
});

// Initialize Drizzle ORM
export const db = drizzle(pool);
