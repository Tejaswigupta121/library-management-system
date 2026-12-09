# Library Management Database — SQL Portfolio Project

A complete, beginner-friendly **pure SQL** project: a relational database that manages a
library's authors, books, members, borrowing and returns.

> **No Java, no Python, no web framework.** Everything — tables, constraints, triggers,
> stored procedures, reports and views — is plain **MySQL 8 SQL**.

---

## 1. Project Overview

| Item | Value |
|---|---|
| Project name | Library Management Database |
| Technology | MySQL 8 (tested on **8.0.46**) + SQL |
| Optional tool | MySQL Workbench |
| Tables | `authors`, `books`, `members`, `borrow_records` |
| Sample data | 13 authors · 25 books · 15 members · 34 loan records |
| Extra objects | 2 triggers, 2 stored procedures, 5 views |
| Scripts | 8 ordered `.sql` files, all executable as they are |

The database answers real library questions:

* Which books can a member borrow **right now**?
* Who is **overdue**, and by how many days?
* Which books are the **most borrowed** and which members are the **most active**?
* Which titles have **low stock** and must be re-ordered?

---

## 2. Problem Statement

A small library keeps its records in paper registers or in a spreadsheet. This causes:

1. **No control over copies** — a book can be lent even when every copy is already out.
2. **Duplicate lending** — the same member "borrows" the same book twice.
3. **Wrong dates** — a due date before the borrow date, or a return before the borrow.
4. **Manual stock counting** — nobody knows how many copies are really on the shelf.
5. **No reporting** — finding overdue books or popular titles takes hours.

This project solves all five problems **inside the database**, using constraints,
triggers, transactions and views — so the rules hold no matter which tool (Workbench,
a script, or a future application) touches the data.

---

## 3. Objectives

1. Design a normalised relational schema with Primary Keys and Foreign Keys.
2. Enforce data quality with `NOT NULL`, `UNIQUE` and `CHECK` constraints.
3. Insert realistic sample data covering **returned**, **currently borrowed** and **overdue** loans.
4. Write `SELECT / WHERE / ORDER BY / LIMIT` queries for everyday questions.
5. Use `UPDATE` and `DELETE` safely, inside transactions.
6. Combine tables with `INNER JOIN`, `LEFT JOIN` and `RIGHT JOIN`.
7. Summarise data with `GROUP BY`, `HAVING` and `COUNT / SUM / AVG / MIN / MAX`.
8. Solve problems with subqueries (`IN`, `EXISTS`, correlated, derived tables).
9. Use date functions (`CURDATE`, `DATEDIFF`, `DATE_ADD`, `DATE_FORMAT`, `MONTHNAME`) and `CASE`.
10. Create reusable `VIEW`s for repeated reports.
11. Protect the business rules (stock, duplicate loans, valid dates) with **triggers and transactions**.

---

## 4. Features

**Data features**

* Authors, books, members and loans with referential integrity.
* Stock tracking with `total_copies` and `available_copies`.
* Loan lifecycle: `Borrowed → Returned`, `Overdue → Returned`.

**Business rules (enforced by the database itself)**

| Rule | How it is enforced |
|---|---|
| Cannot borrow when 0 copies are available | `trg_borrow_records_bi` + `sp_borrow_book` raise an error |
| Available copies decrease when a book goes out | `trg_borrow_records_bi` (`available_copies - 1`) |
| Available copies increase when a book comes back | `trg_borrow_records_bu` (`available_copies + 1`) |
| No two **active** loans of the same book by the same member | duplicate check inside both triggers + `sp_borrow_book` |
| Dates must be valid (`due_date > borrow_date`, `return_date >= borrow_date`) | `CHECK` constraints **and** trigger checks |
| A member's e-mail / phone cannot repeat | `UNIQUE` constraints |
| A book cannot have negative stock or more stock than it owns | `CHECK (available_copies BETWEEN 0 AND total_copies)` |
| All-or-nothing operations | `START TRANSACTION … COMMIT / ROLLBACK` in every procedure |

**Reporting features**

* 5 views for the librarian's daily dashboards.
* Reports for: total books, most borrowed titles, most active members, category statistics,
  overdue books, low stock, average borrowing duration.

---

## 5. Technologies Used

* **MySQL 8.0** — database engine (InnoDB: transactions + foreign keys).
* **SQL** — DDL, DML, queries, transactions, triggers, stored procedures, views.
* **MySQL Workbench** *(optional)* — graphical way to run the scripts.
* **MySQL Command Line Client** — used to verify every script in this project.

