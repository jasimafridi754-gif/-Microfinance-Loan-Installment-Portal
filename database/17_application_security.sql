USE MicrofinanceDB;
GO

-- Authentication permission

GRANT SELECT ON dbo.Users
TO MicrofinanceAppUser;

-- Table reading permissions

GRANT SELECT ON dbo.Customers
TO MicrofinanceAdmin;

GRANT SELECT ON dbo.LoanTypes
TO MicrofinanceAdmin;

GRANT SELECT ON dbo.Loans
TO MicrofinanceAdmin;

GRANT SELECT ON dbo.Installments
TO MicrofinanceAdmin;

GRANT SELECT ON dbo.Payments
TO MicrofinanceAdmin;

GRANT SELECT ON dbo.AuditLogs
TO MicrofinanceAdmin;

-- View permissions

GRANT SELECT ON dbo.vw_CustomerLoans
TO MicrofinanceAdmin;

GRANT SELECT ON dbo.vw_DashboardSummary
TO MicrofinanceAdmin;

GRANT SELECT ON dbo.vw_InstallmentStatus
TO MicrofinanceAdmin;

GRANT SELECT ON dbo.vw_LoanBalances
TO MicrofinanceAdmin;

GRANT SELECT ON dbo.vw_OverdueInstallments
TO MicrofinanceAdmin;

-- Stored procedure permissions

GRANT EXECUTE ON dbo.sp_AddCustomer
TO MicrofinanceAdmin;

GRANT EXECUTE ON dbo.sp_UpdateCustomer
TO MicrofinanceAdmin;

GRANT EXECUTE ON dbo.sp_CreateLoan
TO MicrofinanceAdmin;

GRANT EXECUTE ON dbo.sp_ApproveLoan
TO MicrofinanceAdmin;

GRANT EXECUTE ON dbo.sp_RejectLoan
TO MicrofinanceAdmin;

GRANT EXECUTE ON dbo.sp_RecordPayment
TO MicrofinanceAdmin;
GO

-- Prevent direct table modifications

DENY INSERT, UPDATE, DELETE
ON dbo.Users TO MicrofinanceAppUser;

DENY INSERT, UPDATE, DELETE
ON dbo.Customers TO MicrofinanceAppUser;

DENY INSERT, UPDATE, DELETE
ON dbo.LoanTypes TO MicrofinanceAppUser;

DENY INSERT, UPDATE, DELETE
ON dbo.Loans TO MicrofinanceAppUser;

DENY INSERT, UPDATE, DELETE
ON dbo.Installments TO MicrofinanceAppUser;

DENY INSERT, UPDATE, DELETE
ON dbo.Payments TO MicrofinanceAppUser;

DENY INSERT, UPDATE, DELETE
ON dbo.AuditLogs TO MicrofinanceAppUser;
GO