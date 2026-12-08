-- HOTEL MANAGEMENT SYSTEM: REPORTING AND PRACTICE QUERIES
-- Run 01_setup.sql and 02_database_features.sql first.
USE hotel_management;

-- 1. Find rooms available for a requested date range.
-- Change these two values before running the query.
SET @check_in = '2027-01-10';
SET @check_out = '2027-01-12';

SELECT r.room_id, h.hotel_name, r.room_number, r.room_type,
       r.capacity, r.nightly_rate
FROM ROOMS r
JOIN HOTEL h ON h.hotel_id = r.hotel_id
WHERE r.room_status = 'AVAILABLE'
  AND NOT EXISTS (
      SELECT 1
      FROM BOOKINGS b
      WHERE b.room_id = r.room_id
        AND b.booking_status <> 'CANCELLED'
        AND @check_in < b.check_out_date
        AND @check_out > b.check_in_date
  )
ORDER BY r.nightly_rate;

-- 2. Display each booking with customer, hotel and room information.
SELECT b.booking_id, c.full_name, h.hotel_name, r.room_number,
       b.check_in_date, b.check_out_date, b.booking_status, b.total_amount
FROM BOOKINGS b
JOIN CUSTOMERS c ON c.customer_id = b.customer_id
JOIN ROOMS r ON r.room_id = b.room_id
JOIN HOTEL h ON h.hotel_id = r.hotel_id
ORDER BY b.check_in_date;

-- 3. Find bookings with an outstanding balance using the view.
SELECT booking_id, customer_name, room_number,
       total_amount, paid_amount, balance_amount
FROM v_booking_payment_summary
WHERE balance_amount > 0
ORDER BY balance_amount DESC;

-- 4. Calculate completed payment revenue by hotel.
SELECT h.hotel_name, SUM(p.amount) AS total_revenue
FROM PAYMENTS p
JOIN BOOKINGS b ON b.booking_id = p.booking_id
JOIN ROOMS r ON r.room_id = b.room_id
JOIN HOTEL h ON h.hotel_id = r.hotel_id
WHERE p.payment_status = 'COMPLETED'
GROUP BY h.hotel_id, h.hotel_name
HAVING SUM(p.amount) > 0;

-- 5. Find customers who have made more than one booking.
SELECT c.customer_id, c.full_name, COUNT(b.booking_id) AS booking_count
FROM CUSTOMERS c
JOIN BOOKINGS b ON b.customer_id = c.customer_id
GROUP BY c.customer_id, c.full_name
HAVING COUNT(b.booking_id) > 1;

-- 6. List all facilities offered by each hotel.
SELECT h.hotel_name, f.facility_name, f.description
FROM HOTEL h
JOIN HOTEL_FACILITIES hf ON hf.hotel_id = h.hotel_id
JOIN FACILITIES f ON f.facility_id = hf.facility_id
ORDER BY h.hotel_name, f.facility_name;

-- 7. Find rooms that have never been booked.
SELECT r.room_id, r.room_number, r.room_type
FROM ROOMS r
LEFT JOIN BOOKINGS b ON b.room_id = r.room_id
WHERE b.booking_id IS NULL;

-- 8. Rank rooms by completed payment revenue (window function).
WITH room_revenue AS (
    SELECT r.room_id, r.room_number,
           COALESCE(SUM(CASE WHEN p.payment_status = 'COMPLETED'
                             THEN p.amount ELSE 0 END), 0) AS revenue
    FROM ROOMS r
    LEFT JOIN BOOKINGS b ON b.room_id = r.room_id
    LEFT JOIN PAYMENTS p ON p.booking_id = b.booking_id
    GROUP BY r.room_id, r.room_number
)
SELECT room_id, room_number, revenue,
       DENSE_RANK() OVER (ORDER BY revenue DESC) AS revenue_rank
FROM room_revenue;

-- 9. Monthly revenue with a running total (CTE + window function).
WITH monthly_revenue AS (
    SELECT DATE_FORMAT(p.payment_date, '%Y-%m') AS revenue_month,
           SUM(p.amount) AS revenue
    FROM PAYMENTS p
    WHERE p.payment_status = 'COMPLETED'
    GROUP BY DATE_FORMAT(p.payment_date, '%Y-%m')
)
SELECT revenue_month, revenue,
       SUM(revenue) OVER (ORDER BY revenue_month) AS running_revenue
FROM monthly_revenue
ORDER BY revenue_month;

-- 10. Example: create a booking through the transaction-safe procedure.
-- Run only once with a room/date range that is not already booked.
-- CALL sp_create_booking(1, 1, '2027-03-01', '2027-03-03', 1);
