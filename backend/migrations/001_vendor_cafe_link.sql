-- Upgrade an existing fortbite_db created from the original schema.sql.
-- Fresh installs do not need this: schema.sql already contains these changes.
USE fortbite_db;

ALTER TABLE users
  ADD COLUMN cafe_id INT NULL AFTER role,
  ADD CONSTRAINT fk_user_cafe FOREIGN KEY (cafe_id) REFERENCES cafes(id) ON DELETE SET NULL;

ALTER TABLE orders
  ADD COLUMN updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  ADD INDEX idx_orders_user (user_id),
  ADD INDEX idx_orders_cafe_status (cafe_id, status);

-- Link vendor accounts that registered before this change to a cafe, e.g.:
-- UPDATE users SET cafe_id = 1 WHERE email = 'vendor@fortbite.lk';