---

## 6. Database Schema

### 6.1 Tables

**`authors`**

| Column | Type | Constraints |
|---|---|---|
| `author_id` | INT | `PRIMARY KEY`, `AUTO_INCREMENT` |
| `author_name` | VARCHAR(100) | `NOT NULL`, `UNIQUE` |
| `country` | VARCHAR(60) | `NOT NULL` |

**`books`**

| Column | Type | Constraints |
|---|---|---|
| `book_id` | INT | `PRIMARY KEY`, `AUTO_INCREMENT` |
| `title` | VARCHAR(150) | `NOT NULL` |
| `author_id` | INT | `NOT NULL`, `FOREIGN KEY → authors.author_id` |
| `category` | VARCHAR(50) | `NOT NULL` |
| `publication_year` | SMALLINT | `NOT NULL`, `CHECK 1450..2100` |
| `total_copies` | INT | `NOT NULL`, `CHECK > 0` |
| `available_copies` | INT | `NOT NULL`, `CHECK 0 .. total_copies` |

**`members`**

| Column | Type | Constraints |
|---|---|---|
| `member_id` | INT | `PRIMARY KEY`, `AUTO_INCREMENT` |
| `member_name` | VARCHAR(100) | `NOT NULL` |
| `email` | VARCHAR(120) | `NOT NULL`, `UNIQUE`, `CHECK email LIKE '%@%'` |
| `phone` | VARCHAR(15) | `NOT NULL`, `UNIQUE` |
| `registration_date` | DATE | `NOT NULL` |

**`borrow_records`**

| Column | Type | Constraints |
|---|---|---|
| `borrow_id` | INT | `PRIMARY KEY`, `AUTO_INCREMENT` |
| `book_id` | INT | `NOT NULL`, `FOREIGN KEY → books.book_id` |
| `member_id` | INT | `NOT NULL`, `FOREIGN KEY → members.member_id` |
| `borrow_date` | DATE | `NOT NULL` |
| `due_date` | DATE | `NOT NULL`, `CHECK due_date > borrow_date` |
| `return_date` | DATE | `NULL` = still out, `CHECK >= borrow_date` |
| `status` | VARCHAR(10) | `NOT NULL`, `CHECK IN ('Borrowed','Returned','Overdue')` |

### 6.2 Table relationships (explained in simple words)

```
authors (1) ──────< (∞) books ──────< (∞) borrow_records >────── (∞) members (1)
```

1. **`authors` → `books` (one-to-many)**
   One author can write many books. Every book stores the `author_id` of its writer.
   You **cannot delete an author who still has books** (`ON DELETE RESTRICT`), and if an
   `author_id` is ever corrected, all their books follow automatically (`ON UPDATE CASCADE`).

2. **`books` → `borrow_records` (one-to-many)**
   The same title can be lent many times over the years; each lending is one new row.
   A loan row can only exist if that book exists.

3. **`members` → `borrow_records` (one-to-many)**
   One member can have many loans over time. A loan can only exist if that member exists.

4. **Why no `author_id` inside `borrow_records`?**
   Because the book already knows its author — repeating it would break *normalisation*
   (the second normal form) and could produce contradictory data.

---

## 7. ER Diagram (Mermaid)

```mermaid
erDiagram
    AUTHORS ||--o{ BOOKS : "writes"
    BOOKS ||--o{ BORROW_RECORDS : "is borrowed as"
    MEMBERS ||--o{ BORROW_RECORDS : "borrows"

    AUTHORS {
        int author_id PK
        varchar author_name UK
        varchar country
    }

    BOOKS {
        int book_id PK
        varchar title
        int author_id FK
        varchar category
        smallint publication_year
        int total_copies
        int available_copies
    }

    MEMBERS {
        int member_id PK
        varchar member_name
        varchar email UK
        varchar phone UK
        date registration_date
    }

    BORROW_RECORDS {
        int borrow_id PK
        int book_id FK
        int member_id FK
        date borrow_date
        date due_date
        date return_date
        varchar status
    }
```

A copy of this diagram with full column details lives in
[`documentation/er_diagram.md`](documentation/er_diagram.md).

---

## 8. SQL Concepts Demonstrated

