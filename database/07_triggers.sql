USE MicrofinanceDB;
GO

CREATE OR ALTER TRIGGER dbo.trg_Customers_Audit

ON dbo.Customers

AFTER INSERT, UPDATE, DELETE

AS
BEGIN

    SET NOCOUNT ON;

    INSERT INTO dbo.AuditLogs
    (
        TableName,
        RecordID,
        Action,
        OldData,
        NewData,
        ChangedBy
    )
    SELECT
        'Customers',

        COALESCE(i.CustomerID, d.CustomerID),

        CASE
            WHEN d.CustomerID IS NULL THEN 'INSERT'
            WHEN i.CustomerID IS NULL THEN 'DELETE'
            ELSE 'UPDATE'
        END,

        CASE
            WHEN d.CustomerID IS NOT NULL
            THEN (
                SELECT
                    d.CustomerID,
                    d.Occupation,
                    d.MonthlyIncome
                FOR JSON PATH,
                    WITHOUT_ARRAY_WRAPPER
            )
        END,

        CASE
            WHEN i.CustomerID IS NOT NULL
            THEN (
                SELECT
                    i.CustomerID,
                    i.Occupation,
                    i.MonthlyIncome
                FOR JSON PATH,
                    WITHOUT_ARRAY_WRAPPER
            )
        END,

        ORIGINAL_LOGIN()

    FROM inserted i

    FULL OUTER JOIN deleted d
        ON i.CustomerID = d.CustomerID;

END;
GO
USE MicrofinanceDB;
GO

CREATE OR ALTER TRIGGER dbo.trg_Loans_Audit

ON dbo.Loans

AFTER INSERT, UPDATE, DELETE

AS
BEGIN

    SET NOCOUNT ON;

    INSERT INTO dbo.AuditLogs
    (
        TableName,
        RecordID,
        Action,
        OldData,
        NewData,
        ChangedBy
    )

    SELECT
        'Loans',

        COALESCE(i.LoanID, d.LoanID),

        CASE
            WHEN d.LoanID IS NULL THEN 'INSERT'
            WHEN i.LoanID IS NULL THEN 'DELETE'
            ELSE 'UPDATE'
        END,

        CASE
            WHEN d.LoanID IS NOT NULL
            THEN (
                SELECT
                    d.LoanID,
                    d.PrincipalAmount,
                    d.TotalPayable,
                    d.Status,
                    d.ApprovedBy
                FOR JSON PATH,
                    WITHOUT_ARRAY_WRAPPER
            )
        END,

        CASE
            WHEN i.LoanID IS NOT NULL
            THEN (
                SELECT
                    i.LoanID,
                    i.PrincipalAmount,
                    i.TotalPayable,
                    i.Status,
                    i.ApprovedBy
                FOR JSON PATH,
                    WITHOUT_ARRAY_WRAPPER
            )
        END,

        ORIGINAL_LOGIN()

    FROM inserted i

    FULL OUTER JOIN deleted d
        ON i.LoanID = d.LoanID;

END;
GO
USE MicrofinanceDB;
GO

CREATE OR ALTER TRIGGER dbo.trg_Payments_Audit

ON dbo.Payments

AFTER INSERT, UPDATE, DELETE

AS
BEGIN

    SET NOCOUNT ON;

    INSERT INTO dbo.AuditLogs
    (
        TableName,
        RecordID,
        Action,
        OldData,
        NewData,
        ChangedBy
    )

    SELECT
        'Payments',

        COALESCE(i.PaymentID, d.PaymentID),

        CASE
            WHEN d.PaymentID IS NULL THEN 'INSERT'
            WHEN i.PaymentID IS NULL THEN 'DELETE'
            ELSE 'UPDATE'
        END,

        CASE
            WHEN d.PaymentID IS NOT NULL
            THEN (
                SELECT
                    d.PaymentID,
                    d.InstallmentID,
                    d.PaymentAmount,
                    d.PaymentMethod,
                    d.TransactionReference,
                    d.ReceivedBy
                FOR JSON PATH,
                    WITHOUT_ARRAY_WRAPPER
            )
        END,

        CASE
            WHEN i.PaymentID IS NOT NULL
            THEN (
                SELECT
                    i.PaymentID,
                    i.InstallmentID,
                    i.PaymentAmount,
                    i.PaymentMethod,
                    i.TransactionReference,
                    i.ReceivedBy
                FOR JSON PATH,
                    WITHOUT_ARRAY_WRAPPER
            )
        END,

        ORIGINAL_LOGIN()

    FROM inserted i

    FULL OUTER JOIN deleted d
        ON i.PaymentID = d.PaymentID;

END;
GO