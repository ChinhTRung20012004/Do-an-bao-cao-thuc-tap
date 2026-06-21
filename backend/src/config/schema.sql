SET NAMES utf8mb4;
SET time_zone = '+00:00';

CREATE TABLE IF NOT EXISTS users (
  id INT NOT NULL AUTO_INCREMENT,
  name VARCHAR(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  email VARCHAR(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  password VARCHAR(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  phone VARCHAR(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  role ENUM('chu_tro','nguoi_thue','admin') COLLATE utf8mb4_unicode_ci DEFAULT 'nguoi_thue',
  is_locked TINYINT(1) DEFAULT '0',
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS rooms (
  id INT NOT NULL AUTO_INCREMENT,
  owner_id INT NOT NULL,
  name VARCHAR(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  price DECIMAL(10,2) NOT NULL,
  status ENUM('da_thue','trong','bao_tri') COLLATE utf8mb4_unicode_ci DEFAULT 'trong',
  description TEXT COLLATE utf8mb4_unicode_ci,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY owner_id (owner_id),
  CONSTRAINT rooms_ibfk_1 FOREIGN KEY (owner_id) REFERENCES users (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS tenants (
  id INT NOT NULL AUTO_INCREMENT,
  user_id INT NOT NULL,
  room_id INT NOT NULL,
  contract_start DATE DEFAULT NULL,
  contract_end DATE DEFAULT NULL,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY user_id (user_id),
  KEY room_id (room_id),
  CONSTRAINT tenants_ibfk_1 FOREIGN KEY (user_id) REFERENCES users (id),
  CONSTRAINT tenants_ibfk_2 FOREIGN KEY (room_id) REFERENCES rooms (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS invoices (
  id INT NOT NULL AUTO_INCREMENT,
  room_id INT NOT NULL,
  tenant_id INT NOT NULL,
  amount DECIMAL(10,2) NOT NULL,
  month VARCHAR(7) COLLATE utf8mb4_unicode_ci NOT NULL,
  status ENUM('da_thu','chua_thu') COLLATE utf8mb4_unicode_ci DEFAULT 'chua_thu',
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY room_id (room_id),
  KEY tenant_id (tenant_id),
  CONSTRAINT invoices_ibfk_1 FOREIGN KEY (room_id) REFERENCES rooms (id),
  CONSTRAINT invoices_ibfk_2 FOREIGN KEY (tenant_id) REFERENCES tenants (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS notifications (
  id INT NOT NULL AUTO_INCREMENT,
  user_id INT DEFAULT NULL,
  title VARCHAR(200) COLLATE utf8mb4_unicode_ci NOT NULL,
  content TEXT COLLATE utf8mb4_unicode_ci,
  is_read TINYINT(1) DEFAULT '0',
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY user_id (user_id),
  CONSTRAINT notifications_ibfk_1 FOREIGN KEY (user_id) REFERENCES users (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS reports (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  sender VARCHAR(191) COLLATE utf8mb4_unicode_ci NOT NULL,
  content TEXT COLLATE utf8mb4_unicode_ci NOT NULL,
  status ENUM('cho_xu_ly','da_xu_ly') COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'cho_xu_ly',
  post_title VARCHAR(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  reported_user VARCHAR(191) COLLATE utf8mb4_unicode_ci NOT NULL,
  resolved_at DATETIME DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_reports_status (status),
  KEY idx_reports_created_at (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;