| # | Concept | Where |
|---|---|---|
| 1 | `CREATE DATABASE`, `CHARACTER SET`, `USE` | `01` |
| 2 | `CREATE TABLE`, `AUTO_INCREMENT`, `PRIMARY KEY` | `02` |
| 3 | `FOREIGN KEY`, `ON UPDATE CASCADE`, `ON DELETE RESTRICT` | `02` |
| 4 | `NOT NULL`, `UNIQUE`, `CHECK` constraints | `02` |
| 5 | `INDEX` for frequently searched columns | `02` |
| 6 | `INSERT … VALUES` with realistic data | `03` |
| 7 | `SELECT`, `WHERE`, `ORDER BY`, `LIMIT` | `04` |
| 8 | `LIKE`, `BETWEEN`, `IN`, `IS NULL` | `04` |
| 9 | Date functions: `CURDATE`, `DATEDIFF`, `DATE_ADD`, `DATE_SUB`, `DATE_FORMAT`, `MONTHNAME`, `YEAR` | `04`, `06` |
| 10 | `CASE … WHEN … THEN … ELSE … END` | `04`, `06`, `08` |
| 11 | `UPDATE`, `DELETE` | `04` |
| 12 | Transactions: `START TRANSACTION`, `COMMIT`, `ROLLBACK`, `FOR UPDATE` | `04` |
| 13 | `INNER JOIN`, `LEFT JOIN`, `RIGHT JOIN`, 3- and 4-table joins | `05` |
| 14 | `COUNT`, `SUM`, `AVG`, `MIN`, `MAX` | `06` |
| 15 | `GROUP BY`, `HAVING` | `06` |
| 16 | Subqueries: single value, `IN / NOT IN`, `EXISTS / NOT EXISTS`, correlated, derived table, `ANY / ALL` | `07` |
| 17 | `CREATE OR REPLACE VIEW` | `08` |
| 18 | Triggers (`BEFORE INSERT`, `BEFORE UPDATE`) + `SIGNAL` | `02` |
| 19 | Stored procedures with `IN` parameters and `EXIT HANDLER` | `02` |

---

## 9. Folder Structure

```
Library-Management-SQL/
│
├── database/
│   ├── 01_create_database.sql      # drop + create the database, then USE it
│   ├── 02_create_tables.sql        # 4 tables, keys, constraints, triggers, procedures
│   ├── 03_insert_sample_data.sql   # 13 authors, 25 books, 15 members, 34 loans
│   ├── 04_basic_queries.sql        # SELECT/WHERE/ORDER BY/LIMIT, dates, CASE, UPDATE, DELETE, transaction
│   ├── 05_joins.sql                # INNER / LEFT / RIGHT joins, 3- and 4-table joins
│   ├── 06_aggregate_queries.sql    # COUNT/SUM/AVG/MIN/MAX, GROUP BY, HAVING, reports
│   ├── 07_subqueries.sql           # IN, EXISTS, correlated, derived tables, ANY/ALL
│   └── 08_views.sql                # 5 reusable views + how to use them
│
├── documentation/
│   └── er_diagram.md               # Mermaid ER diagram + relationship notes
│
├── README.md                       # this file
└── .gitignore
```

**Execution order is the file number: `01 → 02 → 03 → 04 → 05 → 06 → 07 → 08`.**
`01` re-creates the database, so running the whole set again always gives a clean start.

---

## 10. MySQL Installation Requirements

* **MySQL 8.0 or newer** (this project was verified on **8.0.46**).
  Download: <https://dev.mysql.com/downloads/mysql/>
* Optional GUI: **MySQL Workbench** <https://dev.mysql.com/downloads/workbench/>
* Remember the **root password** you set during installation — you will need it.
* Verify the install in a terminal:

```bash
mysql --version
# mysql  Ver 8.0.46 for Win64 on x86_64 (MySQL Community Server - GPL)
```

---

## 11. Step-by-Step Execution Instructions

### Option A — MySQL Command Line Client

Open **"MySQL 8.0 Command Line Client"** from the Start menu, then run the files
**in order** (paths are relative to the project folder):

```bash
source database/01_create_database.sql;
source database/02_create_tables.sql;
source database/03_insert_sample_data.sql;
source database/04_basic_queries.sql;
source database/05_joins.sql;
source database/06_aggregate_queries.sql;
source database/07_subqueries.sql;
source database/08_views.sql;
```

### Option B — MySQL Workbench

