-- MySQL schema for demo lakehouse source tables.
-- Includes watermark columns required for DuckDB polling/incremental sync:
--   created_at, updated_at (ON UPDATE)

CREATE DATABASE IF NOT EXISTS demo_db;
USE demo_db;

SET sql_mode = 'STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION';

-- A simple numbers helper table (0..99999) to generate large datasets fast.
DROP TABLE IF EXISTS numbers;
CREATE TABLE numbers (
  n INT NOT NULL PRIMARY KEY
) ENGINE=InnoDB;

-- Dimension tables
DROP TABLE IF EXISTS users;
CREATE TABLE users (
  id BIGINT NOT NULL PRIMARY KEY,
  name VARCHAR(128) NOT NULL,
  email VARCHAR(255) NOT NULL,
  country VARCHAR(64) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_users_email (email),
  KEY idx_users_updated_at (updated_at),
  KEY idx_users_created_at (created_at)
) ENGINE=InnoDB;

DROP TABLE IF EXISTS products;
CREATE TABLE products (
  id BIGINT NOT NULL PRIMARY KEY,
  sku VARCHAR(64) NOT NULL,
  name VARCHAR(255) NOT NULL,
  category VARCHAR(64) NOT NULL,
  price DECIMAL(10,2) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_products_sku (sku),
  KEY idx_products_updated_at (updated_at),
  KEY idx_products_created_at (created_at)
) ENGINE=InnoDB;

-- Fact tables
DROP TABLE IF EXISTS orders;
CREATE TABLE orders (
  id BIGINT NOT NULL PRIMARY KEY,
  user_id BIGINT NOT NULL,
  product_id BIGINT NOT NULL,
  status VARCHAR(32) NOT NULL,
  total_amount DECIMAL(10,2) NOT NULL,
  order_date DATE NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  KEY idx_orders_user_id (user_id),
  KEY idx_orders_product_id (product_id),
  KEY idx_orders_order_date (order_date),
  KEY idx_orders_updated_at (updated_at),
  CONSTRAINT fk_orders_user FOREIGN KEY (user_id) REFERENCES users(id),
  CONSTRAINT fk_orders_product FOREIGN KEY (product_id) REFERENCES products(id)
) ENGINE=InnoDB;

DROP TABLE IF EXISTS user_sessions;
CREATE TABLE user_sessions (
  id BIGINT NOT NULL PRIMARY KEY,
  user_id BIGINT NOT NULL,
  login_time TIMESTAMP NOT NULL,
  logout_time TIMESTAMP NULL,
  device VARCHAR(32) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  KEY idx_sessions_user_id (user_id),
  KEY idx_sessions_login_time (login_time),
  KEY idx_sessions_updated_at (updated_at),
  CONSTRAINT fk_sessions_user FOREIGN KEY (user_id) REFERENCES users(id)
) ENGINE=InnoDB;


