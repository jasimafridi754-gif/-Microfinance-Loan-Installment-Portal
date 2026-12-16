import os
import re
import hmac
import secrets
import pyodbc

from decimal import Decimal, InvalidOperation
from functools import wraps
from uuid import uuid4

from flask import (
    Flask,
    render_template,
    request,
    redirect,
    url_for,
    session,
    flash,
    abort
)

from werkzeug.security import check_password_hash
from dotenv import load_dotenv
from db import get_db_connection

load_dotenv()

app = Flask(__name__)
app.secret_key = os.getenv("SECRET_KEY")

if not app.secret_key:
    raise RuntimeError("SECRET_KEY is missing from .env")

app.config.update(
    SESSION_COOKIE_HTTPONLY=True,
    SESSION_COOKIE_SAMESITE="Lax"
)


# ==========================================
# DATABASE HELPERS
# ==========================================

def fetch_all(query, parameters=()):

    connection = get_db_connection()

    try:
        cursor = connection.cursor()
        cursor.execute(query, parameters)

        columns = [
            column[0] for column in cursor.description
        ]

        return [
            dict(zip(columns, row))
            for row in cursor.fetchall()
        ]

    finally:
        connection.close()


def execute_query(query, parameters=()):

    connection = get_db_connection()

    try:
        cursor = connection.cursor()
        cursor.execute(query, parameters)

        result = None

        while True:

            if cursor.description:

                columns = [
                    col[0] for col in cursor.description
                ]

                row = cursor.fetchone()

                if row:
                    result = dict(zip(columns, row))

            if not cursor.nextset():
                break

        connection.commit()

        return result

    except Exception:

        connection.rollback()
        raise

    finally:

        connection.close()


# ==========================================
# SECURITY
# ==========================================

@app.context_processor
def inject_csrf_token():

    if "csrf_token" not in session:
        session["csrf_token"] = secrets.token_hex(32)

    return {
        "csrf_token": session["csrf_token"]
    }


@app.before_request
def protect_forms():

    if request.method == "POST":

        expected = session.get("csrf_token", "")
        supplied = request.form.get("csrf_token", "")

        if not expected or not hmac.compare_digest(
            expected, supplied
        ):
            abort(400)


def login_required(function):

    @wraps(function)
    def decorated_function(*args, **kwargs):

        if "user_id" not in session:
            return redirect(url_for("login"))

        users = fetch_all(
            """
            SELECT UserID, FullName, Role
            FROM Users
            WHERE UserID = ?
            AND IsActive = 1
            AND Role = 'Admin'
            """,
            (session["user_id"],)
        )

        if not users:

            session.clear()

            return redirect(url_for("login"))

        return function(*args, **kwargs)

    return decorated_function


def database_error(error):

    messages = {
        50001: "Invalid administrator.",
        50002: "Loan does not exist.",
        50003: "Only pending loans can be approved.",
        50004: "Loan exceeds allowed limits.",
        50005: "Installments already exist.",
        50006: "Invalid installment amount.",

        50101: "Payment amount must be positive.",
        50102: "Invalid payment method.",
        50103: "Transaction reference is required.",
        50104: "Invalid or inactive user.",
        50105: "Installment does not exist.",
        50106: "Loan is not eligible for payment.",
        50107: "Transaction reference already exists.",
        50108: "Installment is already fully paid.",
        50109: "Payment exceeds remaining installment balance.",

        50201: "Customer CNIC already exists.",
        50202: "Customer not found.",

        50301: "Customer does not exist.",
        50302: "Invalid loan type.",
        50303: "Loan amount exceeds allowed limits.",
        50304: "Invalid loan duration.",
        50305: "Loan purpose is required.",
        50306: "Invalid administrator.",
        50307: "Only pending loans can be rejected.",

        1205: "Database transaction conflict. Please try again.",
        2627: "A record with this unique value already exists.",
        2601: "Duplicate record is not allowed."
    }

    for number, message in messages.items():

        if f"({number})" in str(error):
            return message

    app.logger.error(
        "Database operation failed",
        exc_info=True
    )

    return "Database operation failed. Please try again."


def validate_money(value, allow_zero=False):

    try:

        amount = Decimal(value)

        if not amount.is_finite():
            raise ValueError("Enter a valid amount.")

        if amount < 0:
            raise ValueError("Amount cannot be negative.")

        if not allow_zero and amount == 0:
            raise ValueError("Amount must be greater than zero.")

        if amount > Decimal("9999999999999999.99"):
            raise ValueError("Amount is too large.")

        if amount != amount.quantize(Decimal("0.01")):
            raise ValueError("Use a maximum of two decimal places.")

        return amount

    except InvalidOperation:

        raise ValueError("Enter a valid numeric amount.")


