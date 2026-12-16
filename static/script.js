document.addEventListener("DOMContentLoaded", function () {

    // Active navigation link

    const links = document.querySelectorAll(
        ".sidebar nav a"
    );

    links.forEach(function (link) {

        if (
            new URL(link.href).pathname ===
            window.location.pathname
        ) {
            link.classList.add("active");
        }

    });


    // Loan calculation

    const loanType = document.getElementById(
        "loan_type_id"
    );

    const principal = document.getElementById(
        "principal_amount"
    );

    const duration = document.getElementById(
        "duration_months"
    );

    if (!loanType || !principal || !duration) {
        return;
    }


    function money(amount) {

        return "Rs. " + amount.toLocaleString(
            "en-PK",
            {
                minimumFractionDigits: 2,
                maximumFractionDigits: 2
            }
        );

    }


    function calculateLoan() {

        const option =
            loanType.options[loanType.selectedIndex];

        const rate = Number(option.dataset.rate || 0);

        const minimum = Number(option.dataset.min || 0);

        const maximum = Number(option.dataset.max || 0);

        const maximumDuration = Number(
            option.dataset.duration || 0
        );

        const amount = Number(principal.value || 0);

        const months = Number(duration.value || 0);

        if (loanType.value) {

            principal.min = minimum;

            principal.max = maximum;

            duration.max = maximumDuration;

            document.getElementById(
                "loan_limits"
            ).textContent =
                "Allowed Amount: " +
                money(minimum) +
                " - " +
                money(maximum) +
                " | Maximum Duration: " +
                maximumDuration +
                " months";

        } else {

            principal.min = "0.01";

            principal.removeAttribute("max");

            duration.removeAttribute("max");

            document.getElementById(
                "loan_limits"
            ).textContent =
                "Select a loan type to see its limits.";

        }

        const interest = amount * rate / 100;

        const total = amount + interest;

        const monthly = months > 0
            ? total / months
            : 0;

        document.getElementById(
            "interest_rate"
        ).textContent = rate + "%";

        document.getElementById(
            "total_interest"
        ).textContent = money(interest);

        document.getElementById(
            "total_payable"
        ).textContent = money(total);

        document.getElementById(
            "monthly_installment"
        ).textContent = money(monthly);

    }

    loanType.addEventListener(
        "change",
        calculateLoan
    );

    principal.addEventListener(
        "input",
        calculateLoan
    );

    duration.addEventListener(
        "input",
        calculateLoan
    );

    calculateLoan();

});