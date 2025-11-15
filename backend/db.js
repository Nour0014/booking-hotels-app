// db.js
import pkg from 'pg';
const { Pool } = pkg;

export const pool = new Pool({
  user: 'postgres',       // PostgreSQL username
  host: 'localhost',      // your local server
  database: 'my_database',// the database you imported
  password: 'raoua123',        // <-- your actual password
  port: 5432,             // default PostgreSQL port
});
