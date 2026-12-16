USE MicrofinanceDB;
GO
CREATE TABLE Users (
    UserID INT IDENTITY(1,1) PRIMARY KEY,
    FullName NVARCHAR(100) NOT NULL,
    Username NVARCHAR(50) NOT NULL UNIQUE,
    PasswordHash NVARCHAR(255) NOT NULL,
    Role VARCHAR(20) NOT NULL DEFAULT 'Staff',
    IsActive BIT NOT NULL DEFAULT 1,
    CreatedAt DATETIME2 NOT NULL DEFAULT SYSDATETIME(),

    CONSTRAINT CHK_UserRole
        CHECK (Role IN ('Admin', 'Staff'))
);
GO
CREATE TABLE Customers (
    CustomerID INT IDENTITY(1,1) PRIMARY KEY,
    FullName NVARCHAR(100) NOT NULL,
    CNIC VARCHAR(13) NOT NULL UNIQUE,
    Phone VARCHAR(20) NOT NULL,
    Email NVARCHAR(100),
    Address NVARCHAR(255) NOT NULL,
    Occupation NVARCHAR(100),
    MonthlyIncome DECIMAL(18,2) NOT NULL,
    CreatedAt DATETIME2 NOT NULL DEFAULT SYSDATETIME(),

    CONSTRAINT CHK_MonthlyIncome
        CHECK (MonthlyIncome >= 0),

    CONSTRAINT CHK_CNIC
        CHECK (
            LEN(CNIC) = 13
            AND CNIC NOT LIKE '%[^0-9]%'
        )
);
GO
CREATE TABLE LoanTypes (
    LoanTypeID INT IDENTITY(1,1) PRIMARY KEY,
    TypeName NVARCHAR(100) NOT NULL UNIQUE,
    Description NVARCHAR(255),
    InterestRate DECIMAL(5,2) NOT NULL,
    MinimumAmount DECIMAL(18,2) NOT NULL,
    MaximumAmount DECIMAL(18,2) NOT NULL,
    MaximumDuration INT NOT NULL,
    IsActive BIT NOT NULL DEFAULT 1,

    CONSTRAINT CHK_InterestRate
        CHECK (InterestRate BETWEEN 0 AND 100),

    CONSTRAINT CHK_LoanAmountRange
        CHECK (
            MinimumAmount > 0
            AND MaximumAmount >= MinimumAmount
        ),

    CONSTRAINT CHK_MaximumDuration
        CHECK (MaximumDuration > 0)
);
GO
CREATE TABLE Loans (
    LoanID INT IDENTITY(1,1) PRIMARY KEY,
    CustomerID INT NOT NULL,
    LoanTypeID INT NOT NULL,
    PrincipalAmount DECIMAL(18,2) NOT NULL,
    InterestRate DECIMAL(5,2) NOT NULL,
    DurationMonths INT NOT NULL,
    TotalPayable DECIMAL(18,2) NOT NULL,
    Purpose NVARCHAR(255) NOT NULL,
    ApplicationDate DATE NOT NULL DEFAULT CAST(GETDATE() AS DATE),
    ApprovalDate DATE NULL,
    ApprovedBy INT NULL,
    Status VARCHAR(20) NOT NULL DEFAULT 'Pending',

    CONSTRAINT FK_Loans_Customers
        FOREIGN KEY (CustomerID)
        REFERENCES Customers(CustomerID),

    CONSTRAINT FK_Loans_LoanTypes
        FOREIGN KEY (LoanTypeID)
        REFERENCES LoanTypes(LoanTypeID),

    CONSTRAINT FK_Loans_Users
        FOREIGN KEY (ApprovedBy)
        REFERENCES Users(UserID),

    CONSTRAINT CHK_PrincipalAmount
        CHECK (PrincipalAmount > 0),

    CONSTRAINT CHK_LoanInterestRate
        CHECK (InterestRate BETWEEN 0 AND 100),

    CONSTRAINT CHK_DurationMonths
        CHECK (DurationMonths > 0),

    CONSTRAINT CHK_TotalPayable
        CHECK (TotalPayable >= PrincipalAmount),

    CONSTRAINT CHK_LoanStatus
        CHECK (
            Status IN (
                'Pending',
                'Approved',
                'Rejected',
                'Active',
                'Completed'
            )
        )
);
GO
CREATE TABLE Installments (
    InstallmentID INT IDENTITY(1,1) PRIMARY KEY,
    LoanID INT NOT NULL,
    InstallmentNumber INT NOT NULL,
    DueDate DATE NOT NULL,
    InstallmentAmount DECIMAL(18,2) NOT NULL,

    CONSTRAINT FK_Installments_Loans
        FOREIGN KEY (LoanID)
        REFERENCES Loans(LoanID),

    CONSTRAINT UQ_LoanInstallment
        UNIQUE (LoanID, InstallmentNumber),

    CONSTRAINT CHK_InstallmentNumber
        CHECK (InstallmentNumber > 0),

    CONSTRAINT CHK_InstallmentAmount
        CHECK (InstallmentAmount > 0)
);
GO
CREATE TABLE Payments (
    PaymentID INT IDENTITY(1,1) PRIMARY KEY,
    InstallmentID INT NOT NULL,
    PaymentAmount DECIMAL(18,2) NOT NULL,
    PaymentDate DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    PaymentMethod VARCHAR(30) NOT NULL,
    TransactionReference NVARCHAR(100) NOT NULL UNIQUE,
    ReceivedBy INT NOT NULL,
    Remarks NVARCHAR(255),

    CONSTRAINT FK_Payments_Installments
        FOREIGN KEY (InstallmentID)
        REFERENCES Installments(InstallmentID),

    CONSTRAINT FK_Payments_Users
        FOREIGN KEY (ReceivedBy)
        REFERENCES Users(UserID),

    CONSTRAINT CHK_PaymentAmount
        CHECK (PaymentAmount > 0),

    CONSTRAINT CHK_PaymentMethod
        CHECK (
            PaymentMethod IN (
                'Cash',
                'Bank Transfer',
                'EasyPaisa',
                'JazzCash'
            )
        )
);
GO
CREATE TABLE AuditLogs (
    AuditID BIGINT IDENTITY(1,1) PRIMARY KEY,
    TableName NVARCHAR(100) NOT NULL,
    RecordID INT,
    Action VARCHAR(20) NOT NULL,
    OldData NVARCHAR(MAX),
    NewData NVARCHAR(MAX),
    ChangedBy NVARCHAR(128)
        NOT NULL DEFAULT ORIGINAL_LOGIN(),
    ActionDate DATETIME2
        NOT NULL DEFAULT SYSDATETIME(),

    CONSTRAINT CHK_AuditAction
        CHECK (
            Action IN ('INSERT', 'UPDATE', 'DELETE')
        )
);
GO