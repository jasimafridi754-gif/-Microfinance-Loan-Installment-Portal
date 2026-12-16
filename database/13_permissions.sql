USE MicrofinanceDB;
GO

IF DATABASE_PRINCIPAL_ID('MicrofinanceAdmin') IS NULL
BEGIN
    CREATE ROLE MicrofinanceAdmin;
END;
GO

IF DATABASE_PRINCIPAL_ID('MicrofinanceStaff') IS NULL
BEGIN
    CREATE ROLE MicrofinanceStaff;
END;
GO

IF DATABASE_PRINCIPAL_ID('MicrofinanceViewer') IS NULL
BEGIN
    CREATE ROLE MicrofinanceViewer;
END;
GO