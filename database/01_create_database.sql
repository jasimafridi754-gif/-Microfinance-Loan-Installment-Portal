USE master;
GO

IF DB_ID('MicrofinanceDB') IS NULL
BEGIN
    CREATE DATABASE MicrofinanceDB;
END;
GO

USE MicrofinanceDB;
GO

SELECT DB_NAME() AS CurrentDatabase;
GO