def validate_id(value):

    try:

        number = int(value)

        if number < 1 or number > 2147483647:
            raise ValueError

        return number

    except (ValueError, TypeError):

        raise ValueError("Invalid selection.")


# ==========================================
# HOME AND LOGIN
# ==========================================

@app.route("/")
def home():

    if "user_id" in session:
        return redirect(url_for("dashboard"))

    return redirect(url_for("login"))


@app.route("/login", methods=["GET", "POST"])
def login():

    if request.method == "POST":

        username = request.form.get(
            "username", ""
        ).strip()

        password = request.form.get("password", "")

        users = fetch_all(
            """
            SELECT
                UserID,
                FullName,
                Username,
                PasswordHash,
                Role
            FROM Users
            WHERE Username = ?
            AND IsActive = 1
            AND Role = 'Admin'
            """,
            (username,)
        )

        if users:

            user = users[0]

            if check_password_hash(
                user["PasswordHash"],
                password
            ):

                session.clear()

                session["user_id"] = user["UserID"]
                session["full_name"] = user["FullName"]
                session["role"] = user["Role"]

                flash("Login successful.", "success")

                return redirect(url_for("dashboard"))

        flash("Invalid username or password.", "danger")

    return render_template("login.html")


# ==========================================
# DASHBOARD
# ==========================================

@app.route("/dashboard")
@login_required
def dashboard():

    statistics = fetch_all(
        "SELECT * FROM dbo.vw_DashboardSummary"
    )

    return render_template(
        "dashboard.html",
        stats=statistics[0] if statistics else {}
    )


# ==========================================
# CUSTOMER MANAGEMENT
# ==========================================

@app.route("/customers")
@login_required
def customers():

    search = request.args.get("search", "").strip()

    records = fetch_all(
        """
        SELECT
            CustomerID,
            FullName,
            CNIC,
            Phone,
            Email,
            Address,
            Occupation,
            MonthlyIncome
        FROM Customers
        WHERE FullName LIKE ?
        OR CNIC LIKE ?
        OR Phone LIKE ?
        ORDER BY CustomerID DESC
        """,
        (
            f"%{search}%",
            f"%{search}%",
            f"%{search}%"
        )
    )

    return render_template(
        "customers.html",
        records=records,
        search=search
    )


def customer_form_data():

    return {
        "FullName": request.form.get("full_name", ""),
        "CNIC": request.form.get("cnic", ""),
        "Phone": request.form.get("phone", ""),
        "Email": request.form.get("email", ""),
        "Address": request.form.get("address", ""),
        "Occupation": request.form.get("occupation", ""),
        "MonthlyIncome": request.form.get("monthly_income", "")
    }


def validate_customer_form():

    full_name = request.form.get("full_name", "").strip()
    cnic = request.form.get("cnic", "").strip()
    phone = request.form.get("phone", "").strip()
    email = request.form.get("email", "").strip()
    address = request.form.get("address", "").strip()
    occupation = request.form.get("occupation", "").strip()

    income = validate_money(
        request.form.get("monthly_income", ""),
        allow_zero=True
    )

    if not full_name or len(full_name) > 100:
        raise ValueError("Enter a valid customer name.")

    if not re.fullmatch(r"[0-9]{13}", cnic):
        raise ValueError("CNIC must contain exactly 13 digits.")

    if not re.fullmatch(r"[0-9+() -]{7,20}", phone):
        raise ValueError("Enter a valid phone number.")

    if email and (
        len(email) > 100
        or not re.fullmatch(
            r"[^@\s]+@[^@\s]+\.[^@\s]+", email
        )
    ):
        raise ValueError("Enter a valid email address.")

    if not address or len(address) > 255:
        raise ValueError("Enter a valid address.")

    if len(occupation) > 100:
        raise ValueError("Occupation is too long.")

    return (
        full_name,
        cnic,
        phone,
        email or None,
        address,
        occupation or None,
        income
    )


@app.route("/customers/add", methods=["GET", "POST"])
@login_required
def add_customer():

    customer = {}

    if request.method == "POST":

        customer = customer_form_data()

        try:

            data = validate_customer_form()

            execute_query(
                "EXEC dbo.sp_AddCustomer ?, ?, ?, ?, ?, ?, ?",
                data
            )

            flash(
                "Customer registered successfully.",
                "success"
            )

            return redirect(url_for("customers"))

        except ValueError as error:

            flash(str(error), "danger")

        except pyodbc.Error as error:

            flash(database_error(error), "danger")

    return render_template(
        "customer_form.html",
        customer=customer,
        form_title="Register New Customer"
    )


