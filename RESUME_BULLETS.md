# Resume bullets (CAR framework)

- **Redesigned** the hotel database into a 7-table MySQL schema, separating customers, room reservations, facilities and booking-level payments; this supports repeat bookings and clearer relationships between records.
- **Implemented** a transaction-based booking procedure with triggers to validate room capacity and reject overlapping reservations, plus a payment-summary view to track amounts paid and outstanding balances.
- **Built** 10 SQL queries using multi-table joins, subqueries, `GROUP BY`/`HAVING`, CTEs and window functions to report room availability, booking history, hotel facilities and payment revenue.

Keep the technology label as **MySQL** only after running the scripts successfully in MySQL Workbench or another MySQL 8.0+ environment.
