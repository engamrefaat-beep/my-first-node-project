const display = document.getElementById("display");
const buttons = document.querySelectorAll(".buttons button");

buttons.forEach(button => {
    button.addEventListener("click", function () {

        const value = this.innerText;

        if (value === "AC") {
            display.value = "0";
        }

        else if (value === "DEL") {
            display.value = display.value.slice(0, -1) || "0";
        }

        else if (value === "=") {
            try {
                const expression = display.value;

                if (!expression.trim()) 
                    {
                   display.value = "0";
                    return;
                    }

                if (!/^[0-9+\-*/%. ]+$/.test(expression)) {
                    throw new Error("Invalid");
                }

                const result = Function(
                    '"use strict"; return (' + expression + ')'
                )();

                if (!Number.isFinite(result)) {
                    throw new Error("Invalid");
                }

                display.value = result;

            } catch {
                display.value = "Error";
            }
        }

        else {
            if (display.value === "0" || display.value === "Error") {
                display.value = value;
            } else {
                display.value += value;
            }
        }

    });
});