@app.route(
    "/customers/edit/<int:customer_id>",
    methods=["GET", "POST"]
)
@login_required
def edit_customer(customer_id):

    records = fetch_all(
        "SELECT * FROM Customers WHERE CustomerID = ?",
        (customer_id,)
    )

    if not records:
        abort(404)

    customer = records[0]

    if request.method == "POST":

        customer = customer_form_data()

        try:

            data = validate_customer_form()

            execute_query(
                """
                EXEC dbo.sp_UpdateCustomer
                ?, ?, ?, ?, ?, ?, ?, ?
                """,
                (customer_id,) + data
            )

            flash(
                "Customer updated successfully.",
                "success"
            )

            return redirect(url_for("customers"))

        except ValueError as error:

            flash(str(error), "danger")

        except pyodbc.Error as error:

            flash(database_error(error), "danger")

    return render_template(
        "customer_form.html",
        customer=customer,
        form_title="Edit Customer"
    )


# ==========================================
# LOAN MANAGEMENT
# ==========================================

@app.route("/loans")
@login_required
def loans():

    status = request.args.get("status", "").strip()

    records = fetch_all(
        """
        SELECT *
        FROM dbo.vw_CustomerLoans
        WHERE (? = '' OR Status = ?)
        ORDER BY LoanID DESC
        """,
        (status, status)
    )

    return render_template(
        "loans.html",
        records=records,
        status=status
    )


@app.route("/loans/add", methods=["GET", "POST"])
@login_required
def add_loan():

    customers_list = fetch_all(
        """
        SELECT CustomerID, FullName
        FROM Customers
        ORDER BY FullName
        """
    )

    loan_types = fetch_all(
        """
        SELECT *
        FROM LoanTypes
        WHERE IsActive = 1
        ORDER BY TypeName
        """
    )

    if request.method == "POST":

        try:

            customer_id = validate_id(
                request.form.get("customer_id")
            )

            loan_type_id = validate_id(
                request.form.get("loan_type_id")
            )

            principal = validate_money(
                request.form.get("principal_amount", "")
            )

            duration = validate_id(
                request.form.get("duration_months")
            )

            purpose = request.form.get(
                "purpose", ""
            ).strip()

            if not purpose or len(purpose) > 255:
                raise ValueError("Enter a valid loan purpose.")

            result = execute_query(
                "EXEC dbo.sp_CreateLoan ?, ?, ?, ?, ?",
                (
                    customer_id,
                    loan_type_id,
                    principal,
                    duration,
                    purpose
                )
            )

            flash(
                "Loan application created successfully.",
                "success"
            )

            if result and result.get("LoanID"):

                return redirect(
                    url_for(
                        "loan_details",
                        loan_id=result["LoanID"]
                    )
                )

            return redirect(url_for("loans"))

        except ValueError as error:

            flash(str(error), "danger")

        except pyodbc.Error as error:

            flash(database_error(error), "danger")

    return render_template(
        "loan_form.html",
        customers=customers_list,
        loan_types=loan_types
    )


@app.route("/loans/<int:loan_id>")
@login_required
def loan_details(loan_id):

    records = fetch_all(
        """
        SELECT *
        FROM dbo.vw_CustomerLoans
        WHERE LoanID = ?
        """,
        (loan_id,)
    )

    if not records:
        abort(404)

    installment_records = fetch_all(
        """
        SELECT *
        FROM dbo.vw_InstallmentStatus
        WHERE LoanID = ?
        ORDER BY InstallmentNumber
        """,
        (loan_id,)
    )

    balances = fetch_all(
        """
        SELECT *
        FROM dbo.vw_LoanBalances
        WHERE LoanID = ?
        """,
        (loan_id,)
    )

    return render_template(
        "loan_details.html",
        loan=records[0],
        installments=installment_records,
        balance=balances[0] if balances else None
    )


@app.route(
    "/loans/<int:loan_id>/approve",
    methods=["POST"]
)
@login_required
def approve_loan(loan_id):

    try:

        execute_query(
            "EXEC dbo.sp_ApproveLoan ?, ?",
            (loan_id, session["user_id"])
        )

        flash(
            "Loan approved and installments generated.",
            "success"
        )

    except pyodbc.Error as error:

        flash(database_error(error), "danger")

    return redirect(
        url_for("loan_details", loan_id=loan_id)
    )


@app.route(
    "/loans/<int:loan_id>/reject",
    methods=["POST"]
)
@login_required
def reject_loan(loan_id):

    try:

        execute_query(
            "EXEC dbo.sp_RejectLoan ?, ?",
            (loan_id, session["user_id"])
        )

        flash(
            "Loan application rejected.",
            "success"
        )

    except pyodbc.Error as error:

        flash(database_error(error), "danger")

    return redirect(
        url_for("loan_details", loan_id=loan_id)
    )


