-- Create and select database
CREATE DATABASE IF NOT EXISTS campus_ar
    DEFAULT CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE campus_ar;

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
SET FOREIGN_KEY_CHECKS = 0;

-- Drop tables if exist
DROP TABLE IF EXISTS user_favorites;
DROP TABLE IF EXISTS ar_content;
DROP TABLE IF EXISTS audit_logs;
DROP TABLE IF EXISTS user_sessions;
DROP TABLE IF EXISTS feedback;
DROP TABLE IF EXISTS locations;
DROP TABLE IF EXISTS users;

-- Users Table
CREATE TABLE IF NOT EXISTS users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    uuid CHAR(36) NOT NULL DEFAULT (UUID()),
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    contact VARCHAR(20),
    age INT,
    role VARCHAR(10) NOT NULL DEFAULT 'user',
    is_active TINYINT(1) DEFAULT 1,
    last_login DATETIME DEFAULT NULL,
    profile_picture VARCHAR(255) DEFAULT 'default.jpg',
    theme_preference VARCHAR(10) DEFAULT 'system',
    email_notifications TINYINT(1) DEFAULT 1,
    push_notifications TINYINT(1) DEFAULT 1,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uq_users_uuid (uuid),
    UNIQUE KEY uq_users_email (email),
    KEY idx_users_role (role, is_active)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

ALTER TABLE users
    ADD CONSTRAINT chk_users_age CHECK (age IS NULL OR (age >= 13 AND age <= 120)),
    ADD CONSTRAINT chk_users_role CHECK (role IN ('user','admin')),
    ADD CONSTRAINT chk_theme_pref CHECK (theme_preference IN ('light','dark','system'));

