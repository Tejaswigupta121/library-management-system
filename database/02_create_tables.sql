-- =============================================================
-- 02_create_tables.sql
-- Project : Library Management Database
-- Purpose : Creates the 4 tables with keys and constraints,
--           then creates the triggers and stored procedures that
--           enforce the business rules of the library.
-- Run    : AFTER 01_create_database.sql
-- =============================================================

USE library_management;

-- -------------------------------------------------------------
-- TABLE 1 : authors
-- One row per writer. This is the "parent" table of books.
-- -------------------------------------------------------------
CREATE TABLE authors (
    author_id   INT           NOT NULL AUTO_INCREMENT,
    author_name VARCHAR(100)  NOT NULL,          -- every author must have a name
    country     VARCHAR(60)   NOT NULL,          -- every author must have a country
    PRIMARY KEY (author_id),                     -- unique identifier for each row
    UNIQUE KEY uq_author_name (author_name)      -- no two authors with the same name
) ENGINE = InnoDB;                               -- InnoDB = supports FOREIGN KEYs


-- -------------------------------------------------------------
-- TABLE 2 : books
-- One row per book title. author_id points back to authors.
-- -------------------------------------------------------------
CREATE TABLE books (
    book_id          INT           NOT NULL AUTO_INCREMENT,
    title            VARCHAR(150)  NOT NULL,
    author_id        INT           NOT NULL,     -- a book must have an author
    category         VARCHAR(50)   NOT NULL,
    publication_year SMALLINT      NOT NULL,
    total_copies     INT           NOT NULL,
    available_copies INT           NOT NULL,
    PRIMARY KEY (book_id),

    -- Relationship: books "many-to-one" authors
    CONSTRAINT fk_books_author
        FOREIGN KEY (author_id) REFERENCES authors (author_id)
        ON UPDATE CASCADE          -- if an author_id changes, books follow
        ON DELETE RESTRICT,        -- you cannot delete an author who has books

    -- CHECK constraints (enforced by MySQL 8.0.16+)
    CONSTRAINT chk_books_year   CHECK (publication_year BETWEEN 1450 AND 2100),
    CONSTRAINT chk_books_total  CHECK (total_copies > 0),
    -- a book can never have more copies available than it owns,
    -- and it can never have a negative number of copies
    CONSTRAINT chk_books_avail  CHECK (available_copies >= 0
                                       AND available_copies <= total_copies),

    -- extra indexes speed up searches by category and by title
    INDEX idx_books_category (category),
    INDEX idx_books_title (title)
) ENGINE = InnoDB;


-- -------------------------------------------------------------
-- TABLE 3 : members
-- One row per library member (the person who borrows books).
-- -------------------------------------------------------------
CREATE TABLE members (
    member_id         INT           NOT NULL AUTO_INCREMENT,
    member_name       VARCHAR(100)  NOT NULL,
    email             VARCHAR(120)  NOT NULL,
    phone             VARCHAR(15)   NOT NULL,
    registration_date DATE          NOT NULL,
    PRIMARY KEY (member_id),

    -- every member must have a unique e-mail and a unique phone number
    UNIQUE KEY uq_members_email (email),
    UNIQUE KEY uq_members_phone (phone),

    -- the e-mail must contain an "@" character
    CONSTRAINT chk_members_email CHECK (email LIKE '%@%'),
    -- a member cannot be registered in the future
    CONSTRAINT chk_members_reg   CHECK (registration_date <= '2100-01-01')
) ENGINE = InnoDB;


