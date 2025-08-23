-- EventHub Database Schema
-- Author: dulshanMMS
-- Created: 2025-08-17 05:37:48 UTC

CREATE DATABASE IF NOT EXISTS eventhub_db;
USE eventhub_db;

-- Users table
CREATE TABLE IF NOT EXISTS users (
    id VARCHAR(50) PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    role ENUM('user', 'admin') DEFAULT 'user',
    created_at VARCHAR(50) NOT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    INDEX idx_email (email),
    INDEX idx_role (role)
);

-- Events table
CREATE TABLE IF NOT EXISTS events (
    id VARCHAR(50) PRIMARY KEY,
    title VARCHAR(255) NOT NULL,
    description TEXT,
    category VARCHAR(100) NOT NULL,
    location VARCHAR(255) NOT NULL,
    date_time VARCHAR(50) NOT NULL,
    max_attendees INT NOT NULL,
    current_attendees INT DEFAULT 0,
    created_by VARCHAR(50) NOT NULL,
    created_at VARCHAR(50) NOT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    INDEX idx_category (category),
    INDEX idx_location (location),
    INDEX idx_date (date_time)
);

-- Event registrations table
CREATE TABLE IF NOT EXISTS event_registrations (
    id VARCHAR(50) PRIMARY KEY,
    user_id VARCHAR(50) NOT NULL,
    event_id VARCHAR(50) NOT NULL,
    registered_at VARCHAR(50) NOT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    UNIQUE KEY unique_registration (user_id, event_id),
    INDEX idx_user_id (user_id),
    INDEX idx_event_id (event_id)
);

-- Insert default admin user (password: admin123)
INSERT IGNORE INTO users (id, name, email, password, role, created_at) VALUES 
('admin-001', 'Admin User', 'admin@eventhub.com', 'eCrCJDIWbOdaFFZfBJnwBw==', 'admin', '2025-08-17T05:37:48Z');

-- Insert sample events
INSERT IGNORE INTO events (id, title, description, category, location, date_time, max_attendees, created_by, created_at) VALUES
('event-001', 'Community Garden Cleanup', 'Join us for a community garden cleanup event', 'community', 'Central Park', '2024-09-15T10:00:00Z', 50, 'admin-001', '2025-08-17T05:37:48Z'),
('event-002', 'Pottery Making Workshop', 'Learn the art of pottery making', 'workshop', 'Art Studio Downtown', '2024-09-20T14:00:00Z', 20, 'admin-001', '2025-08-17T05:37:48Z'),
('event-003', 'Tech Meetup: AI & ML', 'Discuss latest trends in AI and Machine Learning', 'technology', 'Tech Hub', '2024-09-25T18:00:00Z', 100, 'admin-001', '2025-08-17T05:37:48Z');