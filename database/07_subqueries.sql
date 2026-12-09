-- =============================================================
-- 07_subqueries.sql
-- Project : Library Management Database
-- Purpose : Subqueries - a query inside another query.
--           Covers: subquery in WHERE (IN / NOT IN / EXISTS),
--           subquery that returns one value, correlated
--           subquery and a subquery in FROM (derived table).
-- Run    : AFTER 03_insert_sample_data.sql
-- =============================================================

USE library_management;


-- =============================================================
-- 1. SUBQUERY THAT RETURNS ONE VALUE
-- =============================================================

-- -------------------------------------------------------------
-- Q1. Books with MORE copies than the average book
-- -------------------------------------------------------------
SELECT title, total_copies
FROM books
WHERE total_copies > (SELECT AVG(total_copies) FROM books)
ORDER BY total_copies DESC;


-- -------------------------------------------------------------
-- Q2. The single book with the largest collection
-- -------------------------------------------------------------
SELECT title, total_copies
FROM books
WHERE total_copies = (SELECT MAX(total_copies) FROM books);


-- -------------------------------------------------------------
-- Q3. Loans that started on the very first day of lending
-- -------------------------------------------------------------
SELECT borrow_id, book_id, member_id, borrow_date
FROM borrow_records
WHERE borrow_date = (SELECT MIN(borrow_date) FROM borrow_records);


-- =============================================================
-- 2. SUBQUERY WITH IN / NOT IN
-- =============================================================

-- -------------------------------------------------------------
-- Q4. MEMBERS WHO HAVE NEVER BORROWED A BOOK
-- -------------------------------------------------------------
SELECT member_id, member_name, email
FROM members
WHERE member_id NOT IN (SELECT member_id FROM borrow_records)
ORDER BY member_name;


-- -------------------------------------------------------------
-- Q5. BOOKS THAT HAVE NEVER BEEN BORROWED
-- -------------------------------------------------------------
SELECT book_id, title, category, total_copies
FROM books
WHERE book_id NOT IN (SELECT book_id FROM borrow_records)
ORDER BY title;


-- -------------------------------------------------------------
-- Q6. Books written by authors from India
--     (subquery returns several values -> use IN)
-- -------------------------------------------------------------
SELECT title, category
FROM books
WHERE author_id IN (SELECT author_id FROM authors WHERE country = 'India')
ORDER BY title;


-- =============================================================
-- 3. SUBQUERY WITH EXISTS / NOT EXISTS
--     EXISTS is usually faster than IN for large tables and it
--     never breaks when the subquery contains NULLs.
-- =============================================================

-- -------------------------------------------------------------
-- Q7. Members who have never borrowed a book (NOT EXISTS)
-- -------------------------------------------------------------
SELECT m.member_id, m.member_name, m.registration_date
FROM members m
WHERE NOT EXISTS (
        SELECT 1
        FROM borrow_records br
        WHERE br.member_id = m.member_id
      )
ORDER BY m.registration_date;


-- -------------------------------------------------------------
-- Q8. Books that were never borrowed (NOT EXISTS)
-- -------------------------------------------------------------
SELECT b.book_id, b.title, b.category
FROM books b
WHERE NOT EXISTS (
        SELECT 1
        FROM borrow_records br
        WHERE br.book_id = b.book_id
      )
ORDER BY b.title;


-- -------------------------------------------------------------
-- Q9. Members who HAVE at least one overdue book (EXISTS)
-- -------------------------------------------------------------
SELECT m.member_id, m.member_name, m.phone
FROM members m
WHERE EXISTS (
        SELECT 1
        FROM borrow_records br
        WHERE br.member_id = m.member_id
          AND br.return_date IS NULL
          AND br.due_date < CURDATE()
      )
ORDER BY m.member_name;


-- =============================================================
-- 4. CORRELATED SUBQUERY
--     The inner query depends on the row of the outer query
--     (it is re-evaluated for every row).
-- =============================================================

