import { pool } from '../db.js';
export async function byEmail(email) {
  return (await pool.query('SELECT * FROM users WHERE email=@p1', [email])).rows[0];
}
export async function publicUser(id, db = pool) {
  return (await db.query('SELECT id,name,email,role FROM users WHERE id=@p1', [id])).rows[0];
}
export async function insert({ name, email, passwordHash }) {
  return (
    await pool.query(
      'INSERT INTO users(name,email,password_hash) OUTPUT inserted.id,inserted.name,inserted.email,inserted.role VALUES(@p1,@p2,@p3)',
      [name, email, passwordHash],
    )
  ).rows[0];
}
