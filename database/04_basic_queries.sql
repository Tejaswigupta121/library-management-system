-- =============================================================
-- 04_basic_queries.sql
-- Project : Library Management Database
-- Purpose : The everyday queries of a library counter:
--           SELECT / WHERE / ORDER BY / LIMIT, date functions,
--           CASE statements, UPDATE and DELETE, and a
--           TRANSACTION example.
-- Run    : AFTER 03_insert_sample_data.sql
-- =============================================================

USE library_management;


-- =============================================================
-- PART 1 : SELECT  -  read data
-- =============================================================

-- -------------------------------------------------------------
-- Q1. Display ALL available books (at least one copy on the shelf)
-- -------------------------------------------------------------
SELECT book_id, title, category, available_copies
FROM books
WHERE available_copies > 0
ORDER BY title;


-- -------------------------------------------------------------
-- Q2. Find books by a specific author (search by name)
-- -------------------------------------------------------------
SELECT a.author_name, b.title, b.publication_year
FROM books b
INNER JOIN authors a ON b.author_id = a.author_id
WHERE a.author_name = 'Agatha Christie'
ORDER BY b.publication_year;


-- -------------------------------------------------------------
-- Q3. Find books by category (search with a parameter-style value)
-- -------------------------------------------------------------
SELECT title, publication_year, total_copies
FROM books
WHERE category = 'Mystery'
ORDER BY publication_year;


-- -------------------------------------------------------------
-- Q4. Display all registered members, newest first
-- -------------------------------------------------------------
SELECT member_id, member_name, email, phone, registration_date
FROM members
ORDER BY registration_date DESC;


-- -------------------------------------------------------------
-- Q5. Books currently borrowed by ONE member
--     (member_id = 1 -> Aarav Sharma)
-- -------------------------------------------------------------
SELECT m.member_name, b.title, br.borrow_date, br.due_date, br.status
FROM borrow_records br
INNER JOIN books    b  ON br.book_id   = b.book_id
INNER JOIN members  m  ON br.member_id = m.member_id
WHERE br.member_id = 1
  AND br.status IN ('Borrowed', 'Overdue')      -- still out
ORDER BY br.due_date;


-- -------------------------------------------------------------
-- Q6. Basic WHERE operators: LIKE, BETWEEN, IN, IS NOT NULL
-- -------------------------------------------------------------
-- 6a. Books whose title starts with "The"
SELECT title, category FROM books
WHERE title LIKE 'The%'
ORDER BY title;

-- 6b. Books published between 1980 and 2005
SELECT title, publication_year FROM books
WHERE publication_year BETWEEN 1980 AND 2005
ORDER BY publication_year;

-- 6c. Books in a few selected categories
SELECT title, category FROM books
WHERE category IN ('History', 'Romance', 'Biography')
ORDER BY category, title;

-- 6d. Loans that have NOT come back yet (return_date IS NULL)
SELECT borrow_id, book_id, due_date, status FROM borrow_records
WHERE return_date IS NULL
ORDER BY due_date;


-- -------------------------------------------------------------
-- Q7. ORDER BY + LIMIT  -  "top 5" style questions
-- -------------------------------------------------------------
-- 7a. The 5 largest collections
SELECT title, total_copies
FROM books
ORDER BY total_copies DESC
LIMIT 5;

-- 7b. The 5 oldest books
SELECT title, publication_year
FROM books
ORDER BY publication_year ASC
LIMIT 5;


-- =============================================================
-- PART 2 : DATE FUNCTIONS
-- =============================================================

-- -------------------------------------------------------------
-- Q8. Dates in different formats + the age of every member
-- -------------------------------------------------------------
SELECT member_name,
       registration_date,
       DATE_FORMAT(registration_date, '%d %b %Y') AS formatted_date,
       MONTHNAME(registration_date)               AS registered_month,
       DATEDIFF(CURDATE(), registration_date)     AS days_since_registration
FROM members
ORDER BY days_since_registration DESC;


