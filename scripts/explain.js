import { pool } from '../src/db.js';
import { reportSql } from '../src/repositories/reports.js';

try {
  await pool.transaction(async (db) => {
    await db.batch('SET SHOWPLAN_XML ON');
    try {
      for (const [name, statement] of [
        ['delivered revenue', reportSql.revenue],
        ['top products', reportSql.top_products],
        ['customer history', reportSql.customer_history],
      ]) {
        // SHOWPLAN compiles plain batches. These examples use fixed bounds and a fixed limit.
        const example = statement
          .replaceAll('@p1', 'CAST(NULL AS datetime2(7))')
          .replaceAll('@p2', 'CAST(NULL AS datetime2(7))')
          .replaceAll('@p3', '10');
        const { recordset } = await db.batch(example);
        const plan = recordset?.[0] && Object.values(recordset[0])[0];
        if (typeof plan !== 'string' || !plan.includes('<ShowPlanXML')) {
          throw new Error(`No SQL Server execution plan returned for ${name}`);
        }
        console.log(`\n${name}\n${plan}`);
      }
    } finally {
      await db.batch('SET SHOWPLAN_XML OFF');
    }
  });
} finally {
  await pool.end();
}
