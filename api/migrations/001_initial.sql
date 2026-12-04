CREATE TABLE IF NOT EXISTS staff_users (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  full_name VARCHAR(160) NOT NULL,
  username VARCHAR(80) NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  role ENUM('admin', 'server', 'cook', 'cashier') NOT NULL,
  active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  UNIQUE KEY uq_staff_users_username (username),
  KEY ix_staff_users_active_role (active, role)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS staff_sessions (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  staff_user_id INT UNSIGNED NOT NULL,
  token_hash CHAR(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  expires_at DATETIME(3) NOT NULL,
  revoked_at DATETIME(3) NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  UNIQUE KEY uq_staff_sessions_token_hash (token_hash),
  KEY ix_staff_sessions_user_expiry (staff_user_id, expires_at),
  CONSTRAINT fk_staff_sessions_user FOREIGN KEY (staff_user_id)
    REFERENCES staff_users (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS dish_categories (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  name VARCHAR(120) NOT NULL,
  sort_order INT NOT NULL DEFAULT 0,
  PRIMARY KEY (id),
  UNIQUE KEY uq_dish_categories_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS catalog_items (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  category_id INT UNSIGNED NOT NULL,
  name VARCHAR(160) NOT NULL,
  description TEXT NOT NULL,
  price DECIMAL(12, 2) NOT NULL,
  available BOOLEAN NOT NULL DEFAULT TRUE,
  image_key VARCHAR(120) NOT NULL DEFAULT '',
  kind ENUM('dish', 'drink', 'side') NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY ix_catalog_items_category_available (category_id, available),
  CONSTRAINT fk_catalog_items_category FOREIGN KEY (category_id)
    REFERENCES dish_categories (id) ON DELETE RESTRICT,
  CONSTRAINT chk_catalog_items_price CHECK (price >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS floor_tables (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  number INT UNSIGNED NOT NULL,
  capacity SMALLINT UNSIGNED NOT NULL,
  status ENUM('free', 'occupied', 'reserved') NOT NULL DEFAULT 'free',
  PRIMARY KEY (id),
  UNIQUE KEY uq_floor_tables_number (number),
  CONSTRAINT chk_floor_tables_capacity CHECK (capacity > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS sale_orders (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  number VARCHAR(40) NOT NULL,
  type ENUM('dineIn', 'takeaway', 'delivery') NOT NULL,
  table_id INT UNSIGNED NULL,
  status ENUM('pending', 'confirmed', 'preparing', 'ready', 'served', 'cancelled', 'paid') NOT NULL,
  discount_percent DECIMAL(5, 2) NOT NULL DEFAULT 0,
  notes TEXT NOT NULL,
  customer_name VARCHAR(160) NOT NULL DEFAULT '',
  delivery_address VARCHAR(500) NOT NULL DEFAULT '',
  created_by INT UNSIGNED NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  stock_applied BOOLEAN NOT NULL DEFAULT FALSE,
  PRIMARY KEY (id),
  UNIQUE KEY uq_sale_orders_number (number),
  KEY ix_sale_orders_status_created (status, created_at),
  KEY ix_sale_orders_created_at (created_at),
  CONSTRAINT fk_sale_orders_table FOREIGN KEY (table_id)
    REFERENCES floor_tables (id) ON DELETE RESTRICT,
  CONSTRAINT fk_sale_orders_creator FOREIGN KEY (created_by)
    REFERENCES staff_users (id) ON DELETE RESTRICT,
  CONSTRAINT chk_sale_orders_discount CHECK (discount_percent >= 0 AND discount_percent <= 100)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS sale_lines (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  order_id INT UNSIGNED NOT NULL,
  menu_item_id INT UNSIGNED NOT NULL,
  item_name VARCHAR(160) NOT NULL,
  unit_price DECIMAL(12, 2) NOT NULL,
  quantity SMALLINT UNSIGNED NOT NULL,
  notes VARCHAR(500) NOT NULL DEFAULT '',
  PRIMARY KEY (id),
  KEY ix_sale_lines_order (order_id),
  KEY ix_sale_lines_menu_item (menu_item_id),
  CONSTRAINT fk_sale_lines_order FOREIGN KEY (order_id)
    REFERENCES sale_orders (id) ON DELETE CASCADE,
  CONSTRAINT fk_sale_lines_menu_item FOREIGN KEY (menu_item_id)
    REFERENCES catalog_items (id) ON DELETE RESTRICT,
  CONSTRAINT chk_sale_lines_unit_price CHECK (unit_price >= 0),
  CONSTRAINT chk_sale_lines_quantity CHECK (quantity > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS sale_payments (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  order_id INT UNSIGNED NOT NULL,
  method ENUM('cash', 'mobileMoney', 'card') NOT NULL,
  amount DECIMAL(12, 2) NOT NULL,
  cashier_id INT UNSIGNED NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  reference VARCHAR(120) NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_sale_payments_reference (reference),
  KEY ix_sale_payments_order_created (order_id, created_at),
  CONSTRAINT fk_sale_payments_order FOREIGN KEY (order_id)
    REFERENCES sale_orders (id) ON DELETE RESTRICT,
  CONSTRAINT fk_sale_payments_cashier FOREIGN KEY (cashier_id)
    REFERENCES staff_users (id) ON DELETE RESTRICT,
  CONSTRAINT chk_sale_payments_amount CHECK (amount > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS stock_items (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  name VARCHAR(160) NOT NULL,
  unit VARCHAR(32) NOT NULL,
  quantity DECIMAL(14, 3) NOT NULL DEFAULT 0,
  alert_threshold DECIMAL(14, 3) NOT NULL DEFAULT 0,
  PRIMARY KEY (id),
  UNIQUE KEY uq_stock_items_name (name),
  CONSTRAINT chk_stock_items_quantity CHECK (quantity >= 0),
  CONSTRAINT chk_stock_items_threshold CHECK (alert_threshold >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS stock_moves (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  ingredient_id INT UNSIGNED NOT NULL,
  direction ENUM('inbound', 'outbound') NOT NULL,
  quantity DECIMAL(14, 3) NOT NULL,
  reason VARCHAR(500) NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  user_id INT UNSIGNED NULL,
  PRIMARY KEY (id),
  KEY ix_stock_moves_ingredient_created (ingredient_id, created_at),
  CONSTRAINT fk_stock_moves_ingredient FOREIGN KEY (ingredient_id)
    REFERENCES stock_items (id) ON DELETE RESTRICT,
  CONSTRAINT fk_stock_moves_user FOREIGN KEY (user_id)
    REFERENCES staff_users (id) ON DELETE SET NULL,
  CONSTRAINT chk_stock_moves_quantity CHECK (quantity > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS recipe_lines (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  menu_item_id INT UNSIGNED NOT NULL,
  ingredient_id INT UNSIGNED NOT NULL,
  quantity DECIMAL(14, 3) NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_recipe_lines_item_ingredient (menu_item_id, ingredient_id),
  CONSTRAINT fk_recipe_lines_menu_item FOREIGN KEY (menu_item_id)
    REFERENCES catalog_items (id) ON DELETE CASCADE,
  CONSTRAINT fk_recipe_lines_ingredient FOREIGN KEY (ingredient_id)
    REFERENCES stock_items (id) ON DELETE RESTRICT,
  CONSTRAINT chk_recipe_lines_quantity CHECK (quantity > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS venue_settings (
  id TINYINT UNSIGNED NOT NULL,
  restaurant_name VARCHAR(160) NOT NULL,
  address VARCHAR(300) NOT NULL DEFAULT '',
  city VARCHAR(120) NOT NULL DEFAULT '',
  phone VARCHAR(40) NOT NULL DEFAULT '',
  currency CHAR(3) NOT NULL DEFAULT 'EUR',
  tax_rate DECIMAL(5, 2) NOT NULL DEFAULT 0,
  footer_note VARCHAR(500) NOT NULL DEFAULT '',
  PRIMARY KEY (id),
  CONSTRAINT chk_venue_settings_singleton CHECK (id = 1),
  CONSTRAINT chk_venue_settings_tax CHECK (tax_rate >= 0 AND tax_rate <= 100)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
