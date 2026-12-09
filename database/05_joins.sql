-- =============================================================
-- 05_joins.sql
-- Project : Library Management Database
-- Purpose : INNER JOIN, LEFT JOIN, RIGHT JOIN and multi-table
--           joins.
-- Run    : AFTER 03_insert_sample_data.sql
-- =============================================================

USE library_management;


-- =============================================================
-- 1. INNER JOIN  -> only rows that MATCH in both tables
-- =============================================================

-- -------------------------------------------------------------
-- Q1. Every book together with its author
-- -------------------------------------------------------------
SELECT b.book_id,
       b.title,
       a.author_name,
       a.country,
       b.category
FROM books b
INNER JOIN authors a ON b.author_id = a.author_id
ORDER BY a.author_name, b.title;


-- -------------------------------------------------------------
-- Q2. Every loan with book title AND member name (3 tables)
-- -------------------------------------------------------------
SELECT br.borrow_id,
       m.member_name,
       b.title,
       br.borrow_date,
       br.due_date,
       br.return_date,
       br.status
FROM borrow_records br
INNER JOIN books   b ON br.book_id   = b.book_id
INNER JOIN members m ON br.member_id = m.member_id
ORDER BY br.borrow_date DESC;


-- -------------------------------------------------------------
-- Q3. Only the loans that are still out (INNER JOIN + WHERE)
-- -------------------------------------------------------------
SELECT m.member_name, b.title, br.due_date, br.status
FROM borrow_records br
INNER JOIN books   b ON br.book_id   = b.book_id
INNER JOIN members m ON br.member_id = m.member_id
WHERE br.status IN ('Borrowed', 'Overdue')
ORDER BY br.due_date;


-- =============================================================
-- 2. LEFT JOIN  -> ALL rows of the LEFT table, even when there
--                  is no match on the right side (NULL instead)
-- =============================================================

-- -------------------------------------------------------------
-- Q4. ALL authors, including those who have written no book yet
--     (Haruki Murakami shows up with NULL book columns)
-- -------------------------------------------------------------
SELECT a.author_id,
       a.author_name,
       b.book_id,
       b.title
FROM authors a
LEFT JOIN books b ON a.author_id = b.author_id
ORDER BY a.author_name;


-- -------------------------------------------------------------
-- Q5. ALL members with the number of books they have borrowed
--     (members 14 and 15 appear with 0)
-- -------------------------------------------------------------
SELECT m.member_id,
       m.member_name,
       COUNT(br.borrow_id) AS total_borrows
FROM members m
LEFT JOIN borrow_records br ON m.member_id = br.member_id
GROUP BY m.member_id, m.member_name
ORDER BY total_borrows DESC, m.member_name;


-- -------------------------------------------------------------
-- Q6. ALL books, including those that were never borrowed
--     (books 20, 22 and 25 show NULL loan columns)
-- -------------------------------------------------------------
SELECT b.book_id,
       b.title,
       br.borrow_id,
       br.status
FROM books b
LEFT JOIN borrow_records br ON b.book_id = br.book_id
WHERE br.borrow_id IS NULL          -- keep only books with NO loan
ORDER BY b.title;


-- =============================================================
-- 3. RIGHT JOIN  -> ALL rows of the RIGHT table, even without a
--                   match on the left.  Writing the RIGHT table
--                   first is the same as using LEFT JOIN with the
--                   tables swapped.
-- =============================================================

-- -------------------------------------------------------------
-- Q7. ALL authors (right table) with their books (left table)
--     Result is identical to Q4 - that is the point:
--     RIGHT JOIN (authors on the right)  ==  LEFT JOIN swap
-- -------------------------------------------------------------
SELECT b.book_id,
       b.title,
       a.author_id,
       a.author_name
FROM books b
RIGHT JOIN authors a ON b.author_id = a.author_id
ORDER BY a.author_name;


-- -------------------------------------------------------------
-- Q8. ALL members (right table) with their loans (left table)
--     Members without any loan still appear (NULL on the left)
-- -------------------------------------------------------------
SELECT br.borrow_id,
       br.status,
       m.member_id,
       m.member_name
FROM borrow_records br
RIGHT JOIN members m ON br.member_id = m.member_id
ORDER BY m.member_id;


-- =============================================================
-- 4. More JOIN ideas
-- =============================================================

-- -------------------------------------------------------------
-- Q9. Which author is the library missing books from?
--     (LEFT JOIN + WHERE IS NULL = "rows with no match")
-- -------------------------------------------------------------
SELECT a.author_name, a.country
FROM authors a
LEFT JOIN books b ON a.author_id = b.author_id
WHERE b.book_id IS NULL;


-- -------------------------------------------------------------
-- Q10. A "catalogue view": author, book, category and every loan
--       of that book in one result (4 tables joined)
-- -------------------------------------------------------------
SELECT a.author_name,
       b.title,
       b.category,
       m.member_name,
       br.borrow_date,
       br.status
FROM authors a
INNER JOIN books         b  ON a.author_id   = b.author_id
INNER JOIN borrow_records br ON b.book_id     = br.book_id
INNER JOIN members       m  ON br.member_id  = m.member_id
ORDER BY b.title, br.borrow_date;
