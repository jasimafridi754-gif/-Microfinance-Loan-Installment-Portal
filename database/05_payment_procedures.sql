USE MicrofinanceDB;
GO

CREATE OR ALTER PROCEDURE dbo.sp_RecordPayment

    @InstallmentID INT,
    @PaymentAmount DECIMAL(18,2),
    @PaymentMethod VARCHAR(30),
    @TransactionReference NVARCHAR(100),
    @ReceivedBy INT,
    @Remarks NVARCHAR(255) = NULL

AS
BEGIN

    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @LoanID INT;
    DECLARE @InstallmentAmount DECIMAL(18,2);
    DECLARE @AlreadyPaid DECIMAL(18,2);
    DECLARE @RemainingAmount DECIMAL(18,2);
    DECLARE @LoanStatus VARCHAR(20);
    DECLARE @TotalPayable DECIMAL(18,2);
    DECLARE @TotalLoanPaid DECIMAL(18,2);

    BEGIN TRY

        BEGIN TRANSACTION;

        -- Validate payment amount

        IF @PaymentAmount IS NULL OR @PaymentAmount <= 0
        BEGIN
            THROW 50101, 'Payment amount must be positive.', 1;
        END;

        -- Validate payment method

        IF @PaymentMethod IS NULL OR @PaymentMethod NOT IN
        (
            'Cash',
            'Bank Transfer',
            'EasyPaisa',
            'JazzCash'
        )
        BEGIN
            THROW 50102, 'Invalid payment method.', 1;
        END;

        -- Validate transaction reference

        IF @TransactionReference IS NULL
           OR LEN(TRIM(@TransactionReference)) = 0
        BEGIN
            THROW 50103, 'Transaction reference is required.', 1;
        END;

        -- Verify authorized user

        IF NOT EXISTS
        (
            SELECT 1
            FROM Users WITH (HOLDLOCK)
            WHERE UserID = @ReceivedBy
            AND IsActive = 1
            AND Role IN ('Admin', 'Staff')
        )
        BEGIN
            THROW 50104, 'Invalid or inactive user.', 1;
        END;

        -- Find the related loan

        SELECT @LoanID = LoanID
        FROM Installments
        WHERE InstallmentID = @InstallmentID;

        IF @LoanID IS NULL
        BEGIN
            THROW 50105, 'Installment does not exist.', 1;
        END;

        -- Lock loan to prevent conflicting payments

        SELECT
            @LoanStatus = Status,
            @TotalPayable = TotalPayable
        FROM Loans WITH (UPDLOCK, HOLDLOCK)
        WHERE LoanID = @LoanID;

        IF @LoanStatus IS NULL
           OR @LoanStatus NOT IN ('Approved', 'Active')
        BEGIN
            THROW 50106, 'Loan is not eligible for payment.', 1;
        END;

        -- Lock installment

        SELECT
            @InstallmentAmount = InstallmentAmount
        FROM Installments WITH (UPDLOCK, HOLDLOCK)
        WHERE InstallmentID = @InstallmentID
        AND LoanID = @LoanID;

        IF @InstallmentAmount IS NULL
        BEGIN
            THROW 50105, 'Installment does not exist.', 1;
        END;

        -- Calculate previous payments

        SELECT
            @AlreadyPaid = ISNULL(SUM(PaymentAmount), 0)
        FROM Payments
        WHERE InstallmentID = @InstallmentID;

        -- Calculate remaining balance

        SET @RemainingAmount =
            @InstallmentAmount - @AlreadyPaid;

        -- Prevent duplicate transaction

        IF EXISTS
        (
            SELECT 1
            FROM Payments
            WHERE TransactionReference = @TransactionReference
        )
        BEGIN
            THROW 50107, 'Transaction reference already exists.', 1;
        END;

        -- Prevent payment against paid installment

        IF @RemainingAmount <= 0
        BEGIN
            THROW 50108, 'Installment is already fully paid.', 1;
        END;

        -- Prevent overpayment

        IF @PaymentAmount > @RemainingAmount
        BEGIN
            THROW 50109, 'Payment exceeds remaining installment balance.', 1;
        END;

        -- Insert payment record

        INSERT INTO Payments
        (
            InstallmentID,
            PaymentAmount,
            PaymentMethod,
            TransactionReference,
            ReceivedBy,
            Remarks
        )
        VALUES
        (
            @InstallmentID,
            @PaymentAmount,
            @PaymentMethod,
            @TransactionReference,
            @ReceivedBy,
            @Remarks
        );

        -- Calculate total loan payments

        SELECT
            @TotalLoanPaid = ISNULL(SUM(p.PaymentAmount), 0)
        FROM Payments p
        INNER JOIN Installments i
            ON p.InstallmentID = i.InstallmentID
        WHERE i.LoanID = @LoanID;

        -- Automatically update loan status

        IF @TotalLoanPaid = @TotalPayable
        BEGIN

            UPDATE Loans
            SET Status = 'Completed'
            WHERE LoanID = @LoanID;

        END
        ELSE
        BEGIN

            UPDATE Loans
            SET Status = 'Active'
            WHERE LoanID = @LoanID;

        END;

        COMMIT TRANSACTION;

        SELECT
            'PAYMENT RECORDED SUCCESSFULLY' AS Message,
            @InstallmentID AS InstallmentID,
            @PaymentAmount AS AmountPaid,
            @RemainingAmount - @PaymentAmount
                AS InstallmentRemaining,
            @TotalLoanPaid AS TotalLoanPaid,
            @TotalPayable - @TotalLoanPaid
                AS LoanRemaining;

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