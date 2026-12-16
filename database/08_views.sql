USE MicrofinanceDB;
GO

CREATE OR ALTER VIEW dbo.vw_CustomerLoans

AS

SELECT
    l.LoanID,
    c.CustomerID,
    c.FullName AS CustomerName,
    t.TypeName AS LoanType,
    l.PrincipalAmount,
    l.InterestRate,
    l.DurationMonths,
    l.TotalPayable,
    l.Purpose,
    l.ApplicationDate,
    l.ApprovalDate,
    l.Status

FROM Loans l

INNER JOIN Customers c
    ON l.CustomerID = c.CustomerID

INNER JOIN LoanTypes t
    ON l.LoanTypeID = t.LoanTypeID;
GO
CREATE OR ALTER VIEW dbo.vw_InstallmentStatus

AS

SELECT
    i.InstallmentID,
    i.LoanID,
    i.InstallmentNumber,
    i.DueDate,
    i.InstallmentAmount,

    ISNULL(SUM(p.PaymentAmount), 0)
        AS PaidAmount,

    i.InstallmentAmount -
        ISNULL(SUM(p.PaymentAmount), 0)
        AS RemainingAmount,

    CASE

        WHEN ISNULL(SUM(p.PaymentAmount), 0)
             >= i.InstallmentAmount
        THEN 'Paid'

        WHEN i.DueDate < CAST(GETDATE() AS DATE)
        THEN 'Overdue'

        WHEN ISNULL(SUM(p.PaymentAmount), 0) > 0
        THEN 'Partially Paid'

        ELSE 'Pending'

    END AS PaymentStatus

FROM Installments i

LEFT JOIN Payments p
    ON i.InstallmentID = p.InstallmentID

GROUP BY
    i.InstallmentID,
    i.LoanID,
    i.InstallmentNumber,
    i.DueDate,
    i.InstallmentAmount;
GO
CREATE OR ALTER VIEW dbo.vw_LoanBalances

AS

SELECT
    l.LoanID,
    c.FullName AS CustomerName,
    l.PrincipalAmount,
    l.TotalPayable,

    ISNULL(SUM(p.PaymentAmount), 0)
        AS TotalPaid,

    l.TotalPayable -
        ISNULL(SUM(p.PaymentAmount), 0)
        AS OutstandingBalance,

    l.Status

FROM Loans l

INNER JOIN Customers c
    ON l.CustomerID = c.CustomerID

LEFT JOIN Installments i
    ON l.LoanID = i.LoanID

LEFT JOIN Payments p
    ON i.InstallmentID = p.InstallmentID

WHERE l.Status IN
(
    'Approved',
    'Active',
    'Completed'
)

GROUP BY
    l.LoanID,
    c.FullName,
    l.PrincipalAmount,
    l.TotalPayable,
    l.Status;
GO
CREATE OR ALTER VIEW dbo.vw_OverdueInstallments

AS

SELECT
    s.InstallmentID,
    s.LoanID,
    c.FullName AS CustomerName,
    s.InstallmentNumber,
    s.DueDate,
    s.InstallmentAmount,
    s.PaidAmount,
    s.RemainingAmount,

    DATEDIFF(
        DAY,
        s.DueDate,
        CAST(GETDATE() AS DATE)
    ) AS DaysOverdue

FROM dbo.vw_InstallmentStatus s

INNER JOIN Loans l
    ON s.LoanID = l.LoanID

INNER JOIN Customers c
    ON l.CustomerID = c.CustomerID

WHERE s.PaymentStatus = 'Overdue';
GO
CREATE OR ALTER VIEW dbo.vw_DashboardSummary

AS

SELECT

    (
        SELECT COUNT(*)
        FROM Customers
    ) AS TotalCustomers,

    (
        SELECT COUNT(*)
        FROM Loans
    ) AS TotalApplications,

    (
        SELECT COUNT(*)
        FROM Loans
        WHERE Status = 'Pending'
    ) AS PendingApplications,

    (
        SELECT COUNT(*)
        FROM Loans
        WHERE Status IN ('Approved', 'Active')
    ) AS ActiveLoans,

    (
        SELECT COUNT(*)
        FROM Loans
        WHERE Status = 'Completed'
    ) AS CompletedLoans,

    (
        SELECT ISNULL(SUM(PrincipalAmount), 0)
        FROM Loans
        WHERE Status IN
        ('Approved', 'Active', 'Completed')
    ) AS TotalApprovedPrincipal,

    (
        SELECT ISNULL(SUM(PaymentAmount), 0)
        FROM Payments
    ) AS TotalPaymentsReceived,

    (
        SELECT ISNULL(SUM(OutstandingBalance), 0)
        FROM dbo.vw_LoanBalances
    ) AS TotalOutstandingBalance,

    (
        SELECT COUNT(*)
        FROM dbo.vw_OverdueInstallments
    ) AS OverdueInstallments;
GO