# ==========================================
# INSTALLMENT MANAGEMENT
# ==========================================

@app.route("/installments")
@login_required
def installments():

    records = fetch_all(
        """
        SELECT
            s.*,
            c.FullName AS CustomerName
        FROM dbo.vw_InstallmentStatus s

        INNER JOIN Loans l
            ON s.LoanID = l.LoanID

        INNER JOIN Customers c
            ON l.CustomerID = c.CustomerID

        ORDER BY s.LoanID, s.InstallmentNumber
        """
    )

    return render_template(
        "installments.html",
        records=records
    )


# ==========================================
# PAYMENT MANAGEMENT
# ==========================================

@app.route("/payments")
@login_required
def payments():

    records = fetch_all(
        """
        SELECT
            p.PaymentID,
            c.FullName AS CustomerName,
            i.LoanID,
            i.InstallmentNumber,
            p.PaymentAmount,
            p.PaymentMethod,
            p.TransactionReference,
            p.PaymentDate

        FROM Payments p

        INNER JOIN Installments i
            ON p.InstallmentID = i.InstallmentID

        INNER JOIN Loans l
            ON i.LoanID = l.LoanID

        INNER JOIN Customers c
            ON l.CustomerID = c.CustomerID

        ORDER BY p.PaymentID DESC
        """
    )

    return render_template(
        "payments.html",
        records=records
    )


@app.route(
    "/payments/add/<int:installment_id>",
    methods=["GET", "POST"]
)
@login_required
def record_payment(installment_id):

    records = fetch_all(
        """
        SELECT
            s.*,
            c.FullName AS CustomerName
        FROM dbo.vw_InstallmentStatus s

        INNER JOIN Loans l
            ON s.LoanID = l.LoanID

        INNER JOIN Customers c
            ON l.CustomerID = c.CustomerID

        WHERE s.InstallmentID = ?
        """,
        (installment_id,)
    )

    if not records:
        abort(404)

    installment = records[0]

    reference = "TXN-" + uuid4().hex.upper()

    if installment["RemainingAmount"] <= 0:

        flash("Installment is already fully paid.", "danger")

        return redirect(url_for("installments"))

    if request.method == "POST":

        reference = request.form.get(
            "transaction_reference", ""
        ).strip()

        try:

            amount = validate_money(
                request.form.get("payment_amount", "")
            )

            method = request.form.get(
                "payment_method", ""
            )

            remarks = request.form.get(
                "remarks", ""
            ).strip()

            if method not in (
                "Cash",
                "Bank Transfer",
                "EasyPaisa",
                "JazzCash"
            ):
                raise ValueError("Invalid payment method.")

            if not reference or len(reference) > 100:
                raise ValueError("Invalid transaction reference.")

            if len(remarks) > 255:
                raise ValueError("Remarks are too long.")

            if amount > installment["RemainingAmount"]:
                raise ValueError(
                    "Payment exceeds remaining installment balance."
                )

            execute_query(
                """
                EXEC dbo.sp_RecordPayment
                ?, ?, ?, ?, ?, ?
                """,
                (
                    installment_id,
                    amount,
                    method,
                    reference,
                    session["user_id"],
                    remarks or None
                )
            )

            flash(
                "Payment recorded successfully.",
                "success"
            )

            return redirect(url_for("payments"))

        except ValueError as error:

            flash(str(error), "danger")

        except pyodbc.Error as error:

            flash(database_error(error), "danger")

    return render_template(
        "payment_form.html",
        installment=installment,
        reference=reference
    )


# ==========================================
# FINANCIAL REPORTS
# ==========================================

@app.route("/reports")
@login_required
def reports():

    balances = fetch_all(
        "SELECT * FROM dbo.vw_LoanBalances"
    )

    overdue = fetch_all(
        "SELECT * FROM dbo.vw_OverdueInstallments"
    )

    return render_template(
        "reports.html",
        records=balances,
        overdue=overdue
    )


# ==========================================
# AUDIT LOGS
# ==========================================

@app.route("/audit-logs")
@login_required
def audit_logs():

    records = fetch_all(
        """
        SELECT
            AuditID,
            TableName,
            RecordID,
            Action,
            ChangedBy,
            ActionDate,
            OldData,
            NewData
        FROM AuditLogs
        ORDER BY AuditID DESC
        """
    )

    return render_template(
        "audit_logs.html",
        records=records
    )


# ==========================================
# LOGOUT
# ==========================================

@app.route("/logout", methods=["POST"])
@login_required
def logout():

    session.clear()

    return redirect(url_for("login"))


# ==========================================
# START SERVER
# ==========================================

if __name__ == "__main__":

    app.run(
        host="127.0.0.1",
        port=5000,
        debug=False
    )