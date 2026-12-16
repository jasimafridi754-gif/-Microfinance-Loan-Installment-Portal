USE MicrofinanceDB;
GO

-- Index 1: Customer name search

IF NOT EXISTS
(
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_Customers_FullName'
    AND object_id = OBJECT_ID('dbo.Customers')
)
BEGIN

    CREATE NONCLUSTERED INDEX IX_Customers_FullName

    ON dbo.Customers(FullName)

    INCLUDE (MonthlyIncome);

END;
GO

-- Index 2: Loan search by customer

IF NOT EXISTS
(
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_Loans_CustomerID'
    AND object_id = OBJECT_ID('dbo.Loans')
)
BEGIN

    CREATE NONCLUSTERED INDEX IX_Loans_CustomerID

    ON dbo.Loans(CustomerID);

END;
GO

-- Index 3: Loan status filtering

IF NOT EXISTS
(
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_Loans_Status'
    AND object_id = OBJECT_ID('dbo.Loans')
)
BEGIN

    CREATE NONCLUSTERED INDEX IX_Loans_Status

    ON dbo.Loans(Status)

    INCLUDE (PrincipalAmount, TotalPayable);

END;
GO

-- Index 4: Installment due dates

IF NOT EXISTS
(
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_Installments_DueDate'
    AND object_id = OBJECT_ID('dbo.Installments')
)
BEGIN

    CREATE NONCLUSTERED INDEX IX_Installments_DueDate

    ON dbo.Installments(DueDate)

    INCLUDE (LoanID, InstallmentAmount);

END;
GO

-- Index 5: Installment payment search

IF NOT EXISTS
(
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_Payments_InstallmentID'
    AND object_id = OBJECT_ID('dbo.Payments')
)
BEGIN

    CREATE NONCLUSTERED INDEX IX_Payments_InstallmentID

    ON dbo.Payments(InstallmentID)

    INCLUDE (PaymentAmount, PaymentDate);

END;
GO

-- Index 6: Audit history search

IF NOT EXISTS
(
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_AuditLogs_TableName_ActionDate'
    AND object_id = OBJECT_ID('dbo.AuditLogs')
)
BEGIN

    CREATE NONCLUSTERED INDEX
        IX_AuditLogs_TableName_ActionDate

    ON dbo.AuditLogs(TableName, ActionDate);

END;
GO