1. Open Workbench and connect to your local instance.
2. `File → Open SQL Script…` → choose `01_create_database.sql` → click the
   **lightning bolt (Execute)**.
3. Repeat for `02` … `08`, always in numeric order.
4. To inspect the data: `Schemas` panel → `library_management` → refresh.

### Option C — terminal, one shot

```bash
for f in Library-Management-SQL/database/0*.sql; do
  mysql -u root -p --force --table < "$f"
done
```

`--force` keeps going if one statement fails, so you can see **all** errors at once.

### Quick sanity check

```sql
USE library_management;
SHOW TABLES;
SELECT (SELECT COUNT(*) FROM authors)  AS authors,
       (SELECT COUNT(*) FROM books)    AS books,
       (SELECT COUNT(*) FROM members)  AS members,
       (SELECT COUNT(*) FROM borrow_records) AS loans;
```

Expected:

```
+---------+-------+---------+-------+
| authors | books | members | loans |
+---------+-------+---------+-------+
|      13 |    25 |      15 |    34 |
+---------+-------+---------+-------+
```

---

## 12. Example Queries and Outputs

> All outputs below were produced by actually running the scripts on MySQL 8.0.46
> (2026-12-10). Because the sample data uses **relative dates** (`CURDATE()`), the dates
> you see will be "today minus N days", so they always stay realistic whenever you run
> the project.

### 12.1 How big is the library? — `COUNT`, `SUM`, `AVG`, `MIN`, `MAX` (`06` Q1)

```sql
SELECT COUNT(*)                    AS number_of_titles,
       SUM(total_copies)           AS total_copies_in_library,
       SUM(available_copies)       AS copies_on_shelf,
       ROUND(AVG(total_copies), 2) AS avg_copies_per_title,
       MIN(total_copies)           AS min_copies_per_title,
       MAX(total_copies)           AS max_copies_per_title
FROM books;
```

```
+------------------+-------------------------+-----------------+----------------------+----------------------+----------------------+
| number_of_titles | total_copies_in_library | copies_on_shelf | avg_copies_per_title | min_copies_per_title | max_copies_per_title |
+------------------+-------------------------+-----------------+----------------------+----------------------+----------------------+
|               25 |                     104 |              89 |                 4.16 |                    3 |                    7 |
+------------------+-------------------------+-----------------+----------------------+----------------------+----------------------+
```

### 12.2 The 5 largest collections — `ORDER BY … LIMIT` (`04` Q7a)

```sql
SELECT title, total_copies
FROM books
ORDER BY total_copies DESC
LIMIT 5;
```

```
+------------------------------+--------------+
| title                        | total_copies |
+------------------------------+--------------+
| The Alchemist                |            7 |
| The Hobbit                   |            6 |
| Murder on the Orient Express |            6 |
| The Lord of the Rings        |            5 |
| Five Point Someone           |            5 |
+------------------------------+--------------+
```

### 12.3 Books currently borrowed by a member — `INNER JOIN` (`04` Q5)

```sql
SELECT m.member_name, b.title, br.borrow_date, br.due_date, br.status
FROM borrow_records br
INNER JOIN books   b ON br.book_id   = b.book_id
INNER JOIN members m ON br.member_id = m.member_id
WHERE br.member_id = 1
  AND br.status IN ('Borrowed', 'Overdue')
ORDER BY br.due_date;
```

```
+--------------+-------------------+-------------+------------+----------+
| member_name  | title             | borrow_date | due_date   | status   |
+--------------+-------------------+-------------+------------+----------+
| Aarav Sharma | A Game of Thrones | 2026-12-05  | 2026-12-19 | Borrowed |
+--------------+-------------------+-------------+------------+----------+
```

### 12.4 Identify overdue books — date function + `WHERE` (`06` Q10)

```sql
SELECT br.borrow_id, m.member_name, m.phone, b.title, br.due_date,
       DATEDIFF(CURDATE(), br.due_date) AS days_late
FROM borrow_records br
INNER JOIN books   b ON br.book_id   = b.book_id
INNER JOIN members m ON br.member_id = m.member_id
WHERE br.return_date IS NULL
  AND br.due_date < CURDATE()
ORDER BY days_late DESC;
```

