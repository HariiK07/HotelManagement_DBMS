-- HOTEL MANAGEMENT SYSTEM
-- Target database: MySQL 8.0.16+
-- This script RESETS the project tables and sample data in hotel_management.
-- Do not run against a database containing data you need to keep.

CREATE DATABASE IF NOT EXISTS hotel_management;
USE hotel_management;

SET FOREIGN_KEY_CHECKS = 0;
DROP VIEW IF EXISTS v_booking_payment_summary;
DROP PROCEDURE IF EXISTS sp_create_booking;
DROP TRIGGER IF EXISTS trg_booking_before_insert;
DROP TRIGGER IF EXISTS trg_booking_before_update;
DROP TABLE IF EXISTS PAYMENTS;
DROP TABLE IF EXISTS BOOKINGS;
DROP TABLE IF EXISTS CUSTOMERS;
DROP TABLE IF EXISTS HOTEL_FACILITIES;
DROP TABLE IF EXISTS FACILITIES;
DROP TABLE IF EXISTS ROOMS;
DROP TABLE IF EXISTS HOTEL;
SET FOREIGN_KEY_CHECKS = 1;

-- One hotel can contain many rooms and offer many facilities.
CREATE TABLE HOTEL (
    hotel_id       INT AUTO_INCREMENT PRIMARY KEY,
    hotel_name     VARCHAR(100) NOT NULL,
    location       VARCHAR(150) NOT NULL,
    phone_number   VARCHAR(20),
    email          VARCHAR(120) UNIQUE
) ENGINE = InnoDB;

