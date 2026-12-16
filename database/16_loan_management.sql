USE MicrofinanceDB;
GO

CREATE OR ALTER PROCEDURE dbo.sp_CreateLoan

    @CustomerID INT,
    @LoanTypeID INT,
    @PrincipalAmount DECIMAL(18,2),
    @DurationMonths INT,
    @Purpose NVARCHAR(255)

AS
BEGIN

    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @InterestRate DECIMAL(5,2);
    DECLARE @MinimumAmount DECIMAL(18,2);
    DECLARE @MaximumAmount DECIMAL(18,2);
    DECLARE @MaximumDuration INT;
    DECLARE @TotalPayable DECIMAL(18,2);

    BEGIN TRY

        BEGIN TRANSACTION;

        IF NOT EXISTS
        (
            SELECT 1
            FROM Customers WITH (HOLDLOCK)
            WHERE CustomerID = @CustomerID
        )
        BEGIN
            THROW 50301, 'Customer does not exist.', 1;
        END;

        SELECT
            @InterestRate = InterestRate,
            @MinimumAmount = MinimumAmount,
            @MaximumAmount = MaximumAmount,
            @MaximumDuration = MaximumDuration
        FROM LoanTypes WITH (HOLDLOCK)
        WHERE LoanTypeID = @LoanTypeID
        AND IsActive = 1;

        IF @InterestRate IS NULL
        BEGIN
            THROW 50302, 'Invalid loan type.', 1;
        END;

        IF @PrincipalAmount IS NULL
        OR @PrincipalAmount < @MinimumAmount
        OR @PrincipalAmount > @MaximumAmount
        BEGIN
            THROW 50303, 'Loan amount exceeds allowed limits.', 1;
        END;

        IF @DurationMonths IS NULL
        OR @DurationMonths < 1
        OR @DurationMonths > @MaximumDuration
        BEGIN
            THROW 50304, 'Invalid loan duration.', 1;
        END;

        IF @Purpose IS NULL
        OR LEN(TRIM(@Purpose)) = 0
        BEGIN
            THROW 50305, 'Loan purpose is required.', 1;
        END;

        SET @TotalPayable = ROUND(
            @PrincipalAmount +
            (@PrincipalAmount * @InterestRate / 100),
            2
        );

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
        VALUES
        (
            @CustomerID,
            @LoanTypeID,
            @PrincipalAmount,
            @InterestRate,
            @DurationMonths,
            @TotalPayable,
            @Purpose,
            'Pending'
        );

        DECLARE @LoanID INT = SCOPE_IDENTITY();

        COMMIT TRANSACTION;

        SELECT
            @LoanID AS LoanID,
            @TotalPayable AS TotalPayable,
            'LOAN APPLICATION CREATED' AS Message;

    END TRY

    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;

END;
GOUSE MicrofinanceDB;
GO

CREATE OR ALTER PROCEDURE dbo.sp_RejectLoan

    @LoanID INT,
    @RejectedBy INT

AS
BEGIN

    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY

        BEGIN TRANSACTION;

        IF NOT EXISTS
        (
            SELECT 1
            FROM Users WITH (HOLDLOCK)
            WHERE UserID = @RejectedBy
            AND Role = 'Admin'
            AND IsActive = 1
        )
        BEGIN
            THROW 50306, 'Invalid administrator.', 1;
        END;

        UPDATE Loans
        SET Status = 'Rejected'
        WHERE LoanID = @LoanID
        AND Status = 'Pending';

        IF @@ROWCOUNT = 0
        BEGIN
            THROW 50307, 'Only pending loans can be rejected.', 1;
        END;

        COMMIT TRANSACTION;

        SELECT 'LOAN REJECTED SUCCESSFULLY' AS Message;

    END TRY

    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;

END;
GO

GRANT EXECUTE ON dbo.sp_CreateLoan
TO MicrofinanceAdmin;

GRANT EXECUTE ON dbo.sp_RejectLoan
TO MicrofinanceAdmin;
GO