```
+-----------+----------------+------------+------------------------------+------------+-----------+
| borrow_id | member_name    | phone      | title                        | due_date   | days_late |
+-----------+----------------+------------+------------------------------+------------+-----------+
|        21 | Rohan Verma    | 9876543212 | Angels and Demons            | 2026-09-30 |        71 |
|        13 | Rahul Mehta    | 9876543218 | Five Point Someone           | 2026-10-10 |        61 |
|        29 | Karan Malhotra | 9876543220 | Java: The Complete Reference | 2026-10-17 |        54 |
|         7 | Vikram Singh   | 9876543214 | A Clash of Kings             | 2026-10-25 |        46 |
|        10 | Pooja Rao      | 9876543221 | Murder on the Orient Express | 2026-10-27 |        44 |
+-----------+----------------+------------+------------------------------+------------+-----------+
```

### 12.5 Most borrowed books — `GROUP BY`, `HAVING`, `ORDER BY LIMIT` (`06` Q6)

```sql
SELECT b.title, a.author_name, COUNT(br.borrow_id) AS times_borrowed
FROM borrow_records br
INNER JOIN books   b ON br.book_id  = b.book_id
INNER JOIN authors a ON b.author_id = a.author_id
GROUP BY b.title, a.author_name
ORDER BY times_borrowed DESC, b.title
LIMIT 5;
```

```
+------------------------------------------+--------------------+----------------+
| title                                    | author_name        | times_borrowed |
+------------------------------------------+--------------------+----------------+
| Murder on the Orient Express             | Agatha Christie    |              3 |
| A Game of Thrones                        | George R.R. Martin |              2 |
| Harry Potter and the Chamber of Secrets  | J.K. Rowling       |              2 |
| Harry Potter and the Philosopher's Stone | J.K. Rowling       |              2 |
| Java: The Complete Reference             | Herbert Schildt    |              2 |
+------------------------------------------+--------------------+----------------+
```

### 12.6 Most active members (`06` Q7)

```sql
SELECT m.member_name, m.email,
       COUNT(br.borrow_id)   AS total_borrows,
       COUNT(br.return_date) AS books_returned
FROM members m
INNER JOIN borrow_records br ON m.member_id = br.member_id
GROUP BY m.member_id, m.member_name, m.email
ORDER BY total_borrows DESC, m.member_name
LIMIT 5;
```

```
+--------------+--------------------------+---------------+----------------+
| member_name  | email                    | total_borrows | books_returned |
+--------------+--------------------------+---------------+----------------+
| Aarav Sharma | aarav.sharma@example.com |             4 |              3 |
| Arjun Reddy  | arjun.reddy@example.com  |             3 |              2 |
| Diya Patel   | diya.patel@example.com   |             3 |              1 |
| Meera Nair   | meera.nair@example.com   |             3 |              2 |
| Pooja Rao    | pooja.rao@example.com    |             3 |              1 |
+--------------+--------------------------+---------------+----------------+
```

### 12.7 Borrowing statistics by category — subquery + `GROUP BY` (`06` Q8)

```sql
SELECT s.category,
       s.number_of_titles,
       s.total_copies,
       COUNT(br.borrow_id)                        AS total_loans,
       ROUND(COUNT(br.borrow_id) / s.number_of_titles, 2) AS avg_loans_per_title
FROM ( SELECT category, COUNT(*) AS number_of_titles, SUM(total_copies) AS total_copies
       FROM books GROUP BY category ) AS s
INNER JOIN books b           ON b.category = s.category
LEFT  JOIN borrow_records br ON br.book_id  = b.book_id
GROUP BY s.category, s.number_of_titles, s.total_copies
ORDER BY total_loans DESC;
```

```
+-------------+------------------+--------------+-------------+---------------------+
| category    | number_of_titles | total_copies | total_loans | avg_loans_per_title |
+-------------+------------------+--------------+-------------+---------------------+
| Fiction     |                5 |           24 |           8 |                1.60 |
| Mystery     |                3 |           14 |           7 |                2.33 |
| Fantasy     |                4 |           18 |           6 |                1.50 |
| Thriller    |                5 |           20 |           5 |                1.00 |
| History     |                2 |            8 |           3 |                1.50 |
| Biography   |                2 |            6 |           2 |                1.00 |
| Programming |                2 |            7 |           2 |                1.00 |
| Romance     |                2 |            7 |           1 |                0.50 |
+-------------+------------------+--------------+-------------+---------------------+
```

> 💡 **Interview tip:** `total_copies` is summed in a *subquery first*. If you sum a
> book column directly after joining to `borrow_records`, every loan repeats the copies
> of its book and the total is silently inflated — a classic mistake called
> **join fan-out**.