CREATE TABLE ROOMS (
    room_id        INT AUTO_INCREMENT PRIMARY KEY,
    hotel_id       INT NOT NULL,
    room_number    VARCHAR(10) NOT NULL,
    room_type      VARCHAR(40) NOT NULL,
    capacity       TINYINT UNSIGNED NOT NULL,
    nightly_rate   DECIMAL(10,2) NOT NULL,
    room_status    VARCHAR(20) NOT NULL DEFAULT 'AVAILABLE',
    CONSTRAINT uq_room_per_hotel UNIQUE (hotel_id, room_number),
    CONSTRAINT chk_room_capacity CHECK (capacity > 0),
    CONSTRAINT chk_room_rate CHECK (nightly_rate >= 0),
    CONSTRAINT chk_room_status CHECK (room_status IN ('AVAILABLE', 'MAINTENANCE')),
    CONSTRAINT fk_room_hotel FOREIGN KEY (hotel_id)
        REFERENCES HOTEL (hotel_id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE = InnoDB;

CREATE TABLE FACILITIES (
    facility_id    INT AUTO_INCREMENT PRIMARY KEY,
    facility_name  VARCHAR(60) NOT NULL UNIQUE,
    description    VARCHAR(255)
) ENGINE = InnoDB;

-- Bridge table: a hotel can offer many facilities, and a facility
-- (for example, a gym) can be offered by many hotels.
CREATE TABLE HOTEL_FACILITIES (
    hotel_id       INT NOT NULL,
    facility_id    INT NOT NULL,
    PRIMARY KEY (hotel_id, facility_id),
    CONSTRAINT fk_hf_hotel FOREIGN KEY (hotel_id)
        REFERENCES HOTEL (hotel_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_hf_facility FOREIGN KEY (facility_id)
        REFERENCES FACILITIES (facility_id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE = InnoDB;

CREATE TABLE CUSTOMERS (
    customer_id    INT AUTO_INCREMENT PRIMARY KEY,
    full_name      VARCHAR(100) NOT NULL,
    email          VARCHAR(120) NOT NULL UNIQUE,
    phone_number   VARCHAR(20) NOT NULL,
    address        VARCHAR(180)
) ENGINE = InnoDB;

-- A customer books a room for a date range. Keeping bookings separate from
-- customers allows one customer to make multiple bookings over time.
CREATE TABLE BOOKINGS (
    booking_id       INT AUTO_INCREMENT PRIMARY KEY,
    customer_id      INT NOT NULL,
    room_id          INT NOT NULL,
    check_in_date    DATE NOT NULL,
    check_out_date   DATE NOT NULL,
    booking_date     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    guests           TINYINT UNSIGNED NOT NULL,
    booking_status   VARCHAR(20) NOT NULL DEFAULT 'CONFIRMED',
    total_amount     DECIMAL(10,2) NOT NULL,
    CONSTRAINT chk_booking_dates CHECK (check_out_date > check_in_date),
    CONSTRAINT chk_booking_guests CHECK (guests > 0),
    CONSTRAINT chk_booking_status CHECK (
        booking_status IN ('CONFIRMED', 'CHECKED_IN', 'COMPLETED', 'CANCELLED')
    ),
    CONSTRAINT chk_booking_amount CHECK (total_amount >= 0),
    CONSTRAINT fk_booking_customer FOREIGN KEY (customer_id)
        REFERENCES CUSTOMERS (customer_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_booking_room FOREIGN KEY (room_id)
        REFERENCES ROOMS (room_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    INDEX idx_booking_room_dates (room_id, check_in_date, check_out_date),
    INDEX idx_booking_customer (customer_id),
    INDEX idx_booking_status (booking_status)
) ENGINE = InnoDB;

-- A booking can have multiple payments (for example, an advance and a balance).
CREATE TABLE PAYMENTS (
    payment_id       INT AUTO_INCREMENT PRIMARY KEY,
    booking_id       INT NOT NULL,
    payment_date     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    amount            DECIMAL(10,2) NOT NULL,
    payment_method    VARCHAR(20) NOT NULL,
    payment_status    VARCHAR(20) NOT NULL DEFAULT 'COMPLETED',
    CONSTRAINT chk_payment_amount CHECK (amount > 0),
    CONSTRAINT chk_payment_method CHECK (
        payment_method IN ('CASH', 'UPI', 'CARD', 'NET_BANKING')
    ),
    CONSTRAINT chk_payment_status CHECK (
        payment_status IN ('PENDING', 'COMPLETED', 'FAILED', 'REFUNDED')
    ),
    CONSTRAINT fk_payment_booking FOREIGN KEY (booking_id)
        REFERENCES BOOKINGS (booking_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    INDEX idx_payment_booking_date (booking_id, payment_date)
) ENGINE = InnoDB;

-- ---------------------------- SAMPLE DATA ----------------------------
INSERT INTO HOTEL (hotel_id, hotel_name, location, phone_number, email) VALUES
(1, 'Lakeview Residency', 'Banjara Hills, Hyderabad', '040-40001000', 'contact@lakeview.example');

INSERT INTO ROOMS (room_id, hotel_id, room_number, room_type, capacity, nightly_rate, room_status) VALUES
(1, 1, '101', 'SINGLE', 1, 2500.00, 'AVAILABLE'),
(2, 1, '102', 'DOUBLE', 2, 4000.00, 'AVAILABLE'),
(3, 1, '103', 'TRIPLE', 3, 5500.00, 'AVAILABLE'),
(4, 1, '201', 'DELUXE', 2, 6000.00, 'AVAILABLE'),
(5, 1, '202', 'SUITE', 3, 9000.00, 'AVAILABLE'),
(6, 1, '203', 'DOUBLE', 2, 4200.00, 'AVAILABLE'),
(7, 1, '301', 'SINGLE', 1, 2700.00, 'MAINTENANCE');

INSERT INTO FACILITIES (facility_id, facility_name, description) VALUES
(1, 'Swimming Pool', 'Outdoor swimming pool'),
(2, 'Gym', 'Fitness room for guests'),
(3, 'Spa', 'Spa and wellness services'),
(4, 'Restaurant', 'On-site restaurant'),
(5, 'Wi-Fi', 'Guest Wi-Fi access');

INSERT INTO HOTEL_FACILITIES (hotel_id, facility_id) VALUES
(1, 1), (1, 2), (1, 3), (1, 4), (1, 5);

-- The original sample customer names are retained, with clearly fictional
-- example email addresses and phone numbers for this coursework database.
INSERT INTO CUSTOMERS (customer_id, full_name, email, phone_number, address) VALUES
(1, 'Akaanksha', 'akaanksha@example.test', '9000000001', 'Nizamabad'),
(2, 'Radha', 'radha@example.test', '9000000002', 'Hyderabad'),
(3, 'Vivek', 'vivek@example.test', '9000000003', 'Warangal'),
(4, 'Pravar', 'pravar@example.test', '9000000004', 'Medak'),
(5, 'Alex', 'alex@example.test', '9000000005', 'Medak'),
(6, 'John', 'john@example.test', '9000000006', 'Nizamabad');

-- Sample stays are scheduled from January to March 2027. No room has
-- overlapping non-cancelled bookings in this seed data.
INSERT INTO BOOKINGS
(booking_id, customer_id, room_id, check_in_date, check_out_date, guests, booking_status, total_amount) VALUES
(1, 1, 1, '2027-01-10', '2027-01-12', 1, 'CONFIRMED', 5000.00),
(2, 2, 2, '2027-01-10', '2027-01-13', 2, 'CONFIRMED', 12000.00),
(3, 3, 3, '2027-01-12', '2027-01-15', 3, 'CONFIRMED', 16500.00),
(4, 4, 4, '2027-02-01', '2027-02-04', 2, 'CONFIRMED', 18000.00),
(5, 5, 5, '2027-01-15', '2027-01-17', 3, 'CONFIRMED', 18000.00),
(6, 6, 6, '2027-01-10', '2027-01-11', 2, 'CONFIRMED', 4200.00),
(7, 1, 6, '2027-03-01', '2027-03-03', 1, 'CONFIRMED', 8400.00);

INSERT INTO PAYMENTS (payment_id, booking_id, amount, payment_method, payment_status) VALUES
(1, 1, 5000.00, 'UPI', 'COMPLETED'),
(2, 2, 5000.00, 'CARD', 'COMPLETED'),
(3, 3, 16500.00, 'CASH', 'COMPLETED'),
(4, 4, 9000.00, 'UPI', 'COMPLETED'),
(5, 5, 18000.00, 'CARD', 'COMPLETED'),
(6, 6, 2000.00, 'CASH', 'COMPLETED'),
(7, 2, 2000.00, 'UPI', 'COMPLETED');
