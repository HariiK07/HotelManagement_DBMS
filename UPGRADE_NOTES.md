# Upgrade notes

## What changed from the original version

1. **Added a BOOKINGS table.** The original schema stored a room directly in CUSTOMERS, which could not represent multiple stays by one customer or date-based room availability cleanly. Reservations now have check-in/check-out dates, guest count, status and total amount.
2. **Connected rooms to hotels.** Each room now references a hotel, and room numbers are unique within a hotel.
3. **Normalized hotel facilities.** Added HOTEL_FACILITIES as a bridge table so a hotel can offer multiple facilities without putting a facility foreign key in the customer record.
4. **Linked payments to bookings.** One reservation can now have multiple payments, making advance/partial payments and outstanding balances representable.
5. **Improved data types and constraints.** Phone numbers use VARCHAR instead of INT; rates and payment amounts use DECIMAL; unique, foreign-key and CHECK constraints validate important values.
6. **Added booking rules.** Triggers check guest capacity and date overlap. The stored procedure `sp_create_booking` validates the customer and room, locks the room row, checks for a conflicting reservation using a locking read, calculates the booking amount and commits the insert in a transaction.
7. **Added reporting features.** A view summarizes payments and balances; indexes support common lookups; 10 query examples demonstrate joins, availability checks, grouping, HAVING, CTEs and window functions.
8. **Rewrote project documentation.** README includes MySQL setup/run instructions and limitations. PROJECT_REPORT.pdf describes the updated implementation. The original report and ER diagram are retained under their original-reference filenames.

## Important scope boundary

The deliverable is the database layer only. It does not include a web interface, backend API, authentication or a live payment integration. The SQL scripts target MySQL 8.0.16+. The setup script resets the project tables and sample data, so do not run it on data that needs to be preserved.

## Verification status

The scripts were reviewed for consistency, but a MySQL server was not available in the working environment to execute them end-to-end. Run the three SQL files in order in a local MySQL 8.0.16+ instance and use the validation scenarios in PROJECT_REPORT.pdf to confirm behavior.