### 12.8 Members who have never borrowed a book — `NOT IN` / `NOT EXISTS` (`07` Q4/Q7)

```sql
SELECT member_id, member_name, email
FROM members
WHERE member_id NOT IN (SELECT member_id FROM borrow_records)
ORDER BY member_name;
```

```
+-----------+-------------+------------------------+
| member_id | member_name | email                  |
+-----------+-------------+------------------------+
|        15 | Imran Khan  | imran.khan@example.com |
|        14 | Neha Gupta  | neha.gupta@example.com |
+-----------+-------------+------------------------+
```

### 12.9 Books that have never been borrowed (`07` Q5)

```sql
SELECT book_id, title, category, total_copies
FROM books
WHERE book_id NOT IN (SELECT book_id FROM borrow_records)
ORDER BY title;
```

```
+---------+---------------------------------------------+-------------+--------------+
| book_id | title                                       | category    | total_copies |
+---------+---------------------------------------------+-------------+--------------+
|      20 | Beginning Programming with Java For Dummies | Programming |            3 |
|      22 | Message in a Bottle                         | Romance     |            3 |
|      25 | The Lost Symbol                             | Thriller    |            4 |
+---------+---------------------------------------------+-------------+--------------+
```

### 12.10 Average borrowing duration — `DATEDIFF` + `AVG` (`06` Q13)

```sql
SELECT ROUND(AVG(DATEDIFF(return_date, borrow_date)), 2) AS avg_borrow_days,
       MIN(DATEDIFF(return_date, borrow_date))           AS shortest_loan_days,
       MAX(DATEDIFF(return_date, borrow_date))           AS longest_loan_days
FROM borrow_records
WHERE status = 'Returned';
```

```
+-----------------+--------------------+-------------------+
| avg_borrow_days | shortest_loan_days | longest_loan_days |
+-----------------+--------------------+-------------------+
|            6.32 |                  5 |                10 |
+-----------------+--------------------+-------------------+
```

### 12.11 Books with low available stock — `CASE` (`06` Q12)

```sql
SELECT b.title, b.category, b.total_copies, b.available_copies,
       CASE WHEN b.available_copies = 0 THEN 'OUT OF STOCK - order now'
            ELSE 'LOW - consider buying more copies' END AS stock_warning
FROM books b
WHERE b.available_copies <= 2
ORDER BY b.available_copies, b.title;
```

```
+---------------------------------+-------------+--------------+------------------+-----------------------------------+
| title                           | category    | total_copies | available_copies | stock_warning                     |
+---------------------------------+-------------+--------------+------------------+-----------------------------------+
| A Clash of Kings                | Fantasy     |            3 |                2 | LOW - consider buying more copies |
| Java: The Complete Reference    | Programming |            4 |                2 | LOW - consider buying more copies |
| The ABC Murders                 | Mystery     |            3 |                2 | LOW - consider buying more copies |
| The Day I Stopped Drinking Milk | Biography   |            3 |                2 | LOW - consider buying more copies |
+---------------------------------+-------------+--------------+------------------+-----------------------------------+
```

### 12.12 Business logic in action — borrow and return with a procedure

```sql
-- lend a book: member 14 (Neha Gupta) borrows book 20
CALL sp_borrow_book(14, 20);
```

Real run (the stock drops **automatically** thanks to the trigger):

```
before : book 20  total_copies = 3 , available_copies = 3
after  : book 20  total_copies = 3 , available_copies = 2

borrow_id | book_id | member_id | borrow_date | due_date   | return_date | status
        36|       20|         14| 2026-12-10  | 2026-12-24 | NULL        | Borrowed
```

```sql
-- give it back
CALL sp_return_book(36);
```

```
borrow_id | book_id | member_id | borrow_date | due_date   | return_date | status
        36|       20|         14| 2026-12-10  | 2026-12-24 | 2026-12-10  | Returned

book 20  available_copies = 3      <-- put back on the shelf
```

And the guards really fire:

```sql
CALL sp_borrow_book(1, 3);     -- Aarav already has this book on loan
-- ERROR 1644 (45000): sp_borrow_book: this member already has this book on loan

UPDATE books SET available_copies = 0 WHERE book_id = 20;
CALL sp_borrow_book(14, 20);   -- nothing left on the shelf
-- ERROR 1644 (45000): sp_borrow_book: no copies available for this book

INSERT INTO borrow_records (book_id, member_id, borrow_date, due_date, status)
VALUES (21, 14, CURDATE(), CURDATE(), 'Borrowed');   -- due date = borrow date
-- ERROR 1644 (45000): borrow_records: due_date must be later than borrow_date
```

Every failed call is rolled back automatically (`EXIT HANDLER → ROLLBACK → RESIGNAL`),
so **the database is never left half-updated**.

---

## 13. How the Files Work (short tour)

| File | What it does in one sentence |
|---|---|
| **01_create_database.sql** | Drops (if present) and re-creates `library_management`, then selects it with `USE`. Running it again = clean slate. |
| **02_create_tables.sql** | Creates the 4 tables with PK/FK/NOT NULL/UNIQUE/CHECK, then the 2 triggers (automatic stock + rule checks) and the 2 stored procedures (`sp_borrow_book`, `sp_return_book`) that wrap lending in a transaction. |
| **03_insert_sample_data.sql** | Inserts 13 authors, 25 books, 15 members and 34 loans. Dates are relative to `CURDATE()`, so you always get fresh *returned*, *still out* and *overdue* examples. |
| **04_basic_queries.sql** | The counter queries: list/search books and members, date formatting, `CASE` labels, `UPDATE`, `DELETE`, and a `START TRANSACTION … ROLLBACK` demo that proves stock and loans change together. |
| **05_joins.sql** | `INNER JOIN` (only matches), `LEFT JOIN` (keep the left side, e.g. authors with no books), `RIGHT JOIN` (keep the right side, e.g. members with no loans), plus 3- and 4-table joins. |
| **06_aggregate_queries.sql** | All the reports: library size, per-category statistics, most borrowed books, most active members, overdue chase list, low stock, average loan length, loans per month. |
| **07_subqueries.sql** | Query-inside-a-query: members/books that were never used (`NOT IN`, `NOT EXISTS`), values compared with `AVG/MAX`, correlated subqueries, derived tables, `ANY`/`ALL`. |
| **08_views.sql** | Five `CREATE OR REPLACE VIEW`s (`v_available_books`, `v_overdue_books`, `v_member_borrowing_summary`, `v_book_borrowing_stats`, `v_category_statistics`) used like normal tables. |

---

## 14. Data Consistency — Why This Design Is Safe

1. **Single source of truth for stock.** `books.available_copies` is only ever changed by
   the triggers, so it can never drift away from `borrow_records`.
2. **Checks before changes.** A trigger validates *dates*, *duplicate active loans* and
   *stock* **before** the row is written; if anything is wrong it raises `SIGNAL` and
   nothing is stored.
3. **Transactions.** `sp_borrow_book` / `sp_return_book` lock the book row
   (`SELECT … FOR UPDATE`), run all checks, perform the work and `COMMIT`. On any error
   the `EXIT HANDLER` executes `ROLLBACK`, so two librarians can never lend the last copy
   at the same time, and a half-finished loan is impossible.
4. **Constraints as a safety net.** Even if someone disables the procedures, `CHECK`,
   `UNIQUE` and `FOREIGN KEY` constraints still reject impossible data.
5. **Views never store data**, so reports always reflect the current tables.

---

## 15. Future Enhancements

1. **More tables** — `publishers`, `book_authors` (many-to-many, several authors per book),
   `fines` (payment per overdue day), `reservations`.
2. **Fine calculation** — `fines = DATEDIFF(return_date, due_date) * rate` with a `CHECK`.
3. **Indexes & EXPLAIN** — run `EXPLAIN SELECT …` on the busiest queries and add covering indexes.
4. **Auditing** — a `loan_audit` table plus an `AFTER UPDATE` trigger that logs who changed what.
5. **Role-based access** — MySQL users `librarian` (all rights) and `guest` (SELECT only).
6. **Events** — a scheduled `EVENT` that sets `status = 'Overdue'` every night
   (`CREATE EVENT … ON SCHEDULE EVERY 1 DAY`).
7. **Export & BI** — export the views to CSV / Power BI dashboards.
8. **Tests** — a `tests/` script with expected results (stored as a `.md` or a test table)
   to prove the schema still behaves after changes.

---

## 16. License & Author

Free to use for learning, interviews and portfolio purposes.
**Library Management Database** — pure SQL, MySQL 8.
