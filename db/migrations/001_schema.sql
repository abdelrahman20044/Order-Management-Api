CREATE TABLE users (
 id uniqueidentifier PRIMARY KEY DEFAULT NEWID(),
 name nvarchar(100) NOT NULL,
 email nvarchar(254) COLLATE Latin1_General_100_BIN2 NOT NULL UNIQUE CHECK (email = lower(email)),
 password_hash varchar(60) NOT NULL,
 role varchar(8) COLLATE Latin1_General_100_BIN2 NOT NULL DEFAULT 'customer' CHECK(role IN ('customer','admin')),
 created_at datetime2(7) NOT NULL DEFAULT SYSUTCDATETIME()
);
CREATE TABLE categories (
 id uniqueidentifier PRIMARY KEY DEFAULT NEWID(),
 name nvarchar(100) COLLATE Latin1_General_100_BIN2 NOT NULL UNIQUE,
 active bit NOT NULL DEFAULT 1
);
CREATE TABLE products (
 id uniqueidentifier PRIMARY KEY DEFAULT NEWID(),
 category_id uniqueidentifier NOT NULL REFERENCES categories(id),
 name nvarchar(150) NOT NULL,
 description nvarchar(max) NOT NULL DEFAULT '',
 price_cents integer NOT NULL CHECK(price_cents BETWEEN 1 AND 100000000),
 stock integer NOT NULL DEFAULT 0 CHECK(stock BETWEEN 0 AND 1000000),
 active bit NOT NULL DEFAULT 1,
 created_at datetime2(7) NOT NULL DEFAULT SYSUTCDATETIME()
);
CREATE TABLE orders (
 id uniqueidentifier PRIMARY KEY DEFAULT NEWID(),
 user_id uniqueidentifier NOT NULL REFERENCES users(id),
 status varchar(10) COLLATE Latin1_General_100_BIN2 NOT NULL DEFAULT 'PENDING' CHECK(status IN ('PENDING','CONFIRMED','SHIPPED','DELIVERED','CANCELLED')),
 total_cents bigint NOT NULL CHECK(total_cents BETWEEN 1 AND 10000000000000),
 history nvarchar(max) NOT NULL DEFAULT '[{"status":"PENDING"}]' CHECK(ISJSON(history, ARRAY)=1),
 created_at datetime2(7) NOT NULL DEFAULT SYSUTCDATETIME(),
 updated_at datetime2(7) NOT NULL DEFAULT SYSUTCDATETIME()
);
CREATE TABLE order_items (
 id uniqueidentifier PRIMARY KEY DEFAULT NEWID(),
 order_id uniqueidentifier NOT NULL REFERENCES orders(id),
 product_id uniqueidentifier NOT NULL REFERENCES products(id),
 product_name nvarchar(150) NOT NULL,
 quantity integer NOT NULL CHECK(quantity BETWEEN 1 AND 100),
 unit_price_cents integer NOT NULL CHECK(unit_price_cents BETWEEN 1 AND 100000000),
 UNIQUE(order_id,product_id)
);
CREATE TABLE inventory_movements (
 id uniqueidentifier PRIMARY KEY DEFAULT NEWID(),
 product_id uniqueidentifier NOT NULL REFERENCES products(id),
 order_id uniqueidentifier REFERENCES orders(id),
 actor_id uniqueidentifier NOT NULL REFERENCES users(id),
 quantity integer NOT NULL CHECK(quantity <> 0),
 reason varchar(12) COLLATE Latin1_General_100_BIN2 NOT NULL CHECK(reason IN ('SALE','CANCELLATION','ADJUSTMENT')),
 created_at datetime2(7) NOT NULL DEFAULT SYSUTCDATETIME(),
 CHECK ((reason='SALE' AND order_id IS NOT NULL AND quantity<0) OR (reason='CANCELLATION' AND order_id IS NOT NULL AND quantity>0) OR (reason='ADJUSTMENT' AND order_id IS NULL))
);
CREATE TABLE refresh_tokens (
 id uniqueidentifier PRIMARY KEY DEFAULT NEWID(),
 user_id uniqueidentifier NOT NULL REFERENCES users(id),
 token_hash char(64) COLLATE Latin1_General_100_BIN2 NOT NULL UNIQUE,
 family_id uniqueidentifier NOT NULL,
 expires_at datetime2(7) NOT NULL,
 revoked_at datetime2(7),
 created_at datetime2(7) NOT NULL DEFAULT SYSUTCDATETIME()
);
CREATE INDEX products_category_idx ON products(category_id);
CREATE INDEX products_active_price_idx ON products(price_cents,id) WHERE active = 1;
CREATE INDEX orders_user_date_idx ON orders(user_id,created_at DESC,id);
CREATE INDEX orders_status_date_idx ON orders(status,created_at,id);
CREATE INDEX order_items_product_idx ON order_items(product_id);
CREATE INDEX inventory_product_date_idx ON inventory_movements(product_id,created_at DESC);
-- SQL Server treats NULL as a value in unique indexes. Adjustments may repeat.
CREATE UNIQUE INDEX inventory_order_product_reason_idx
 ON inventory_movements(order_id,product_id,reason) WHERE order_id IS NOT NULL;
CREATE INDEX inventory_actor_idx ON inventory_movements(actor_id);
CREATE INDEX refresh_user_idx ON refresh_tokens(user_id);
CREATE INDEX refresh_family_idx ON refresh_tokens(family_id);
CREATE UNIQUE INDEX refresh_live_family_idx ON refresh_tokens(family_id) WHERE revoked_at IS NULL;
CREATE INDEX refresh_expiry_idx ON refresh_tokens(expires_at);
