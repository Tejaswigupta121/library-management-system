-- =============================================================
-- 03_insert_sample_data.sql
-- Project : Library Management Database
-- Purpose : Loads realistic sample data:
--             13 authors, 25 books, 15 members, 34 borrow records
--           Dates are stored RELATIVE to today (CURDATE()) so the
--           data always looks fresh: some loans are already
--           returned, some are still out, some are overdue.
-- Run    : AFTER 02_create_tables.sql
-- =============================================================

USE library_management;

-- -------------------------------------------------------------
-- 1. AUTHORS (13 rows)
--    author 13 (Haruki Murakami) deliberately has NO books - he is
--    used later to demonstrate LEFT JOIN / RIGHT JOIN.
-- -------------------------------------------------------------
INSERT INTO authors (author_name, country) VALUES
    ('J.K. Rowling',        'United Kingdom'),
    ('George R.R. Martin',  'United States'),
    ('Agatha Christie',     'United Kingdom'),
    ('Chetan Bhagat',       'India'),
    ('Paulo Coelho',        'Brazil'),
    ('J.R.R. Tolkien',      'United Kingdom'),
    ('Dan Brown',           'United States'),
    ('Sudha Murty',         'India'),
    ('Stephen King',        'United States'),
    ('Yuval Noah Harari',   'Israel'),
    ('Herbert Schildt',     'United States'),
    ('Nicholas Sparks',     'United States'),
    ('Haruki Murakami',     'Japan');          -- no books on purpose


-- -------------------------------------------------------------
-- 2. BOOKS (25 rows)
--    available_copies starts equal to total_copies. Every active
--    (not yet returned) borrow record created further down makes
--    the trigger subtract 1 automatically.
-- -------------------------------------------------------------
INSERT INTO books (title, author_id, category, publication_year, total_copies, available_copies) VALUES
    ('Harry Potter and the Philosopher''s Stone', 1,  'Fiction',     1997, 5, 5),
    ('Harry Potter and the Chamber of Secrets',   1,  'Fiction',     1998, 4, 4),
    ('A Game of Thrones',                         2,  'Fantasy',     1996, 4, 4),
    ('A Clash of Kings',                          2,  'Fantasy',     1998, 3, 3),
    ('Murder on the Orient Express',              3,  'Mystery',     1934, 6, 6),
    ('The ABC Murders',                           3,  'Mystery',     1936, 3, 3),
    ('Five Point Someone',                        4,  'Fiction',     2004, 5, 5),
    ('The Alchemist',                             5,  'Fiction',     1988, 7, 7),
    ('The Lord of the Rings',                     6,  'Fantasy',     1954, 5, 5),
    ('The Hobbit',                                6,  'Fantasy',     1937, 6, 6),
    ('The Da Vinci Code',                         7,  'Thriller',    2003, 5, 5),
    ('Angels and Demons',                         7,  'Thriller',    2000, 4, 4),
    ('Wise and Otherwise',                        8,  'Biography',   2005, 3, 3),
    ('The Day I Stopped Drinking Milk',           8,  'Biography',   2009, 3, 3),
    ('The Shining',                               9,  'Thriller',    1977, 4, 4),
    ('It',                                        9,  'Thriller',    1986, 3, 3),
    ('Sapiens',                                   10, 'History',     2011, 5, 5),
    ('Homo Deus',                                 10, 'History',     2016, 3, 3),
    ('Java: The Complete Reference',              11, 'Programming', 2018, 4, 4),
    ('Beginning Programming with Java For Dummies',11,'Programming', 2020, 3, 3),
    ('The Notebook',                              12, 'Romance',     1996, 4, 4),
    ('Message in a Bottle',                       12, 'Romance',     1998, 3, 3),
    ('Veronika Decides to Die',                   5,  'Fiction',     1998, 3, 3),
    ('The Adventures of Sherlock Holmes',         3,  'Mystery',     1892, 5, 5),
    ('The Lost Symbol',                           7,  'Thriller',    2009, 3, 3);


