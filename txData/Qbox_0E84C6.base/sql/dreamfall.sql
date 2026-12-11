CREATE TABLE IF NOT EXISTS `dreamfall_mail` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `sender_citizenid` VARCHAR(50) NOT NULL,
  `recipient_citizenid` VARCHAR(50) NOT NULL,
  `sender_name` VARCHAR(100) NOT NULL DEFAULT 'Unknown',
  `recipient_name` VARCHAR(100) NOT NULL DEFAULT 'Unknown',
  `subject` VARCHAR(100) NOT NULL,
  `message` TEXT NOT NULL,
  `is_read` TINYINT(1) NOT NULL DEFAULT 0,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_recipient_created` (`recipient_citizenid`, `created_at`),
  KEY `idx_sender_created` (`sender_citizenid`, `created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