-- -------------------------------------------------------------
-- Q10. Every member with the number of books borrowed,
--      including members with 0 loans.
-- -------------------------------------------------------------
SELECT m.member_id,
       m.member_name,
       (SELECT COUNT(*) FROM borrow_records br
         WHERE br.member_id = m.member_id) AS total_borrows
FROM members m
ORDER BY total_borrows DESC, m.member_name;


-- -------------------------------------------------------------
-- Q11. Members who borrowed MORE books than the average member
--      who borrowed anything.
-- -------------------------------------------------------------
SELECT m.member_name, total_borrows
FROM (
        -- derived table: one row per active borrower
        SELECT member_id, COUNT(*) AS total_borrows
        FROM borrow_records
        GROUP BY member_id
     ) AS borrower_stats
INNER JOIN members m ON m.member_id = borrower_stats.member_id
WHERE total_borrows > (SELECT AVG(total_borrows)
                         FROM (SELECT COUNT(*) AS total_borrows
                                 FROM borrow_records
                                GROUP BY member_id) AS averages)
ORDER BY total_borrows DESC;


-- -------------------------------------------------------------
-- Q12. For every book, show the date of its FIRST and LAST loan
--      (correlated subqueries in the SELECT list)
-- -------------------------------------------------------------
SELECT b.title,
       (SELECT MIN(br.borrow_date)
          FROM borrow_records br
         WHERE br.book_id = b.book_id) AS first_loan,
       (SELECT MAX(br.borrow_date)
          FROM borrow_records br
         WHERE br.book_id = b.book_id) AS last_loan
FROM books b
WHERE EXISTS (SELECT 1 FROM borrow_records br WHERE br.book_id = b.book_id)
ORDER BY last_loan DESC;


-- =============================================================
-- 5. SUBQUERY IN FROM  (a "derived table")
-- =============================================================

-- -------------------------------------------------------------
-- Q13. Loan counter per member, then show only the top 5
-- -------------------------------------------------------------
SELECT m.member_name, s.total_borrows
FROM (
        SELECT member_id, COUNT(*) AS total_borrows
        FROM borrow_records
        GROUP BY member_id
     ) AS s
INNER JOIN members m ON m.member_id = s.member_id
ORDER BY s.total_borrows DESC
LIMIT 5;


-- -------------------------------------------------------------
-- Q14. Which categories are more popular than the average
--       number of loans per category?
-- -------------------------------------------------------------
SELECT category_stats.category, category_stats.total_loans
FROM (
        SELECT b.category, COUNT(br.borrow_id) AS total_loans
        FROM books b
        LEFT JOIN borrow_records br ON br.book_id = b.book_id
        GROUP BY b.category
     ) AS category_stats
WHERE category_stats.total_loans >
      (SELECT AVG(total_loans)
         FROM (SELECT COUNT(br.borrow_id) AS total_loans
                 FROM books b
                 LEFT JOIN borrow_records br ON br.book_id = b.book_id
                GROUP BY b.category) AS averages)
ORDER BY category_stats.total_loans DESC;


-- =============================================================
-- 6. SUBQUERY WITH ALL / ANY
-- =============================================================

-- -------------------------------------------------------------
-- Q15. Books that have more copies than EVERY other book
--       (= the maximum, written with ALL)
-- -------------------------------------------------------------
SELECT title, total_copies
FROM books
WHERE total_copies > ALL (SELECT total_copies FROM books WHERE book_id <> books.book_id)
ORDER BY total_copies DESC;


-- -------------------------------------------------------------
-- Q16. Members who borrowed AT LEAST ONE of the same books as
--       member 1 (Aarav Sharma) - ANY means "at least one"
-- -------------------------------------------------------------
SELECT DISTINCT m.member_name, m.email
FROM members m
INNER JOIN borrow_records br ON m.member_id = br.member_id
WHERE br.book_id = ANY (SELECT book_id
                          FROM borrow_records
                         WHERE member_id = 1)
  AND m.member_id <> 1
ORDER BY m.member_name;