-- -------------------------------------------------------------
-- Q9. Working with loan dates (due date, remaining days)
-- -------------------------------------------------------------
SELECT borrow_id,
       borrow_date,
       due_date,
       DATEDIFF(due_date, borrow_date)            AS loan_length_days,
       DATEDIFF(CURDATE(), due_date)              AS days_overdue_if_positive,
       DATE_FORMAT(borrow_date, '%W, %e %M %Y')   AS borrowed_on
FROM borrow_records
WHERE return_date IS NULL                        -- books still out
ORDER BY due_date;


-- -------------------------------------------------------------
-- Q10. CASE statement - turn raw data into human labels
-- -------------------------------------------------------------
-- 10a. Stock level of every book
SELECT title,
       available_copies,
       CASE
           WHEN available_copies = 0                THEN 'Out of stock'
           WHEN available_copies <= 2               THEN 'Low stock'
           WHEN available_copies <= 4               THEN 'OK'
           ELSE 'Well stocked'
       END AS stock_level
FROM books
ORDER BY available_copies, title;

-- 10b. Friendly label for every loan
SELECT borrow_id,
       book_id,
       status,
       CASE
           WHEN status = 'Returned' THEN 'Closed - book is back'
           WHEN status = 'Overdue'  THEN 'ACTION - member must be reminded'
           ELSE 'Still with the member'
       END AS message
FROM borrow_records
ORDER BY borrow_id;


-- =============================================================
-- PART 3 : UPDATE and DELETE
-- =============================================================

-- -------------------------------------------------------------
-- Q11. UPDATE - correct a member's phone number
--       (always check first with SELECT, then run the UPDATE)
-- -------------------------------------------------------------
SELECT member_id, member_name, phone FROM members WHERE member_id = 1;

UPDATE members
SET phone = '9876543999'
WHERE member_id = 1;

SELECT member_id, member_name, phone FROM members WHERE member_id = 1;


-- -------------------------------------------------------------
-- Q12. UPDATE - the library bought one extra copy of a book
--       (both columns must be changed together so that the
--        CHECK constraint available_copies <= total_copies
--        stays happy)
-- -------------------------------------------------------------
UPDATE books
SET total_copies     = total_copies + 1,
    available_copies = available_copies + 1
WHERE book_id = 25;          -- 'The Lost Symbol'

SELECT book_id, title, total_copies, available_copies
FROM books
WHERE book_id = 25;


-- -------------------------------------------------------------
-- Q13. DELETE - add a temporary record, then remove it again
--       (we never delete real members - only our temporary row)
-- -------------------------------------------------------------
INSERT INTO members (member_name, email, phone, registration_date)
VALUES ('Temporary Member', 'temporary.member@example.com', '9999999999', CURDATE());

SELECT member_id, member_name FROM members WHERE email = 'temporary.member@example.com';

DELETE FROM members
WHERE email = 'temporary.member@example.com';

-- 0 rows returned -> the temporary member is gone
SELECT member_id, member_name FROM members WHERE email = 'temporary.member@example.com';


-- -------------------------------------------------------------
-- Q14. Transactions - ALL steps happen together or NONE do
--
--       Here we lend a book by hand and then cancel everything.
--       ROLLBACK restores the database exactly as it was, which
--       proves that available_copies and borrow_records stay in
--       step with each other.
-- -------------------------------------------------------------
START TRANSACTION;

    -- (a) safety check: is the book available?
    SELECT book_id, title, available_copies
    FROM books
    WHERE book_id = 20 FOR UPDATE;        -- FOR UPDATE locks the row

    -- (b) create the loan for member 14 (a member with no loans yet)
    INSERT INTO borrow_records (book_id, member_id, borrow_date, due_date, status)
    VALUES (20, 14, CURDATE(), DATE_ADD(CURDATE(), INTERVAL 14 DAY), 'Borrowed');

    -- (c) the trigger has already reduced the stock by 1
    SELECT book_id, title, available_copies FROM books WHERE book_id = 20;

    -- (d) show the new loan
    SELECT * FROM borrow_records WHERE member_id = 14;

    -- (e) change our mind - undo the whole operation
ROLLBACK;

-- After ROLLBACK nothing changed: stock is back and member 14 is clean
SELECT book_id, title, available_copies FROM books WHERE book_id = 20;
SELECT COUNT(*) AS loans_of_member_14 FROM borrow_records WHERE member_id = 14;
