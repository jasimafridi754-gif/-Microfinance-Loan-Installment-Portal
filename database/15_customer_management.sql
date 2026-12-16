USE MicrofinanceDB;
GO

CREATE OR ALTER PROCEDURE dbo.sp_AddCustomer

    @FullName NVARCHAR(100),
    @CNIC VARCHAR(13),
    @Phone VARCHAR(20),
    @Email NVARCHAR(100),
    @Address NVARCHAR(255),
    @Occupation NVARCHAR(100),
    @MonthlyIncome DECIMAL(18,2)

AS
BEGIN

    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY

        BEGIN TRANSACTION;

        IF EXISTS
        (
            SELECT 1
            FROM Customers WITH (UPDLOCK, HOLDLOCK)
            WHERE CNIC = @CNIC
        )
        BEGIN
            THROW 50201, 'Customer CNIC already exists.', 1;
        END;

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
        (
            @FullName,
            @CNIC,
            @Phone,
            @Email,
            @Address,
            @Occupation,
            @MonthlyIncome
        );

        COMMIT TRANSACTION;

    END TRY

    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;

END;
GO


CREATE OR ALTER PROCEDURE dbo.sp_UpdateCustomer

    @CustomerID INT,
    @FullName NVARCHAR(100),
    @CNIC VARCHAR(13),
    @Phone VARCHAR(20),
    @Email NVARCHAR(100),
    @Address NVARCHAR(255),
    @Occupation NVARCHAR(100),
    @MonthlyIncome DECIMAL(18,2)

AS
BEGIN

    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY

        BEGIN TRANSACTION;

        IF EXISTS
        (
            SELECT 1
            FROM Customers WITH (UPDLOCK, HOLDLOCK)
            WHERE CNIC = @CNIC
            AND CustomerID <> @CustomerID
        )
        BEGIN
            THROW 50201, 'Customer CNIC already exists.', 1;
        END;

        UPDATE Customers
        SET
            FullName = @FullName,
            CNIC = @CNIC,
            Phone = @Phone,
            Email = @Email,
            Address = @Address,
            Occupation = @Occupation,
            MonthlyIncome = @MonthlyIncome
        WHERE CustomerID = @CustomerID;

        IF @@ROWCOUNT = 0
        BEGIN
            THROW 50202, 'Customer not found.', 1;
        END;

        COMMIT TRANSACTION;

    END TRY

    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;

END;
GO

GRANT EXECUTE ON dbo.sp_AddCustomer
TO MicrofinanceAdmin;

GRANT EXECUTE ON dbo.sp_UpdateCustomer
TO MicrofinanceAdmin;
GO