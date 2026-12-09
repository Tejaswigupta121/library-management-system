-- =============================================================
-- 08_views.sql
-- Project : Library Management Database
-- Purpose : Creates reusable VIEWS - "saved queries" that can be
--           used later like a normal table.
-- Run    : AFTER 03_insert_sample_data.sql
-- =============================================================

USE library_management;

-- A VIEW does not store data. It stores the SQL statement and
-- runs it every time you query the view, so it is always up to
-- date with the tables underneath.


-- -------------------------------------------------------------
-- VIEW 1 : v_available_books
-- Purpose : the catalogue a member sees - only books you can
--           borrow right now.
-- -------------------------------------------------------------
CREATE OR REPLACE VIEW v_available_books AS
SELECT b.book_id,
       b.title,
       a.author_name,
       b.category,
       b.publication_year,
       b.available_copies,
       b.total_copies
FROM books b
INNER JOIN authors a ON b.author_id = a.author_id
WHERE b.available_copies > 0;


-- -------------------------------------------------------------
-- VIEW 2 : v_overdue_books
-- Purpose : the "must chase" list for the librarian.
-- -------------------------------------------------------------
CREATE OR REPLACE VIEW v_overdue_books AS
SELECT br.borrow_id,
       m.member_name,
       m.phone,
       b.title,
       br.borrow_date,
       br.due_date,
       DATEDIFF(CURDATE(), br.due_date) AS days_late
FROM borrow_records br
INNER JOIN books   b ON br.book_id   = b.book_id
INNER JOIN members m ON br.member_id = m.member_id
WHERE br.return_date IS NULL
  AND br.due_date < CURDATE();


-- -------------------------------------------------------------
-- VIEW 3 : v_member_borrowing_summary
-- Purpose : one row per member with how much they borrow.
--           LEFT JOIN keeps members with 0 loans in the list.
-- -------------------------------------------------------------
CREATE OR REPLACE VIEW v_member_borrowing_summary AS
SELECT m.member_id,
       m.member_name,
       m.email,
       m.registration_date,
       COUNT(br.borrow_id)                             AS total_borrows,
       COUNT(br.return_date)                           AS books_returned,
       COUNT(br.borrow_id) - COUNT(br.return_date)     AS books_still_out,
       SUM(CASE WHEN br.return_date IS NULL
                 AND br.due_date < CURDATE()
                THEN 1 ELSE 0 END)                     AS overdue_books
FROM members m
LEFT JOIN borrow_records br ON m.member_id = br.member_id
GROUP BY m.member_id, m.member_name, m.email, m.registration_date;


-- -------------------------------------------------------------
-- VIEW 4 : v_book_borrowing_stats
-- Purpose : every book with its loan counter (0 for books that
--           were never borrowed).
-- -------------------------------------------------------------
CREATE OR REPLACE VIEW v_book_borrowing_stats AS
SELECT b.book_id,
       b.title,
       b.category,
       a.author_name,
       b.total_copies,
       b.available_copies,
       COUNT(br.borrow_id)                          AS times_borrowed,
       SUM(CASE WHEN br.return_date IS NULL
                THEN 1 ELSE 0 END)                  AS copies_out_now,
       ROUND(AVG(DATEDIFF(br.return_date, br.borrow_date)), 2) AS avg_borrow_days
FROM books b
INNER JOIN authors a       ON b.author_id   = a.author_id
LEFT  JOIN borrow_records br ON b.book_id   = br.book_id
GROUP BY b.book_id, b.title, b.category, a.author_name,
         b.total_copies, b.available_copies;


-- -------------------------------------------------------------
-- VIEW 5 : v_category_statistics
-- Purpose : one row per category - perfect for a dashboard.
--           The copies are summed in a subquery BEFORE joining
--           the loans, otherwise every loan would repeat the
--           copies of its book (join fan-out).
-- -------------------------------------------------------------
CREATE OR REPLACE VIEW v_category_statistics AS
SELECT s.category,
       s.number_of_titles,
       s.total_copies,
       COUNT(br.borrow_id)                 AS total_loans,
       SUM(CASE WHEN br.return_date IS NULL
                THEN 1 ELSE 0 END)         AS copies_out_now
FROM (
        SELECT category,
               COUNT(*)            AS number_of_titles,
               SUM(total_copies)   AS total_copies,
               SUM(available_copies) AS copies_on_shelf
        FROM books
        GROUP BY category
     ) AS s
INNER JOIN books b           ON b.category = s.category
LEFT  JOIN borrow_records br ON br.book_id  = b.book_id
GROUP BY s.category, s.number_of_titles, s.total_copies, s.copies_on_shelf;


-- =============================================================
-- USE THE VIEWS  (they are queried exactly like tables)
-- =============================================================

-- How many books can I borrow right now?
SELECT COUNT(*) AS available_titles FROM v_available_books;

-- Who must we call today?
SELECT member_name, phone, title, days_late
FROM v_overdue_books
ORDER BY days_late DESC;

-- Member report card
SELECT member_name, total_borrows, books_returned, books_still_out, overdue_books
FROM v_member_borrowing_summary
ORDER BY total_borrows DESC, member_name;

-- Books that were never borrowed
SELECT title, category, total_copies
FROM v_book_borrowing_stats
WHERE times_borrowed = 0
ORDER BY title;

-- Category dashboard
SELECT * FROM v_category_statistics ORDER BY total_loans DESC;
