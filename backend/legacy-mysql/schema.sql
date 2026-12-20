CREATE DATABASE IF NOT EXISTS fortbite_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE fortbite_db;

CREATE TABLE IF NOT EXISTS cafes (
  id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(160) NOT NULL,
  description TEXT NOT NULL,
  address VARCHAR(255) NOT NULL,
  latitude DECIMAL(10, 7) NOT NULL,
  longitude DECIMAL(10, 7) NOT NULL,
  image_url VARCHAR(500) NOT NULL DEFAULT '',
  has_wifi BOOLEAN NOT NULL DEFAULT FALSE,
  has_ac BOOLEAN NOT NULL DEFAULT FALSE,
  has_outdoor_seating BOOLEAN NOT NULL DEFAULT FALSE,
  is_vegan BOOLEAN NOT NULL DEFAULT FALSE,
  is_vegetarian BOOLEAN NOT NULL DEFAULT FALSE,
  is_halal BOOLEAN NOT NULL DEFAULT FALSE,
  is_gluten_free BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Vendor accounts are linked to the single cafe they manage (NULL for customers).
CREATE TABLE IF NOT EXISTS users (
  id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(120) NOT NULL,
  email VARCHAR(190) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  role ENUM('customer', 'vendor_admin') NOT NULL DEFAULT 'customer',
  cafe_id INT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_user_cafe FOREIGN KEY (cafe_id) REFERENCES cafes(id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS menu_items (
  id INT AUTO_INCREMENT PRIMARY KEY,
  cafe_id INT NOT NULL,
  name VARCHAR(160) NOT NULL,
  description TEXT NOT NULL,
  price_lkr DECIMAL(10, 2) NOT NULL,
  category ENUM('coffee', 'food', 'pastry', 'beverage') NOT NULL DEFAULT 'coffee',
  image_url VARCHAR(500) NULL,
  is_available BOOLEAN NOT NULL DEFAULT TRUE,
  is_vegan BOOLEAN NOT NULL DEFAULT FALSE,
  is_vegetarian BOOLEAN NOT NULL DEFAULT FALSE,
  is_halal BOOLEAN NOT NULL DEFAULT FALSE,
  is_gluten_free BOOLEAN NOT NULL DEFAULT FALSE,
  is_organic BOOLEAN NOT NULL DEFAULT FALSE,
  is_plastic_free BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_menu_cafe FOREIGN KEY (cafe_id) REFERENCES cafes(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS orders (
  id INT AUTO_INCREMENT PRIMARY KEY,
  order_uuid VARCHAR(64) NOT NULL UNIQUE,
  user_id VARCHAR(64) NOT NULL,
  cafe_id INT NOT NULL,
  cafe_name VARCHAR(160) NOT NULL,
  total_amount DECIMAL(10, 2) NOT NULL,
  status ENUM('pending', 'preparing', 'ready', 'completed', 'cancelled') NOT NULL DEFAULT 'pending',
  is_synced BOOLEAN NOT NULL DEFAULT TRUE,
  table_number VARCHAR(64) NULL,
  pickup_note VARCHAR(255) NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_order_cafe FOREIGN KEY (cafe_id) REFERENCES cafes(id) ON DELETE CASCADE,
  INDEX idx_orders_user (user_id),
  INDEX idx_orders_cafe_status (cafe_id, status)
);

CREATE TABLE IF NOT EXISTS order_items (
  id INT AUTO_INCREMENT PRIMARY KEY,
  order_uuid VARCHAR(64) NOT NULL,
  menu_item_id INT NOT NULL,
  name VARCHAR(160) NOT NULL,
  unit_price_lkr DECIMAL(10, 2) NOT NULL,
  quantity INT NOT NULL DEFAULT 1,
  note VARCHAR(255) NULL,
  CONSTRAINT fk_item_order FOREIGN KEY (order_uuid) REFERENCES orders(order_uuid) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS reviews (
  id INT AUTO_INCREMENT PRIMARY KEY,
  cafe_id INT NOT NULL,
  user_id INT NOT NULL,
  rating TINYINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
  comment TEXT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_review_cafe FOREIGN KEY (cafe_id) REFERENCES cafes(id) ON DELETE CASCADE,
  CONSTRAINT fk_review_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

INSERT INTO cafes (
  id, name, description, address, latitude, longitude, image_url,
  has_wifi, has_ac, has_outdoor_seating, is_vegan, is_vegetarian, is_halal, is_gluten_free
) VALUES
  (
    1,
    'Pedlar Street Roasters',
    'Single-origin Ceylon highland espresso, Alba cinnamon lattes, and plant-based pastries inside a restored Dutch townhouse.',
    '92 Pedlar Street, Galle Fort',
    6.0267000,
    80.2170000,
    '',
    TRUE, TRUE, FALSE, TRUE, TRUE, TRUE, TRUE
  ),
  (
    2,
    'Rampart Courtyard Cafe',
    'Shaded frangipani courtyard serving cardamom cold brew tonics, hopper bowls, and fresh coconut tarts.',
    '14 Rampart Street, Galle Fort',
    6.0255000,
    80.2161000,
    '',
    TRUE, FALSE, TRUE, FALSE, TRUE, TRUE, FALSE
  ),
  (
    3,
    'Lighthouse Espresso Bar',
    'Small-batch pour-overs overlooking the Utrecht Bastion and Galle Lighthouse.',
    '5 Church Street, Galle Fort',
    6.0249000,
    80.2193000,
    '',
    FALSE, TRUE, TRUE, TRUE, TRUE, FALSE, TRUE
  )
ON DUPLICATE KEY UPDATE name = VALUES(name);

INSERT INTO menu_items (
  id, cafe_id, name, description, price_lkr, category,
  is_available, is_vegan, is_vegetarian, is_halal, is_gluten_free, is_organic, is_plastic_free
) VALUES
  (1, 1, 'Ceylon Spiced Iced Coffee', 'Double espresso infused with Matale Alba cinnamon and jaggery.', 1250.00, 'coffee', TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE),
  (2, 1, 'Oat Milk Cardamom Cortado', 'Velvety oat microfoam over highland espresso and crushed green cardamom.', 1100.00, 'coffee', TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE),
  (3, 1, 'Coconut Jaggery Croissant', 'Flaky laminated pastry glazed with unrefined kitul treacle.', 950.00, 'pastry', TRUE, FALSE, TRUE, TRUE, FALSE, FALSE, TRUE),
  (4, 2, 'Rampart Cold Brew Tonic', '18-hour Kandy cold brew over artisanal tonic and lime peel.', 1350.00, 'beverage', TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE),
  (5, 2, 'Fort Heritage Egg Hopper', 'Crisp fermented rice-flour hopper with seeni sambol and katta sambol.', 1450.00, 'food', TRUE, FALSE, TRUE, TRUE, TRUE, FALSE, TRUE),
  (6, 3, 'Galle V60 Pour-Over', 'Single-estate Ratnapura light roast with citrus and honey notes.', 1400.00, 'coffee', TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE),
  (7, 1, 'Kithul Banana Bread', 'Red banana loaf with cashew crumble and kithul drizzle.', 750.00, 'pastry', TRUE, TRUE, TRUE, TRUE, FALSE, FALSE, TRUE),
  (8, 2, 'Vegetable Kottu Bowl', 'Chopped godamba roti tossed with leeks, carrot and curry gravy.', 1650.00, 'food', TRUE, FALSE, TRUE, TRUE, FALSE, FALSE, FALSE),
  (9, 2, 'Love Cake Slice', 'Semolina, cashew, pumpkin preserve and rose water.', 700.00, 'pastry', TRUE, FALSE, TRUE, TRUE, FALSE, FALSE, TRUE),
  (10, 3, 'Kurakkan Millet Cookie', 'Gluten-free finger-millet cookie with roasted sesame.', 450.00, 'pastry', TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE)
ON DUPLICATE KEY UPDATE name = VALUES(name);
