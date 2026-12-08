# Hotel Management System - SQL Database Project

A relational database project for managing hotel rooms, customers, bookings, facilities and payments. This updated version extends the original five-table coursework schema with a booking workflow, normalized relationships, integrity rules and reporting queries.

## Technology

- **Database:** MySQL 8.0.16 or later
- **Language:** SQL
- **Main concepts:** relational modelling, primary/foreign keys, constraints, joins, subqueries, aggregation, views, indexes, triggers, stored procedures, transactions and window functions

## Project structure

| File | Purpose |
|---|---|
| `01_setup.sql` | Creates the database and tables, then inserts sample data. It resets the project tables each time it is run. |
| `02_database_features.sql` | Adds booking-validation triggers, a transaction-based booking procedure and a payment-summary view. |
| `03_queries.sql` | Contains 10 reporting and practice queries, including availability, revenue, balances, CTEs and window functions. |
| `PROJECT_REPORT.pdf` | Updated report describing the implemented database. |
| `original_report.pdf` | Original report retained for reference; it describes the earlier five-table version. |

## Database design

The updated schema uses seven tables:

- `HOTEL`: hotel details.
- `ROOMS`: rooms belonging to a hotel, including type, capacity, rate and operational status.
- `FACILITIES`: the facility catalogue.
- `HOTEL_FACILITIES`: bridge table connecting hotels and facilities (many-to-many relationship).
- `CUSTOMERS`: customer contact details.
- `BOOKINGS`: one row for each room reservation, with check-in/check-out dates and booking status.
- `PAYMENTS`: one or more payments associated with a booking.

### Relationships

```text
HOTEL 1 ----- many ROOMS
HOTEL many ----- many FACILITIES (through HOTEL_FACILITIES)
CUSTOMERS 1 ----- many BOOKINGS
ROOMS 1 ----- many BOOKINGS
BOOKINGS 1 ----- many PAYMENTS
```

The booking table is important: a customer can make multiple reservations over time, and a room can be reserved by different customers on non-overlapping dates. Payments are linked to a booking rather than directly to a customer, so partial payments and booking balances can be tracked.

## Run the project

1. Install MySQL Server 8.0.16+ and open MySQL Workbench (or another MySQL client).
2. Open and execute `01_setup.sql`.
3. Execute `02_database_features.sql`.
4. Execute `03_queries.sql` to inspect the sample reports.
5. Change the date values in Query 1 to test other availability windows.

**Important:** `01_setup.sql` drops and recreates the project's tables. It is intended for a fresh coursework database and will delete existing data in the `hotel_management` project tables. Do not run it on data you need to preserve.

## Booking workflow

Use the stored procedure to add reservations:

```sql
CALL sp_create_booking(1, 1, '2027-03-01', '2027-03-03', 1);
```

The procedure checks that the customer and room exist, confirms that the room is bookable, validates guest capacity and dates, locks the room row, checks for overlapping bookings, calculates the room charge and inserts the reservation within a transaction. The triggers also reject over-capacity and overlapping bookings when rows are inserted or updated directly.

Use the procedure as the normal booking entry point. Its room-row lock serializes concurrent booking attempts for a room. The triggers provide an additional integrity check, but direct manual writes should not be used as a substitute for the procedure when concurrent booking requests are possible.

## Useful objects to explore

- `v_booking_payment_summary`: booking amount, successful amount paid and outstanding balance.
- `trg_booking_before_insert` and `trg_booking_before_update`: booking integrity checks.
- `sp_create_booking`: transaction-based booking operation.
- `idx_booking_room_dates`, `idx_booking_customer`, `idx_booking_status`, `idx_payment_booking_date`: indexes for common lookups and joins.

## What this project does not include

This is a database-focused project. It does not include a website, mobile app, user authentication, a live payment gateway, email/SMS notifications or a production deployment. The sample data is illustrative. These would be separate application/integration tasks.

## Resume description

- Redesigned a hotel-management database into a 7-table MySQL schema, separating customers, room reservations, hotel facilities and booking-level payments with primary/foreign keys and integrity constraints.
- Implemented transaction-based room booking with stored procedures and triggers to validate guest capacity and prevent overlapping reservations; added indexes and a payment-summary view to track outstanding balances.
- Wrote 10 SQL reports using multi-table joins, subqueries, aggregation, `HAVING`, CTEs and window functions to query room availability, booking history, facility listings and payment revenue.
