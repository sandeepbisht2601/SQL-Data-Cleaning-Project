# SQL Data Cleaning Project | E-Commerce Dataset

## Project Overview

This project focuses on cleaning and transforming raw e-commerce order data using SQL. The dataset contained missing values, duplicate records, inconsistent text formatting, and incorrect data types that could impact business reporting and analysis.

The objective of this project was to clean and standardize raw e-commerce data using real-world SQL data cleaning techniques commonly used in business environments.

---

## Business Problem

Raw business data is often incomplete, inconsistent, and unreliable for reporting. Poor data quality can lead to:

* Incorrect business insights
* Reporting errors
* Duplicate transactions
* Customer data inconsistencies
* Poor decision-making

This project simulates a real-world e-commerce data cleaning workflow performed by data analysts before dashboarding or analysis.

---

## Tasks Performed

### Database & Table Setup

* Created database and raw staging table
* Imported CSV data into MySQL
* Stored raw columns as TEXT to handle dirty data safely

### Data Exploration

* Identified NULL and blank values
* Checked duplicate records
* Detected duplicate order IDs
* Analyzed inconsistent categorical values
* Validated gender and order status fields

### Data Cleaning

* Removed duplicate records
* Standardized text formatting using TRIM and string functions
* Fixed inconsistent category and status values
* Handled missing values
* Converted columns into proper data types
* Cleaned customer and transaction-related fields

---

## SQL Concepts Used

* CREATE DATABASE & TABLE
* LOAD DATA INFILE
* GROUP BY & HAVING
* CASE WHEN
* Aggregate Functions
* Data Type Conversion
* String Functions
* NULL Handling
* Duplicate Detection
* Data Validation Queries

---

## Tools Used

* MySQL
* MS Excel
* CSV Data Import

---

## Project Outcome

Successfully cleaned and standardized raw e-commerce data by removing duplicates, handling missing values, fixing inconsistent formatting, and validating data quality using SQL.

This project demonstrates practical SQL data cleaning skills commonly used by data analysts before reporting, dashboarding, or further analysis.

---

## Project Structure

```sql
SECTION 1 : Database & Table Setup
SECTION 2 : CSV Data Import
SECTION 3 : Data Exploration
SECTION 4 : Data Cleaning
SECTION 5 : Final Clean Dataset
```

---

## Key Learning Outcomes

* Understanding real-world dirty data problems
* Writing business-focused SQL queries
* Performing end-to-end data cleaning using SQL
* Improving data quality for analytics and reporting
* Applying practical SQL concepts used in interviews and industry projects