-- -------------------------------------------------------------
-- TABLE 4 : borrow_records
-- One row per "loan": which book, by whom, when it went out,
-- when it is due and when (or whether) it came back.
--   status = 'Borrowed' -> still out, not yet overdue
--   status = 'Overdue'  -> still out, past the due date
--   status = 'Returned' -> came back (return_date is filled)
-- -------------------------------------------------------------
CREATE TABLE borrow_records (
    borrow_id   INT         NOT NULL AUTO_INCREMENT,
    book_id     INT         NOT NULL,
    member_id   INT         NOT NULL,
    borrow_date DATE        NOT NULL,
    due_date    DATE        NOT NULL,
    return_date DATE        NULL,               -- NULL = not returned yet
    status      VARCHAR(10) NOT NULL DEFAULT 'Borrowed',
    PRIMARY KEY (borrow_id),

    CONSTRAINT fk_borrow_book
        FOREIGN KEY (book_id) REFERENCES books (book_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,

    CONSTRAINT fk_borrow_member
        FOREIGN KEY (member_id) REFERENCES members (member_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,

    -- only the three allowed status values
    CONSTRAINT chk_borrow_status CHECK (status IN ('Borrowed', 'Returned', 'Overdue')),
    -- a book must be due AFTER the day it was borrowed
    CONSTRAINT chk_borrow_dates  CHECK (due_date > borrow_date),
    -- a book cannot be returned before it was borrowed
    CONSTRAINT chk_return_dates  CHECK (return_date IS NULL OR return_date >= borrow_date),

    -- indexes for the columns we search/join on most often
    INDEX idx_borrow_member (member_id),
    INDEX idx_borrow_book   (book_id),
    INDEX idx_borrow_dates  (borrow_date)
) ENGINE = InnoDB;


-- =============================================================
-- BUSINESS LOGIC PART 1 : TRIGGERS
-- A trigger is SQL code that MySQL runs automatically before a
-- row is inserted or updated. They keep the data consistent even
-- if somebody forgets to run an UPDATE by hand.
-- =============================================================

DELIMITER $$

-- -------------------------------------------------------------
-- TRIGGER A : BEFORE INSERT on borrow_records
-- Rules checked for every new loan:
--   1. the dates must make sense
--   2. a member may not have two ACTIVE loans of the same book
--   3. the book must have at least one copy available
--   4. when a book goes out, available_copies is decreased by 1
-- -------------------------------------------------------------
CREATE TRIGGER trg_borrow_records_bi
BEFORE INSERT ON borrow_records
FOR EACH ROW
BEGIN
    DECLARE v_available INT DEFAULT 0;
    DECLARE v_duplicate INT DEFAULT 0;

    -- RULE 1 : valid dates
    IF NEW.due_date <= NEW.borrow_date THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'borrow_records: due_date must be later than borrow_date';
    END IF;

    IF NEW.return_date IS NOT NULL AND NEW.return_date < NEW.borrow_date THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'borrow_records: return_date cannot be before borrow_date';
    END IF;

    -- Only "still out" loans change the stock of copies.
    IF NEW.status IN ('Borrowed', 'Overdue') THEN

        -- RULE 2 : no duplicate ACTIVE loan of the same book by the same member
        SELECT COUNT(*) INTO v_duplicate
        FROM borrow_records
        WHERE book_id   = NEW.book_id
          AND member_id = NEW.member_id
          AND status IN ('Borrowed', 'Overdue');

        IF v_duplicate > 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'borrow_records: this member already has this book on loan';
        END IF;

        -- RULE 3 : at least one copy must be available
        SELECT available_copies INTO v_available
        FROM books
        WHERE book_id = NEW.book_id;

        IF v_available <= 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'borrow_records: no copies available - borrowing not allowed';
        END IF;

        -- RULE 4 : one copy leaves the shelf
        UPDATE books
        SET available_copies = available_copies - 1
        WHERE book_id = NEW.book_id;

    END IF;
END$$


-- -------------------------------------------------------------
-- TRIGGER B : BEFORE UPDATE on borrow_records
--   * 'Borrowed'/'Overdue' -> 'Returned'  : the copy comes back
--   * 'Returned'           -> 'Borrowed'  : the copy goes out again
--   * 'Borrowed' <-> 'Overdue'            : stock does not change
-- -------------------------------------------------------------
CREATE TRIGGER trg_borrow_records_bu
BEFORE UPDATE ON borrow_records
FOR EACH ROW
BEGIN
    DECLARE v_available INT DEFAULT 0;
    DECLARE v_duplicate INT DEFAULT 0;

    -- RULE 1 : valid dates (same rules as on insert)
    IF NEW.due_date <= NEW.borrow_date THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'borrow_records: due_date must be later than borrow_date';
    END IF;

    IF NEW.return_date IS NOT NULL AND NEW.return_date < NEW.borrow_date THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'borrow_records: return_date cannot be before borrow_date';
    END IF;

    -- A book comes back -> put the copy back on the shelf
    IF OLD.status IN ('Borrowed', 'Overdue') AND NEW.status = 'Returned' THEN

        -- if the caller forgot the return date, use today
        IF NEW.return_date IS NULL THEN
            SET NEW.return_date = CURDATE();
        END IF;

        UPDATE books
        SET available_copies = available_copies + 1
        WHERE book_id = OLD.book_id;
    END IF;

    -- An old "Returned" record is re-activated -> copy leaves the shelf again
    IF OLD.status = 'Returned' AND NEW.status IN ('Borrowed', 'Overdue') THEN

        SELECT COUNT(*) INTO v_duplicate
        FROM borrow_records
        WHERE book_id   = NEW.book_id
          AND member_id = NEW.member_id
          AND status IN ('Borrowed', 'Overdue')
          AND borrow_id <> NEW.borrow_id;

        IF v_duplicate > 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'borrow_records: this member already has this book on loan';
        END IF;

        SELECT available_copies INTO v_available
        FROM books
        WHERE book_id = NEW.book_id;

        IF v_available <= 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'borrow_records: no copies available - borrowing not allowed';
        END IF;

        UPDATE books
        SET available_copies = available_copies - 1
        WHERE book_id = NEW.book_id;
    END IF;
END$$

DELIMITER ;


-- =============================================================
-- BUSINESS LOGIC PART 2 : STORED PROCEDURES
-- A stored procedure is a reusable SQL "program" that lives
-- inside the database. Each one wraps its work in a TRANSACTION
-- so that either ALL steps happen, or NONE of them do.
-- =============================================================

DELIMITER $$

-- -------------------------------------------------------------
-- sp_borrow_book(member, book)
-- Checks the business rules and lends a book in one safe step.
-- Example: CALL sp_borrow_book(14, 20);
-- If a rule is broken the procedure signals an error and the
-- transaction is rolled back - the database stays unchanged.
-- -------------------------------------------------------------
CREATE PROCEDURE sp_borrow_book (
    IN p_member_id INT,
    IN p_book_id   INT
)
BEGIN
    DECLARE v_available  INT DEFAULT NULL;
    DECLARE v_member     INT DEFAULT NULL;
    DECLARE v_active_dup INT DEFAULT 0;

    -- If anything goes wrong: roll everything back, then show the error.
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

        -- Lock the book row so two librarians cannot lend the last
        -- copy at exactly the same time.
        SELECT available_copies INTO v_available
        FROM books
        WHERE book_id = p_book_id
        FOR UPDATE;

        IF v_available IS NULL THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'sp_borrow_book: book_id does not exist';
        END IF;

        IF v_available <= 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'sp_borrow_book: no copies available for this book';
        END IF;

        -- The member must exist.
        SELECT member_id INTO v_member
        FROM members
        WHERE member_id = p_member_id;

        IF v_member IS NULL THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'sp_borrow_book: member_id does not exist';
        END IF;

        -- No duplicate ACTIVE loan of the same book by the same member.
        SELECT COUNT(*) INTO v_active_dup
        FROM borrow_records
        WHERE book_id   = p_book_id
          AND member_id = p_member_id
          AND status IN ('Borrowed', 'Overdue');

        IF v_active_dup > 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'sp_borrow_book: this member already has this book on loan';
        END IF;

        -- Create the loan. The trigger above automatically
        -- decreases books.available_copies by 1.
        INSERT INTO borrow_records (book_id, member_id, borrow_date, due_date, status)
        VALUES (p_book_id,
                p_member_id,
                CURDATE(),
                DATE_ADD(CURDATE(), INTERVAL 14 DAY),
                'Borrowed');

    COMMIT;
END$$


-- -------------------------------------------------------------
-- sp_return_book(borrow_id)
-- Marks a loan as returned. The trigger automatically puts the
-- copy back (available_copies + 1).
-- Example: CALL sp_return_book(1);
-- -------------------------------------------------------------
CREATE PROCEDURE sp_return_book (
    IN p_borrow_id INT
)
BEGIN
    DECLARE v_status VARCHAR(10) DEFAULT NULL;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

        -- Lock the loan row while we work on it.
        SELECT status INTO v_status
        FROM borrow_records
        WHERE borrow_id = p_borrow_id
        FOR UPDATE;

        IF v_status IS NULL THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'sp_return_book: borrow_id does not exist';
        END IF;

        IF v_status = 'Returned' THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'sp_return_book: this book has already been returned';
        END IF;

        -- The trigger adds +1 back to books.available_copies.
        UPDATE borrow_records
        SET status      = 'Returned',
            return_date = CURDATE()
        WHERE borrow_id = p_borrow_id;

    COMMIT;
END$$

DELIMITER ;
