import { transaction } from '../db.js';
import { AppError, requireFound } from '../errors.js';
export async function adjustStock(id, quantity, actor) {
  return transaction(async (db) => {
    const p = requireFound(
      (await db.query('SELECT * FROM products WITH (UPDLOCK) WHERE id=@p1', [id])).rows[0],
    );
    if (p.stock + quantity < 0 || p.stock + quantity > 1000000)
      throw new AppError(409, 'Stock would be outside allowed bounds', 'STOCK_CONFLICT');
    const updated = (
      await db.query('UPDATE products SET stock=stock+@p1 OUTPUT inserted.* WHERE id=@p2', [
        quantity,
        id,
      ])
    ).rows[0];
    await db.query(
      "INSERT INTO inventory_movements(product_id,actor_id,quantity,reason) VALUES(@p1,@p2,@p3,'ADJUSTMENT')",
      [id, actor, quantity],
    );
    return updated;
  });
}
