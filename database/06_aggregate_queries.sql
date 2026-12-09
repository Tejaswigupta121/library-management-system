-- =============================================================
-- 06_aggregate_queries.sql
-- Project : Library Management Database
-- Purpose : Aggregate functions (COUNT, SUM, AVG, MIN, MAX),
--           GROUP BY, HAVING, date functions and CASE used in
--           reports for the librarian.
-- Run    : AFTER 03_insert_sample_data.sql
-- =============================================================

USE library_management;


-- =============================================================
-- 1. AGGREGATE FUNCTIONS without GROUP BY (one single row)
-- =============================================================

-- -------------------------------------------------------------
-- Q1. How big is the library?
--     COUNT(*)      -> number of different titles
--     SUM(...)      -> total number of physical copies
--     AVG / MIN / MAX -> statistics about copies per title
-- -------------------------------------------------------------
SELECT COUNT(*)                         AS number_of_titles,
       SUM(total_copies)                AS total_copies_in_library,
       SUM(available_copies)            AS copies_on_shelf,
       ROUND(AVG(total_copies), 2)      AS avg_copies_per_title,
       MIN(total_copies)                AS min_copies_per_title,
       MAX(total_copies)                AS max_copies_per_title
FROM books;


-- -------------------------------------------------------------
-- Q2. Statistics about the loans themselves
-- -------------------------------------------------------------
SELECT COUNT(*)                                     AS total_loans,
       COUNT(return_date)                           AS loans_returned,
       COUNT(*) - COUNT(return_date)                AS loans_still_out,
       MIN(borrow_date)                             AS earliest_loan,
       MAX(borrow_date)                             AS latest_loan,
       ROUND(AVG(DATEDIFF(return_date, borrow_date)), 2) AS avg_loan_days
FROM borrow_records
WHERE return_date IS NOT NULL;


-- =============================================================
-- 2. GROUP BY + HAVING
--    GROUP BY creates one result row per group
--    HAVING filters those groups (WHERE filters rows first)
-- =============================================================

-- -------------------------------------------------------------
-- Q3. How many titles and copies does each category have?
-- -------------------------------------------------------------
SELECT category,
       COUNT(*)                AS number_of_titles,
       SUM(total_copies)       AS total_copies,
       SUM(available_copies)   AS copies_on_shelf
FROM books
GROUP BY category
ORDER BY total_copies DESC;


-- -------------------------------------------------------------
-- Q4. Categories that own MORE THAN 5 physical copies
--     (HAVING is used because we filter on an aggregate)
-- -------------------------------------------------------------
SELECT category,
       SUM(total_copies) AS total_copies
FROM books
GROUP BY category
HAVING SUM(total_copies) > 5
ORDER BY total_copies DESC;


-- -------------------------------------------------------------
-- Q5. Categories where at least 2 titles exist
-- -------------------------------------------------------------
SELECT category, COUNT(*) AS number_of_titles
FROM books
GROUP BY category
HAVING COUNT(*) >= 2
ORDER BY number_of_titles DESC, category;


-- =============================================================
-- 3. PRACTICAL REPORTS
-- =============================================================

-- -------------------------------------------------------------
-- Q6. MOST BORROWED BOOKS (top 5)
-- -------------------------------------------------------------
SELECT b.title,
       a.author_name,
       COUNT(br.borrow_id) AS times_borrowed
FROM borrow_records br
INNER JOIN books   b ON br.book_id   = b.book_id
INNER JOIN authors a ON b.author_id  = a.author_id
GROUP BY b.title, a.author_name
ORDER BY times_borrowed DESC, b.title
LIMIT 5;


-- -------------------------------------------------------------
-- Q7. MOST ACTIVE MEMBERS (top 5)
-- -------------------------------------------------------------
SELECT m.member_name,
       m.email,
       COUNT(br.borrow_id) AS total_borrows,
       COUNT(br.return_date) AS books_returned
FROM members m
INNER JOIN borrow_records br ON m.member_id = br.member_id
GROUP BY m.member_id, m.member_name, m.email
ORDER BY total_borrows DESC, m.member_name
LIMIT 5;


-- -------------------------------------------------------------
-- Q8. BORROWING STATISTICS BY CATEGORY
--     titles | copies | loans | average loans per title
--
--     NOTE: the copies are summed in a SUBQUERY FIRST. If we
--     summed b.total_copies directly after the join, every loan
--     would repeat the copies of its book and the total would be
--     far too high (classic "join fan-out" mistake).
-- -------------------------------------------------------------
SELECT s.category,
       s.number_of_titles,
       s.total_copies,
       COUNT(br.borrow_id)                          AS total_loans,
       ROUND(COUNT(br.borrow_id) / s.number_of_titles, 2) AS avg_loans_per_title
FROM (
        -- step 1: one row per category, correct totals
        SELECT category,
               COUNT(*)        AS number_of_titles,
               SUM(total_copies) AS total_copies
        FROM books
        GROUP BY category
     ) AS s
