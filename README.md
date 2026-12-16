# Microfinance Loan and Installment Portal

## Student Information

- Name: Jasim Khan
- Registration ID: 14828
- Program: BS Computer Science
- Semester: 7th
- Section: D
- Subject: Advanced Database Management Systems
- University: CUSIT Peshawar

## Project Description

A web-based microfinance management system developed using Python Flask and Microsoft SQL Server.

The system manages customers, loan applications, loan approvals, installments, payments, financial reports and audit logs.

## Features

- Administrator authentication
- Customer registration and editing
- Customer searching
- Loan application submission
- Automatic interest calculation
- Loan approval and rejection
- Automatic installment generation
- Partial and full payments
- Overpayment prevention
- Automatic loan completion
- Financial reports
- Audit logs

## Requirements

- Python 3
- Microsoft SQL Server
- SQL Server Management Studio
- ODBC Driver 18 for SQL Server
- Visual Studio Code

## Installation

Create a virtual environment:

```powershell
python -m venv .venv
```

Activate the virtual environment:

```powershell
.\.venv\Scripts\Activate.ps1
```

Install dependencies:

```powershell
pip install -r requirements.txt
```

## Database Setup

Restore the provided MicrofinanceDB backup using SQL Server Management Studio.

Alternatively, execute the database creation and development scripts in their required order. Transaction demonstrations, security tests and backup scripts should be executed separately.

Create an authorized restricted SQL Server application login and map it to the MicrofinanceAppUser database user.

Grant the required stored procedure and reading permissions using the provided security scripts.

## Environment Configuration

Copy .env.example to .env.

Configure the SQL Server name, database name, username, password and Flask secret key.

Never publish the actual .env file.

## Run the Application

Test the database connection:

```powershell
python db.py
```

Start Flask:

```powershell
python app.py
```

Open the following address:

http://127.0.0.1:5000

Login using an administrator account configured by the authorized database administrator.

## Database Concepts Implemented

- Relational database design
- Normalization
- Primary and foreign keys
- Constraints
- Stored procedures
- Transactions
- ACID properties
- COMMIT and ROLLBACK
- Transaction isolation
- Locking and blocking
- Deadlock handling
- Views
- Indexes
- Triggers
- Database auditing
- Database roles and permissions
- SQL injection prevention
- Backup and recovery

## Project Structure

```text
AdvancedDatabaseProject/
├── app.py
├── db.py
├── requirements.txt
├── README.md
├── .env.example
├── .gitignore
├── database/
├── templates/
├── static/
└── documentation/
```

## Security Note

This project is intended for educational and local demonstration purposes. It records payments but does not perform real banking transactions.

## Developed By

Jasim Khan — Registration ID 14828

City University of Science and Information Technology, Peshawar.