-- -------------------------------------------------------------
-- 3. MEMBERS (15 rows)
--    members 14 and 15 never borrow anything - they are used to
--    demonstrate "members who have never borrowed a book".
--    Registration dates are spread over the last ~3 years.
-- -------------------------------------------------------------
INSERT INTO members (member_name, email, phone, registration_date) VALUES
    ('Aarav Sharma',    'aarav.sharma@example.com',    '9876543210', DATE_SUB(CURDATE(), INTERVAL 600 DAY)),
    ('Diya Patel',      'diya.patel@example.com',      '9876543211', DATE_SUB(CURDATE(), INTERVAL 540 DAY)),
    ('Rohan Verma',     'rohan.verma@example.com',     '9876543212', DATE_SUB(CURDATE(), INTERVAL 500 DAY)),
    ('Sneha Iyer',      'sneha.iyer@example.com',      '9876543213', DATE_SUB(CURDATE(), INTERVAL 470 DAY)),
    ('Vikram Singh',    'vikram.singh@example.com',    '9876543214', DATE_SUB(CURDATE(), INTERVAL 430 DAY)),
    ('Meera Nair',      'meera.nair@example.com',      '9876543215', DATE_SUB(CURDATE(), INTERVAL 400 DAY)),
    ('Arjun Reddy',     'arjun.reddy@example.com',     '9876543216', DATE_SUB(CURDATE(), INTERVAL 360 DAY)),
    ('Kavya Joshi',     'kavya.joshi@example.com',     '9876543217', DATE_SUB(CURDATE(), INTERVAL 320 DAY)),
    ('Rahul Mehta',     'rahul.mehta@example.com',     '9876543218', DATE_SUB(CURDATE(), INTERVAL 280 DAY)),
    ('Ananya Das',      'ananya.das@example.com',      '9876543219', DATE_SUB(CURDATE(), INTERVAL 240 DAY)),
    ('Karan Malhotra',  'karan.malhotra@example.com',  '9876543220', DATE_SUB(CURDATE(), INTERVAL 200 DAY)),
    ('Pooja Rao',       'pooja.rao@example.com',       '9876543221', DATE_SUB(CURDATE(), INTERVAL 160 DAY)),
    ('Sandeep Kumar',   'sandeep.kumar@example.com',   '9876543222', DATE_SUB(CURDATE(), INTERVAL 120 DAY)),
    ('Neha Gupta',      'neha.gupta@example.com',      '9876543223', DATE_SUB(CURDATE(), INTERVAL 90 DAY)),
    ('Imran Khan',      'imran.khan@example.com',      '9876543224', DATE_SUB(CURDATE(), INTERVAL 60 DAY));


-- -------------------------------------------------------------
-- 4. BORROW RECORDS (34 rows)
--
--    Every loan lasts exactly 14 days:
--      borrow_date = N days ago
--      due_date    = borrow_date + 14 days
--
--    Status of each row:
--      'Returned' -> came back before the due date (return_date set)
--      'Borrowed' -> still out, due in the future
--      'Overdue'  -> still out, due_date already in the past
--
--    Because the trigger decreases available_copies for every
--    active loan, the final stock of each book is
--      total_copies - (number of active loans of that book)
-- -------------------------------------------------------------
INSERT INTO borrow_records (book_id, member_id, borrow_date, due_date, return_date, status) VALUES

-- --- book 1 : Harry Potter 1 -------------------------------------
(1, 1, DATE_SUB(CURDATE(), INTERVAL 90 DAY),  DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 90 DAY),  INTERVAL 14 DAY), DATE_SUB(CURDATE(), INTERVAL 80 DAY),  'Returned'),
(1, 2, DATE_SUB(CURDATE(), INTERVAL 10 DAY),  DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 10 DAY),  INTERVAL 14 DAY), NULL, 'Borrowed'),

