-- Preserve delivery history and mark fallback timestamps as estimates.
ALTER TABLE orders ADD delivered_at datetime2(7) NULL,
 delivered_at_estimated bit NOT NULL DEFAULT 0;
GO

WITH historical AS (
 SELECT o.id, h.event_at
 FROM orders o
 OUTER APPLY (
  SELECT MAX(CAST(SWITCHOFFSET(TRY_CONVERT(datetimeoffset(7), event.[at], 127), '+00:00') AS datetime2(7))) AS event_at
  FROM OPENJSON(o.history) WITH (status varchar(10), [at] nvarchar(100)) AS event
  WHERE event.status COLLATE Latin1_General_100_BIN2 = 'DELIVERED'
    AND (RIGHT(event.[at], 1) = 'Z' OR RIGHT(event.[at], 6) LIKE '[+-][0-9][0-9]:[0-9][0-9]')
 ) h
 WHERE o.status='DELIVERED'
)
UPDATE o SET delivered_at=COALESCE(h.event_at,o.updated_at),
 delivered_at_estimated=CASE WHEN h.event_at IS NULL THEN 1 ELSE 0 END
FROM orders o JOIN historical h ON o.id=h.id;

ALTER TABLE orders ADD CONSTRAINT orders_delivery_state_check CHECK (
 (status='DELIVERED' AND delivered_at IS NOT NULL) OR
 (status<>'DELIVERED' AND delivered_at IS NULL AND delivered_at_estimated=0)
);
CREATE INDEX orders_delivered_date_idx ON orders(delivered_at,id) WHERE status='DELIVERED';

-- A binary collation keeps case-sensitive key equality aligned with the application lock.
ALTER TABLE orders ADD idempotency_key varchar(128) COLLATE Latin1_General_100_BIN2 NULL,
 request_hash varchar(64) COLLATE Latin1_General_100_BIN2 NULL;
GO

ALTER TABLE orders ADD CONSTRAINT orders_idempotency_pair_check CHECK (
 (idempotency_key IS NULL AND request_hash IS NULL) OR
 (idempotency_key IS NOT NULL AND request_hash IS NOT NULL
  AND DATALENGTH(idempotency_key) BETWEEN 1 AND 128
  AND idempotency_key NOT LIKE '%[^A-Za-z0-9._-]%'
  AND DATALENGTH(request_hash)=64 AND request_hash NOT LIKE '%[^a-f0-9]%')
);
CREATE UNIQUE INDEX orders_user_idempotency_idx ON orders(user_id,idempotency_key)
 WHERE idempotency_key IS NOT NULL;