INNER JOIN books b           ON b.category = s.category
LEFT  JOIN borrow_records br ON br.book_id  = b.book_id
GROUP BY s.category, s.number_of_titles, s.total_copies
ORDER BY total_loans DESC;


-- -------------------------------------------------------------
-- Q9. Books currently OUT, grouped by status
--     SUM(CASE ...) is a very common interview pattern:
--     turn a condition into a 1/0 and add the values up.
-- -------------------------------------------------------------
SELECT b.title,
       SUM(CASE WHEN br.status = 'Borrowed' THEN 1 ELSE 0 END) AS still_out,
       SUM(CASE WHEN br.status = 'Overdue'  THEN 1 ELSE 0 END) AS overdue,
       SUM(CASE WHEN br.status = 'Returned' THEN 1 ELSE 0 END) AS returned,
       COUNT(br.borrow_id)                                     AS total_loans
FROM books b
LEFT JOIN borrow_records br ON b.book_id = br.book_id
GROUP BY b.book_id, b.title
HAVING SUM(CASE WHEN br.status IN ('Borrowed', 'Overdue') THEN 1 ELSE 0 END) > 0
ORDER BY overdue DESC, still_out DESC, b.title;


-- -------------------------------------------------------------
-- Q10. IDENTIFY OVERDUE BOOKS
--      A loan is overdue when it was not returned and the due
--      date is already in the past. DATEDIFF(...) > 0 means
--      "the due date is behind us".
-- -------------------------------------------------------------
SELECT br.borrow_id,
       m.member_name,
       m.phone,
       b.title,
       br.due_date,
       DATEDIFF(CURDATE(), br.due_date) AS days_late
FROM borrow_records br
INNER JOIN books   b ON br.book_id   = b.book_id
INNER JOIN members m ON br.member_id = m.member_id
WHERE br.return_date IS NULL
  AND br.due_date < CURDATE()
ORDER BY days_late DESC;


-- -------------------------------------------------------------
-- Q11. Overdue loans per member (only members with overdue books)
-- -------------------------------------------------------------
SELECT m.member_name,
       COUNT(*) AS overdue_books
FROM borrow_records br
INNER JOIN members m ON br.member_id = m.member_id
WHERE br.return_date IS NULL
  AND br.due_date < CURDATE()
GROUP BY m.member_name
HAVING COUNT(*) >= 1
ORDER BY overdue_books DESC, m.member_name;


-- -------------------------------------------------------------
-- Q12. LOW AVAILABLE STOCK (2 copies or fewer on the shelf)
-- -------------------------------------------------------------
SELECT b.title,
       b.category,
       b.total_copies,
       b.available_copies,
       CASE
           WHEN b.available_copies = 0 THEN 'OUT OF STOCK - order now'
           ELSE 'LOW - consider buying more copies'
       END AS stock_warning
FROM books b
WHERE b.available_copies <= 2
ORDER BY b.available_copies, b.title;


-- -------------------------------------------------------------
-- Q13. AVERAGE BORROWING DURATION (only finished loans)
-- -------------------------------------------------------------
SELECT ROUND(AVG(DATEDIFF(return_date, borrow_date)), 2) AS avg_borrow_days,
       MIN(DATEDIFF(return_date, borrow_date))           AS shortest_loan_days,
       MAX(DATEDIFF(return_date, borrow_date))           AS longest_loan_days
FROM borrow_records
WHERE status = 'Returned';


-- -------------------------------------------------------------
-- Q14. DATE FUNCTIONS - how many loans started each month?
-- -------------------------------------------------------------
SELECT DATE_FORMAT(borrow_date, '%Y-%m') AS loan_month,
       DATE_FORMAT(borrow_date, '%M %Y') AS month_name,
       COUNT(*)                         AS loans_started
FROM borrow_records
GROUP BY DATE_FORMAT(borrow_date, '%Y-%m'),
         DATE_FORMAT(borrow_date, '%M %Y')
ORDER BY loan_month DESC;


-- -------------------------------------------------------------
-- Q15. DATE FUNCTION - loans grouped by year of the book
-- -------------------------------------------------------------
SELECT b.publication_year,
       COUNT(br.borrow_id) AS loans,
       COUNT(DISTINCT b.book_id) AS titles
FROM books b
LEFT JOIN borrow_records br ON b.book_id = br.book_id
GROUP BY b.publication_year
HAVING COUNT(br.borrow_id) > 0
ORDER BY b.publication_year;


-- -------------------------------------------------------------
-- Q16. CASE inside GROUP BY - "interest level" per category
-- -------------------------------------------------------------
SELECT b.category,
       COUNT(br.borrow_id) AS total_loans,
       CASE
           WHEN COUNT(br.borrow_id) >= 6 THEN 'High demand'
           WHEN COUNT(br.borrow_id) >= 3 THEN 'Medium demand'
           WHEN COUNT(br.borrow_id) >= 1 THEN 'Low demand'
           ELSE 'No demand yet'
       END AS demand_level
FROM books b
LEFT JOIN borrow_records br ON b.book_id = br.book_id
GROUP BY b.category
ORDER BY total_loans DESC;