-- --- book 2 : Harry Potter 2 -------------------------------------
(2, 3, DATE_SUB(CURDATE(), INTERVAL 80 DAY),  DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 80 DAY),  INTERVAL 14 DAY), DATE_SUB(CURDATE(), INTERVAL 70 DAY),  'Returned'),
(2, 7, DATE_SUB(CURDATE(), INTERVAL 20 DAY),  DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 20 DAY),  INTERVAL 14 DAY), DATE_SUB(CURDATE(), INTERVAL 14 DAY),  'Returned'),

-- --- book 3 : A Game of Thrones ----------------------------------
(3, 1, DATE_SUB(CURDATE(), INTERVAL 5 DAY),   DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 5 DAY),   INTERVAL 14 DAY), NULL, 'Borrowed'),
(3, 4, DATE_SUB(CURDATE(), INTERVAL 100 DAY), DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 100 DAY), INTERVAL 14 DAY), DATE_SUB(CURDATE(), INTERVAL 95 DAY),  'Returned'),

-- --- book 4 : A Clash of Kings (OVERDUE) -------------------------
(4, 5, DATE_SUB(CURDATE(), INTERVAL 60 DAY),  DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 60 DAY),  INTERVAL 14 DAY), NULL, 'Overdue'),

-- --- book 5 : Murder on the Orient Express -----------------------
(5, 6, DATE_SUB(CURDATE(), INTERVAL 70 DAY),  DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 70 DAY),  INTERVAL 14 DAY), DATE_SUB(CURDATE(), INTERVAL 65 DAY),  'Returned'),
(5, 7, DATE_SUB(CURDATE(), INTERVAL 3 DAY),   DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 3 DAY),   INTERVAL 14 DAY), NULL, 'Borrowed'),
(5, 12, DATE_SUB(CURDATE(), INTERVAL 58 DAY), DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 58 DAY),  INTERVAL 14 DAY), NULL, 'Overdue'),

-- --- book 6 : The ABC Murders ------------------------------------
(6, 8, DATE_SUB(CURDATE(), INTERVAL 55 DAY),  DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 55 DAY),  INTERVAL 14 DAY), DATE_SUB(CURDATE(), INTERVAL 50 DAY),  'Returned'),
(6, 6, DATE_SUB(CURDATE(), INTERVAL 8 DAY),   DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 8 DAY),   INTERVAL 14 DAY), NULL, 'Borrowed'),

-- --- book 7 : Five Point Someone (OVERDUE) -----------------------
(7, 9, DATE_SUB(CURDATE(), INTERVAL 75 DAY),  DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 75 DAY),  INTERVAL 14 DAY), NULL, 'Overdue'),

-- --- book 8 : The Alchemist --------------------------------------
(8, 10, DATE_SUB(CURDATE(), INTERVAL 45 DAY), DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 45 DAY),  INTERVAL 14 DAY), DATE_SUB(CURDATE(), INTERVAL 40 DAY),  'Returned'),
(8, 11, DATE_SUB(CURDATE(), INTERVAL 1 DAY),  DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 1 DAY),   INTERVAL 14 DAY), NULL, 'Borrowed'),

-- --- book 9 : The Lord of the Rings ------------------------------
(9, 12, DATE_SUB(CURDATE(), INTERVAL 120 DAY),DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 120 DAY), INTERVAL 14 DAY), DATE_SUB(CURDATE(), INTERVAL 110 DAY), 'Returned'),
(9, 5,  DATE_SUB(CURDATE(), INTERVAL 48 DAY), DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 48 DAY),  INTERVAL 14 DAY), DATE_SUB(CURDATE(), INTERVAL 42 DAY),  'Returned'),

-- --- book 10 : The Hobbit ----------------------------------------
(10, 2, DATE_SUB(CURDATE(), INTERVAL 65 DAY), DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 65 DAY),  INTERVAL 14 DAY), DATE_SUB(CURDATE(), INTERVAL 60 DAY),  'Returned'),

