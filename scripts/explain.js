import { pool } from '../src/db.js';
import { reportSql } from '../src/repositories/reports.js';

try {
  await pool.transaction(async (db) => {
    await db.batch('SET SHOWPLAN_XML ON');
    try {
      for (const [name, statement, parameters] of [
        ['delivered revenue', reportSql.revenue, [null, null]],
        ['top products', reportSql.top_products, [null, null, 10]],
        ['customer history', reportSql.customer_history, [null, null, 10]],
      ]) {
        console.log(`\n${name}`);
        const result = await db.query(statement, parameters);
        for (const row of result.rows) console.log(Object.values(row)[0]);
      }
    } finally {
      await db.batch('SET SHOWPLAN_XML OFF');
    }
  });
} finally {
  await pool.end();
}
