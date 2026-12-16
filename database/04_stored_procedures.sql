USE MicrofinanceDB;
GO

CREATE OR ALTER PROCEDURE dbo.sp_ApproveLoan
    @LoanID INT,
    @ApprovedBy INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @TotalPayable DECIMAL(18,2);
    DECLARE @DurationMonths INT;
    DECLARE @MonthlyAmount DECIMAL(18,2);
    DECLARE @CurrentAmount DECIMAL(18,2);
    DECLARE @PrincipalAmount DECIMAL(18,2);
    DECLARE @LoanTypeID INT;
    DECLARE @Status VARCHAR(20);
    DECLARE @Counter INT = 1;
    DECLARE @ApprovalDate DATE = CAST(GETDATE() AS DATE);

    BEGIN TRY

        BEGIN TRANSACTION;

        -- Verify administrator
        IF NOT EXISTS
        (
            SELECT 1
            FROM Users WITH (HOLDLOCK)
            WHERE UserID = @ApprovedBy
            AND Role = 'Admin'
            AND IsActive = 1
        )
        BEGIN
            THROW 50001, 'Invalid administrator.', 1;
        END;

        -- Retrieve and lock the loan
        SELECT
            @TotalPayable = TotalPayable,
            @DurationMonths = DurationMonths,
            @PrincipalAmount = PrincipalAmount,
            @LoanTypeID = LoanTypeID,
            @Status = Status
        FROM Loans WITH (UPDLOCK, HOLDLOCK)
        WHERE LoanID = @LoanID;

        -- Check whether the loan exists
        IF @Status IS NULL
        BEGIN
            THROW 50002, 'Loan does not exist.', 1;
        END;

        -- Check loan status
        IF @Status <> 'Pending'
        BEGIN
            THROW 50003, 'Only pending loans can be approved.', 1;
        END;

        -- Validate loan limits
        IF NOT EXISTS
        (
            SELECT 1
            FROM LoanTypes WITH (HOLDLOCK)
            WHERE LoanTypeID = @LoanTypeID
            AND IsActive = 1
            AND @PrincipalAmount BETWEEN MinimumAmount
                                     AND MaximumAmount
            AND @DurationMonths BETWEEN 1 AND MaximumDuration
        )
        BEGIN
            THROW 50004, 'Loan exceeds allowed limits.', 1;
        END;

        -- Prevent duplicate installments
        IF EXISTS
        (
            SELECT 1
            FROM Installments
            WHERE LoanID = @LoanID
        )
        BEGIN
            THROW 50005, 'Installments already exist.', 1;
        END;

        -- Calculate monthly installment
        SET @MonthlyAmount =
            ROUND(@TotalPayable / @DurationMonths, 2, 1);

        IF @MonthlyAmount <= 0
        BEGIN
            THROW 50006, 'Invalid installment amount.', 1;
        END;

        -- Approve the loan
        UPDATE Loans
        SET
            Status = 'Approved',
            ApprovalDate = @ApprovalDate,
            ApprovedBy = @ApprovedBy
        WHERE LoanID = @LoanID;

        -- Generate monthly installments
        WHILE @Counter <= @DurationMonths
        BEGIN

            IF @Counter = @DurationMonths
            BEGIN
                SET @CurrentAmount =
                    @TotalPayable -
                    (@MonthlyAmount * (@DurationMonths - 1));
            END
            ELSE
            BEGIN
                SET @CurrentAmount = @MonthlyAmount;
            END;

            INSERT INTO Installments
            (
                LoanID,
                InstallmentNumber,
                DueDate,
                InstallmentAmount
            )
            VALUES
            (
                @LoanID,
                @Counter,
                DATEADD(MONTH, @Counter, @ApprovalDate),
                @CurrentAmount
            );

            SET @Counter = @Counter + 1;

        END;

        COMMIT TRANSACTION;

        SELECT
            'LOAN APPROVED SUCCESSFULLY' AS Message,
            @LoanID AS LoanID,
            @DurationMonths AS TotalInstallments,
            @TotalPayable AS TotalPayable;

    END TRY

    BEGIN CATCH

        IF XACT_STATE() <> 0
        BEGIN
            ROLLBACK TRANSACTION;
        END;

        THROW;

    END CATCH;

END;
GO