-- --- book 11 : The Da Vinci Code ---------------------------------
(11, 13, DATE_SUB(CURDATE(), INTERVAL 7 DAY), DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 7 DAY),   INTERVAL 14 DAY), NULL, 'Borrowed'),
(11, 1,  DATE_SUB(CURDATE(), INTERVAL 40 DAY),DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 40 DAY),  INTERVAL 14 DAY), DATE_SUB(CURDATE(), INTERVAL 35 DAY),  'Returned'),

-- --- book 12 : Angels and Demons (OVERDUE) -----------------------
(12, 3, DATE_SUB(CURDATE(), INTERVAL 85 DAY), DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 85 DAY),  INTERVAL 14 DAY), NULL, 'Overdue'),

-- --- book 13 : Wise and Otherwise --------------------------------
(13, 4, DATE_SUB(CURDATE(), INTERVAL 30 DAY), DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 30 DAY),  INTERVAL 14 DAY), DATE_SUB(CURDATE(), INTERVAL 25 DAY),  'Returned'),

-- --- book 14 : The Day I Stopped Drinking Milk -------------------
(14, 5, DATE_SUB(CURDATE(), INTERVAL 2 DAY),  DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 2 DAY),   INTERVAL 14 DAY), NULL, 'Borrowed'),

-- --- book 15 : The Shining ---------------------------------------
(15, 6, DATE_SUB(CURDATE(), INTERVAL 110 DAY),DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 110 DAY), INTERVAL 14 DAY), DATE_SUB(CURDATE(), INTERVAL 100 DAY), 'Returned'),

-- --- book 16 : It -------------------------------------------------
(16, 7, DATE_SUB(CURDATE(), INTERVAL 50 DAY), DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 50 DAY),  INTERVAL 14 DAY), DATE_SUB(CURDATE(), INTERVAL 45 DAY),  'Returned'),

-- --- book 17 : Sapiens -------------------------------------------
(17, 8,  DATE_SUB(CURDATE(), INTERVAL 12 DAY),DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 12 DAY),  INTERVAL 14 DAY), NULL, 'Borrowed'),
(17, 9,  DATE_SUB(CURDATE(), INTERVAL 95 DAY),DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 95 DAY),  INTERVAL 14 DAY), DATE_SUB(CURDATE(), INTERVAL 88 DAY),  'Returned'),

-- --- book 18 : Homo Deus -----------------------------------------
(18, 10, DATE_SUB(CURDATE(), INTERVAL 35 DAY),DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 35 DAY),  INTERVAL 14 DAY), DATE_SUB(CURDATE(), INTERVAL 30 DAY),  'Returned'),

-- --- book 19 : Java: The Complete Reference ----------------------
(19, 11, DATE_SUB(CURDATE(), INTERVAL 68 DAY),DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 68 DAY),  INTERVAL 14 DAY), NULL, 'Overdue'),
(19, 12, DATE_SUB(CURDATE(), INTERVAL 6 DAY), DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 6 DAY),   INTERVAL 14 DAY), NULL, 'Borrowed'),

-- --- book 21 : The Notebook --------------------------------------
(21, 13, DATE_SUB(CURDATE(), INTERVAL 25 DAY),DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 25 DAY),  INTERVAL 14 DAY), DATE_SUB(CURDATE(), INTERVAL 20 DAY),  'Returned'),

-- --- book 23 : Veronika Decides to Die ---------------------------
(23, 1, DATE_SUB(CURDATE(), INTERVAL 15 DAY), DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 15 DAY),  INTERVAL 14 DAY), DATE_SUB(CURDATE(), INTERVAL 10 DAY),  'Returned'),

-- --- book 24 : The Adventures of Sherlock Holmes -----------------
(24, 2, DATE_SUB(CURDATE(), INTERVAL 4 DAY),  DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 4 DAY),   INTERVAL 14 DAY), NULL, 'Borrowed'),
(24, 3, DATE_SUB(CURDATE(), INTERVAL 78 DAY), DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 78 DAY),  INTERVAL 14 DAY), DATE_SUB(CURDATE(), INTERVAL 72 DAY),  'Returned');

-- Books 20, 22 and 25 have never been borrowed.
-- Members 14 and 15 have never borrowed anything.
