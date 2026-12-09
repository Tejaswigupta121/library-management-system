# Mermaid ER Diagram - Library Management Database

Paste the block below into any Mermaid renderer
(GitHub README, <https://mermaid.live>, VS Code "Mermaid Preview" plugin,
or the Mermaid section of MySQL Workbench documentation) to see the diagram.

```mermaid
erDiagram
    AUTHORS ||--o{ BOOKS : "writes"
    BOOKS ||--o{ BORROW_RECORDS : "is borrowed as"
    MEMBERS ||--o{ BORROW_RECORDS : "borrows"

    AUTHORS {
        int author_id PK
        varchar author_name UK "NOT NULL"
        varchar country "NOT NULL"
    }

    BOOKS {
        int book_id PK
        varchar title "NOT NULL"
        int author_id FK "NOT NULL -> authors.author_id"
        varchar category "NOT NULL"
        smallint publication_year "NOT NULL, CHECK 1450-2100"
        int total_copies "NOT NULL, CHECK > 0"
        int available_copies "NOT NULL, CHECK 0..total_copies"
    }

    MEMBERS {
        int member_id PK
        varchar member_name "NOT NULL"
        varchar email UK "NOT NULL, CHECK contains @"
        varchar phone UK "NOT NULL"
        date registration_date "NOT NULL"
    }

    BORROW_RECORDS {
        int borrow_id PK
        int book_id FK "NOT NULL -> books.book_id"
        int member_id FK "NOT NULL -> members.member_id"
        date borrow_date "NOT NULL"
        date due_date "NOT NULL, CHECK > borrow_date"
        date return_date "NULL = still out, CHECK >= borrow_date"
        varchar status "NOT NULL IN (Borrowed, Returned, Overdue)"
    }
```

## Relationships in plain English

| Relationship | Type | Meaning |
|---|---|---|
| `authors` 1 --- N `books` | One-to-Many | One author can write many books; a book has exactly one author. |
| `books` 1 --- N `borrow_records` | One-to-Many | One book title can appear in many loans; a loan is about exactly one book. |
| `members` 1 --- N `borrow_records` | One-to-Many | One member can have many loans; a loan belongs to exactly one member. |

## Cardinality summary

```
authors (1) ──────< (∞) books
books   (1) ──────< (∞) borrow_records >────── (∞) members (1)
```

## Rules enforced by the schema

- **Primary keys** (`author_id`, `book_id`, `member_id`, `borrow_id`) are unique
  and auto-incremented.
- **Foreign keys** point to a parent row that must exist first
  (`ON DELETE RESTRICT` protects parents from being deleted while children exist).
- **NOT NULL** on every column that must always have a value.
- **UNIQUE** on `author_name`, `email` and `phone`.
- **CHECK** constraints keep numbers and dates sane
  (`available_copies` between 0 and `total_copies`, `due_date > borrow_date`, ...).
- **Triggers** keep `books.available_copies` correct whenever a loan is created
  or returned, and refuse duplicate active loans.
