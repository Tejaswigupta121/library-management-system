-- =============================================================
-- 01_create_database.sql
-- Project : Library Management Database
-- Purpose : Creates (and, if it already exists, resets) the
--           database that every other script will use.
-- Run    : FIRST, before 02_create_tables.sql
-- =============================================================

-- Drop the database only if it already exists.
-- This makes the script safe to re-run while you are practising.
DROP DATABASE IF EXISTS library_management;

-- Create the database.
--   CHARACTER SET utf8mb4  -> stores any language / emoji correctly
--   COLLATE ..._unicode_ci -> comparisons are case-insensitive
--                            ( 'Harry' = 'harry' )
CREATE DATABASE library_management
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

-- Switch to the new database. Every statement in the following
-- files is executed inside library_management.
USE library_management;