-- Locations Table
CREATE TABLE IF NOT EXISTS locations (
    id INT AUTO_INCREMENT PRIMARY KEY,
    uuid CHAR(36) NOT NULL DEFAULT (UUID()),
    name VARCHAR(100) NOT NULL,
    description TEXT,
    latitude DECIMAL(10,8) NOT NULL,
    longitude DECIMAL(11,8) NOT NULL,
    floor_level INT DEFAULT 0,
    building_name VARCHAR(100),
    is_public TINYINT(1) DEFAULT 1,
    created_by INT DEFAULT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    KEY idx_locations_coordinates (latitude, longitude),
    CONSTRAINT fk_locations_created_by FOREIGN KEY (created_by) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Feedback Table
CREATE TABLE IF NOT EXISTS feedback (
    id INT AUTO_INCREMENT PRIMARY KEY,
    uuid CHAR(36) NOT NULL DEFAULT (UUID()),
    user_id INT NOT NULL,
    message TEXT NOT NULL,
    rating INT NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'pending',
    response_message TEXT,
    responded_by INT DEFAULT NULL,
    responded_at DATETIME DEFAULT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    KEY idx_feedback_user (user_id),
    KEY idx_feedback_status (status),
    CONSTRAINT fk_feedback_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_feedback_responded_by FOREIGN KEY (responded_by) REFERENCES users(id) ON DELETE SET NULL,
    CONSTRAINT chk_feedback_rating CHECK (rating BETWEEN 1 AND 5),
    CONSTRAINT chk_feedback_status CHECK (status IN ('pending','reviewed','resolved','spam'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- AR Content Table
CREATE TABLE IF NOT EXISTS ar_content (
    id INT AUTO_INCREMENT PRIMARY KEY,
    uuid CHAR(36) NOT NULL DEFAULT (UUID()),
    location_id INT DEFAULT NULL,
    title VARCHAR(100) NOT NULL,
    description TEXT,
    content_type VARCHAR(50) NOT NULL,
    content_url TEXT NOT NULL,
    thumbnail_url TEXT,
    is_active TINYINT(1) DEFAULT 1,
    created_by INT DEFAULT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    KEY idx_ar_content_location (location_id),
    CONSTRAINT fk_ar_content_location FOREIGN KEY (location_id) REFERENCES locations(id) ON DELETE CASCADE,
    CONSTRAINT fk_ar_content_created_by FOREIGN KEY (created_by) REFERENCES users(id) ON DELETE SET NULL,
    CONSTRAINT chk_content_type CHECK (content_type IN ('3d_model','image','video','text','audio'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- User Favorites
CREATE TABLE IF NOT EXISTS user_favorites (
    user_id INT NOT NULL,
    content_id INT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id, content_id),
    CONSTRAINT fk_uf_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_uf_content FOREIGN KEY (content_id) REFERENCES ar_content(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- User Sessions
CREATE TABLE IF NOT EXISTS user_sessions (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    token VARCHAR(255) NOT NULL,
    ip_address VARCHAR(45),
    user_agent TEXT,
    expires_at DATETIME NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    last_accessed_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_sessions_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    KEY idx_sessions_user (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Audit Logs
CREATE TABLE IF NOT EXISTS audit_logs (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT DEFAULT NULL,
    action VARCHAR(50) NOT NULL,
    entity_type VARCHAR(50),
    entity_id INT,
    old_values JSON,
    new_values JSON,
    ip_address VARCHAR(45),
    user_agent TEXT,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_audit_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL,
    KEY idx_audit_logs_user (user_id),
    KEY idx_audit_logs_entity (entity_type, entity_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Indexes
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_role2 ON users(role, is_active);

SET FOREIGN_KEY_CHECKS = 1;

-- Insert admin user
INSERT INTO users (name, email, password_hash, role, is_active)
VALUES ('Admin','thakurnikee47@gmail.com',SHA2('dipendra981981',256),'admin',1)
ON DUPLICATE KEY UPDATE
    role='admin',
    is_active=1,
    updated_at=CURRENT_TIMESTAMP;

-- Triggers
DELIMITER $$

CREATE TRIGGER trg_users_updated_at
BEFORE UPDATE ON users
FOR EACH ROW BEGIN
    SET NEW.updated_at = CURRENT_TIMESTAMP;
END$$

CREATE TRIGGER trg_feedback_updated_at
BEFORE UPDATE ON feedback
FOR EACH ROW BEGIN
    SET NEW.updated_at = CURRENT_TIMESTAMP;
END$$

CREATE TRIGGER trg_locations_updated_at
BEFORE UPDATE ON locations
FOR EACH ROW BEGIN
    SET NEW.updated_at = CURRENT_TIMESTAMP;
END$$

CREATE TRIGGER trg_ar_content_updated_at
BEFORE UPDATE ON ar_content
FOR EACH ROW BEGIN
    SET NEW.updated_at = CURRENT_TIMESTAMP;
END$$

DELIMITER ;

-- Views
DROP VIEW IF EXISTS active_users;
CREATE VIEW active_users AS
SELECT id, name, email, role, last_login
FROM users
WHERE is_active = 1;

DROP VIEW IF EXISTS feedback_with_users;
CREATE VIEW feedback_with_users AS
SELECT 
    f.*,
    u.name AS user_name,
    u.email AS user_email,
    r.name AS responder_name
FROM feedback f
JOIN users u ON f.user_id = u.id
LEFT JOIN users r ON f.responded_by = r.id;

DROP VIEW IF EXISTS ar_content_with_location;
CREATE VIEW ar_content_with_location AS
SELECT 
    ac.*,
    l.name AS location_name,
    l.latitude,
    l.longitude,
    l.building_name,
    l.floor_level
FROM ar_content ac
JOIN locations l ON ac.location_id = l.id
WHERE ac.is_active = 1;

-- Stored procedures and functions
DELIMITER $$

-- get_nearby_locations
CREATE PROCEDURE get_nearby_locations(
    IN in_lat DECIMAL(10,8),
    IN in_lng DECIMAL(11,8),
    IN radius_km INT
)
BEGIN
    SELECT 
        l.id,
        l.name,
        (6371 * ACOS(
            COS(RADIANS(in_lat)) *
            COS(RADIANS(l.latitude)) *
            COS(RADIANS(l.longitude) - RADIANS(in_lng)) +
            SIN(RADIANS(in_lat)) *
            SIN(RADIANS(l.latitude))
        )) AS distance_km
    FROM locations l
    HAVING distance_km <= radius_km
    ORDER BY distance_km;
END$$

-- log_user_action
CREATE PROCEDURE log_user_action(
    IN p_user_id INT,
    IN p_action VARCHAR(50),
    IN p_entity_type VARCHAR(50),
    IN p_entity_id INT,
    IN p_old_values JSON,
    IN p_new_values JSON,
    IN p_ip_address VARCHAR(45),
    IN p_user_agent TEXT
)
BEGIN
    INSERT INTO audit_logs 
    (user_id, action, entity_type, entity_id, old_values, new_values, ip_address, user_agent)
    VALUES 
    (p_user_id, p_action, p_entity_type, p_entity_id, p_old_values, p_new_values, p_ip_address, p_user_agent);
END$$

-- verify_user_password
CREATE PROCEDURE verify_user_password(
    IN p_email VARCHAR(100),
    IN p_password VARCHAR(255)
)
BEGIN
    SELECT 
        u.id AS user_id,
        (u.password_hash = SHA2(p_password, 256)) AS is_valid
    FROM users u
    WHERE u.email = p_email;
END$$

-- update_last_login
CREATE PROCEDURE update_last_login(IN p_user_id INT)
BEGIN
    UPDATE users SET last_login = CURRENT_TIMESTAMP WHERE id = p_user_id;
END$$

-- get_user_favorites
CREATE PROCEDURE get_user_favorites(IN p_user_id INT)
BEGIN
    SELECT 
        ac.id AS content_id,
        ac.title,
        ac.description,
        ac.content_type,
        ac.content_url,
        l.name AS location_name
    FROM user_favorites uf
    JOIN ar_content ac ON uf.content_id = ac.id
    JOIN locations l ON ac.location_id = l.id
    WHERE uf.user_id = p_user_id
    ORDER BY uf.created_at DESC;
END$$

-- search_ar_content
CREATE PROCEDURE search_ar_content(
    IN p_search_term VARCHAR(100),
    IN p_content_type VARCHAR(50),
    IN p_location_id INT
)
BEGIN
    SELECT 
        ac.id,
        ac.title,
        ac.description,
        ac.content_type,
        ac.content_url,
        l.name AS location_name,
        (
            (ac.title LIKE CONCAT('%', p_search_term, '%')) +
            (ac.description LIKE CONCAT('%', p_search_term, '%')) +
            (l.name LIKE CONCAT('%', p_search_term, '%')) +
            (l.building_name LIKE CONCAT('%', p_search_term, '%'))
        ) AS relevance
    FROM ar_content ac
    JOIN locations l ON ac.location_id = l.id
    WHERE ac.is_active = 1
      AND (p_content_type IS NULL OR p_content_type = '' OR ac.content_type = p_content_type)
      AND (p_location_id IS NULL OR p_location_id = 0 OR ac.location_id = p_location_id)
      AND (
            ac.title LIKE CONCAT('%', p_search_term, '%') OR
            ac.description LIKE CONCAT('%', p_search_term, '%') OR
            l.name LIKE CONCAT('%', p_search_term, '%') OR
            l.building_name LIKE CONCAT('%', p_search_term, '%')
      )
    ORDER BY relevance DESC;
END$$

-- get_content_by_location
CREATE PROCEDURE get_content_by_location(
    IN p_latitude DECIMAL(10,8),
    IN p_longitude DECIMAL(11,8),
    IN p_radius_km INT
)
BEGIN
    SELECT 
        ac.id,
        ac.title,
        ac.description,
        ac.content_type,
        ac.content_url,
        l.name AS location_name,
        (6371 * ACOS(
            COS(RADIANS(p_latitude)) *
            COS(RADIANS(l.latitude)) *
            COS(RADIANS(l.longitude) - RADIANS(p_longitude)) +
            SIN(RADIANS(p_latitude)) *
            SIN(RADIANS(l.latitude))
        )) AS distance_km
    FROM ar_content ac
    JOIN locations l ON ac.location_id = l.id
    WHERE ac.is_active = 1
    HAVING distance_km <= p_radius_km
    ORDER BY distance_km;
END$$

-- get_user_activity_summary
CREATE FUNCTION get_user_activity_summary(p_user_id INT) RETURNS JSON
DETERMINISTIC
BEGIN
    RETURN JSON_OBJECT(
        'total_feedback', (SELECT COUNT(*) FROM feedback WHERE user_id = p_user_id),
        'favorite_content', (SELECT COUNT(*) FROM user_favorites WHERE user_id = p_user_id),
        'last_login', (SELECT last_login FROM users WHERE id = p_user_id),
        'account_created', (SELECT created_at FROM users WHERE id = p_user_id),
        'recent_activity', (
            SELECT JSON_ARRAYAGG(
                JSON_OBJECT('action', action, 'entity_type', entity_type, 'created_at', created_at)
            )
            FROM (
                SELECT action, entity_type, created_at
                FROM audit_logs
                WHERE user_id = p_user_id
                ORDER BY created_at DESC
                LIMIT 5
            ) AS t
        )
    );
END$$

DELIMITER ;

-- Comments
ALTER TABLE users COMMENT = 'Stores user account information';
ALTER TABLE locations COMMENT = 'Stores physical locations for AR content';
ALTER TABLE ar_content COMMENT = 'Stores AR content items linked to locations';
ALTER TABLE feedback COMMENT = 'Stores user feedback and support tickets';

ALTER TABLE users MODIFY COLUMN password_hash VARCHAR(255) COMMENT 'Hashed password (bcrypt recommended)';

