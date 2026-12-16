USE MicrofinanceDB;
GO

INSERT INTO LoanTypes
(
    TypeName,
    Description,
    InterestRate,
    MinimumAmount,
    MaximumAmount,
    MaximumDuration
)
VALUES
(
    'Business Loan',
    'Loan for starting or expanding a small business',
    10.00, 10000, 500000, 36
),
(
    'Education Loan',
    'Loan for educational expenses',
    5.00, 5000, 200000, 24
),
(
    'Agriculture Loan',
    'Loan for farmers and agricultural activities',
    8.00, 10000, 300000, 24
),
(
    'Emergency Loan',
    'Loan for emergency expenses',
    4.00, 5000, 100000, 12
),
(
    'Personal Loan',
    'Loan for personal expenses',
    12.00, 10000, 250000, 24
);
GO

SELECT * FROM LoanTypes;
USE MicrofinanceDB;
GO

INSERT INTO Customers
(
    FullName,
    CNIC,
    Phone,
    Email,
    Address,
    Occupation,
    MonthlyIncome
)
VALUES
('Ali Khan', '0000000000001', '03000000001',
 'ali@example.com', 'Peshawar', 'Shopkeeper', 45000),

('Ahmed Shah', '0000000000002', '03000000002',
 'ahmed@example.com', 'Mardan', 'Farmer', 35000),

('Usman Ali', '0000000000003', '03000000003',
 'usman@example.com', 'Peshawar', 'Teacher', 55000),

('Bilal Khan', '0000000000004', '03000000004',
 'bilal@example.com', 'Swat', 'Electrician', 40000),

('Hamza Ahmad', '0000000000005', '03000000005',
 'hamza@example.com', 'Nowshera', 'Student', 15000),

('Ayesha Khan', '0000000000006', '03000000006',
 'ayesha@example.com', 'Peshawar', 'Tailor', 30000),

('Fatima Ali', '0000000000007', '03000000007',
 'fatima@example.com', 'Mardan', 'Teacher', 50000),

('Hassan Shah', '0000000000008', '03000000008',
 'hassan@example.com', 'Swabi', 'Farmer', 38000),

('Zain Khan', '0000000000009', '03000000009',
 'zain@example.com', 'Kohat', 'Mechanic', 42000),

('Maryam Ahmad', '0000000000010', '03000000010',
 'maryam@example.com', 'Peshawar', 'Business Owner', 65000);
GO

SELECT * FROM Customers; 
USE MicrofinanceDB;
GO

INSERT INTO Loans
(
    CustomerID,
    LoanTypeID,
    PrincipalAmount,
    InterestRate,
    DurationMonths,
    TotalPayable,
    Purpose,
    Status
)
SELECT
    c.CustomerID,
    t.LoanTypeID,
    v.Amount,
    t.InterestRate,
    v.Duration,
    ROUND(v.Amount + (v.Amount * t.InterestRate / 100), 2),
    v.Purpose,
    'Pending'
FROM
(
    VALUES
    ('0000000000001', 'Business Loan',
     100000.00, 12, 'Expand small shop'),

    ('0000000000002', 'Agriculture Loan',
     50000.00, 10, 'Purchase farming equipment'),

    ('0000000000003', 'Personal Loan',
     80000.00, 12, 'Home renovation'),

    ('0000000000005', 'Education Loan',
     60000.00, 12, 'University fees'),

    ('0000000000006', 'Emergency Loan',
     25000.00, 5, 'Emergency expenses')

) AS v(CNIC, LoanType, Amount, Duration, Purpose)

INNER JOIN Customers c
    ON c.CNIC = v.CNIC

INNER JOIN LoanTypes t
    ON t.TypeName = v.LoanType

WHERE t.IsActive = 1
AND v.Amount BETWEEN t.MinimumAmount AND t.MaximumAmount
AND v.Duration BETWEEN 1 AND t.MaximumDuration
AND NOT EXISTS
(
    SELECT 1
    FROM Loans l
    WHERE l.CustomerID = c.CustomerID
    AND l.LoanTypeID = t.LoanTypeID
    AND l.Purpose = v.Purpose
);
GO

SELECT * FROM Loans;