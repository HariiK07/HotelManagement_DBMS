-- HOTEL MANAGEMENT SYSTEM: DATABASE FEATURES
-- Run after 01_setup.sql using MySQL 8.0.16+.
USE hotel_management;

-- Keep the same room from being booked by overlapping active or completed
-- reservations. CANCELLED bookings do not block availability.
DELIMITER $$

CREATE TRIGGER trg_booking_before_insert
BEFORE INSERT ON BOOKINGS
FOR EACH ROW
BEGIN
    DECLARE v_capacity INT;
    DECLARE v_room_status VARCHAR(20);
    DECLARE v_conflicts INT DEFAULT 0;

    SELECT capacity, room_status INTO v_capacity, v_room_status
    FROM ROOMS
    WHERE room_id = NEW.room_id;

    IF v_room_status <> 'AVAILABLE' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Room is not available for booking';
    END IF;

    IF NEW.guests > v_capacity THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Guest count exceeds the selected room capacity';
    END IF;

    SELECT COUNT(*) INTO v_conflicts
    FROM BOOKINGS b
    WHERE b.room_id = NEW.room_id
      AND b.booking_status <> 'CANCELLED'
      AND NEW.check_in_date < b.check_out_date
      AND NEW.check_out_date > b.check_in_date;

    IF v_conflicts > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Room already has a booking for part of this date range';
    END IF;
END$$

CREATE TRIGGER trg_booking_before_update
BEFORE UPDATE ON BOOKINGS
FOR EACH ROW
BEGIN
    DECLARE v_capacity INT;
    DECLARE v_room_status VARCHAR(20);
    DECLARE v_conflicts INT DEFAULT 0;

    SELECT capacity, room_status INTO v_capacity, v_room_status
    FROM ROOMS
    WHERE room_id = NEW.room_id;

    -- Allow cancellation even when the room is no longer bookable.
    IF NEW.booking_status <> 'CANCELLED' THEN
        IF NEW.room_id <> OLD.room_id AND v_room_status <> 'AVAILABLE' THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Room is not available for booking';
        END IF;

        IF NEW.guests > v_capacity THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Guest count exceeds the selected room capacity';
        END IF;

        SELECT COUNT(*) INTO v_conflicts
        FROM BOOKINGS b
        WHERE b.room_id = NEW.room_id
          AND b.booking_id <> OLD.booking_id
          AND b.booking_status <> 'CANCELLED'
          AND NEW.check_in_date < b.check_out_date
          AND NEW.check_out_date > b.check_in_date;

        IF v_conflicts > 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Room already has a booking for part of this date range';
        END IF;
    END IF;
END$$

-- Create a booking inside a transaction. The room row is locked first so
-- two callers using this procedure cannot simultaneously reserve the same
-- room for overlapping dates. This is the supported booking entry point.
CREATE PROCEDURE sp_create_booking(
    IN p_customer_id INT,
    IN p_room_id INT,
    IN p_check_in DATE,
    IN p_check_out DATE,
    IN p_guests TINYINT UNSIGNED
)
BEGIN
    DECLARE v_customer_count INT DEFAULT 0;
    DECLARE v_room_count INT DEFAULT 0;
    DECLARE v_capacity INT;
    DECLARE v_rate DECIMAL(10,2);
    DECLARE v_room_status VARCHAR(20);
    DECLARE v_conflict_booking_id INT DEFAULT NULL;
    DECLARE v_booking_id INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_check_in IS NULL OR p_check_out IS NULL OR p_check_out <= p_check_in THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Check-out date must be after check-in date';
    END IF;

    IF p_guests IS NULL OR p_guests = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Guest count must be at least one';
    END IF;

    START TRANSACTION;

    SELECT COUNT(*) INTO v_customer_count
    FROM CUSTOMERS
    WHERE customer_id = p_customer_id;

    IF v_customer_count = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Customer does not exist';
    END IF;

    SELECT COUNT(*) INTO v_room_count
    FROM ROOMS
    WHERE room_id = p_room_id AND room_status = 'AVAILABLE';

    IF v_room_count = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Room does not exist or is not available for booking';
    END IF;

    SELECT capacity, nightly_rate, room_status
      INTO v_capacity, v_rate, v_room_status
    FROM ROOMS
    WHERE room_id = p_room_id
    FOR UPDATE;

    IF v_room_status <> 'AVAILABLE' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Room is not available for booking';
    END IF;

    IF p_guests > v_capacity THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Guest count exceeds the selected room capacity';
    END IF;

    -- Locking read (current read) checks the latest committed bookings after
    -- this procedure has acquired the room-row lock.
    SET v_conflict_booking_id = NULL;
    SELECT b.booking_id INTO v_conflict_booking_id
    FROM BOOKINGS b
    WHERE b.room_id = p_room_id
      AND b.booking_status <> 'CANCELLED'
      AND p_check_in < b.check_out_date
      AND p_check_out > b.check_in_date
    LIMIT 1
    FOR UPDATE;

    IF v_conflict_booking_id IS NOT NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Room is already booked for part of this date range';
    END IF;

    INSERT INTO BOOKINGS
        (customer_id, room_id, check_in_date, check_out_date,
         guests, booking_status, total_amount)
    VALUES
        (p_customer_id, p_room_id, p_check_in, p_check_out,
         p_guests, 'CONFIRMED', DATEDIFF(p_check_out, p_check_in) * v_rate);

    SET v_booking_id = LAST_INSERT_ID();
    COMMIT;

    SELECT v_booking_id AS booking_id,
           DATEDIFF(p_check_out, p_check_in) * v_rate AS total_amount,
           'CONFIRMED' AS booking_status;
END$$

DELIMITER ;

-- View that combines reservation details with successful payments and balance.
CREATE OR REPLACE VIEW v_booking_payment_summary AS
SELECT
    b.booking_id,
    c.customer_id,
    c.full_name AS customer_name,
    h.hotel_name,
    r.room_number,
    r.room_type,
    b.check_in_date,
    b.check_out_date,
    b.booking_status,
    b.total_amount,
    COALESCE(p.paid_amount, 0.00) AS paid_amount,
    b.total_amount - COALESCE(p.paid_amount, 0.00) AS balance_amount
FROM BOOKINGS b
JOIN CUSTOMERS c ON c.customer_id = b.customer_id
JOIN ROOMS r ON r.room_id = b.room_id
JOIN HOTEL h ON h.hotel_id = r.hotel_id
LEFT JOIN (
    SELECT booking_id, SUM(amount) AS paid_amount
    FROM PAYMENTS
    WHERE payment_status = 'COMPLETED'
    GROUP BY booking_id
) p ON p.booking_id = b.booking_id;
