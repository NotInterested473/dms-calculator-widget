.pragma library

// Pure calculator logic (Windows "Standard" behaviour: operators run left to right).
var MAX_DIGITS = 16;
var SYMBOL = { "+": "+", "-": "−", "*": "×", "/": "÷" };

function initial() {
    return {
        typed: "0",      // text being typed, or null when showing a computed value
        value: 0,
        acc: null,       // left operand
        op: null,
        pending: false,  // right operand has been entered
        expr: "",
        error: "",
        answer: "",      // last answer, shown on the bar pill
        repeatOp: null,
        repeatValue: 0,
        memory: [],
        history: []
    };
}

function current(s) {
    return s.typed !== null ? Number(s.typed) : s.value;
}

function group(text) {
    var parts = text.split(".");
    parts[0] = parts[0].replace(/\B(?=(\d{3})+(?!\d))/g, ",");
    return parts.join(".");
}

function format(n) {
    if (n === 0)
        return "0";
    var abs = Math.abs(n);
    if (abs >= 1e16 || abs < 1e-9) {
        return n.toExponential(9).replace(/\.?0+e/, "e");
    }
    var text = n.toPrecision(15);
    if (text.indexOf("e") !== -1)
        text = Number(text).toFixed(20);
    if (text.indexOf(".") !== -1)
        text = text.replace(/\.?0+$/, "");
    return group(text);
}

function display(s) {
    if (s.error)
        return s.error;
    return s.typed !== null ? group(s.typed) : format(s.value);
}

function fail(s, message) {
    s.error = message;
    s.answer = "";
    s.acc = null;
    s.op = null;
    s.repeatOp = null;
    s.pending = false;
    return s;
}

function compute(a, op, b) {
    var r;
    if (op === "+")
        r = a + b;
    else if (op === "-")
        r = a - b;
    else if (op === "*")
        r = a * b;
    else {
        if (b === 0)
            return { error: a === 0 ? "Result is undefined" : "Cannot divide by zero" };
        r = a / b;
    }
    if (!isFinite(r))
        return { error: "Overflow" };
    // hide float noise such as 0.1 + 0.2 - 0.3
    if ((op === "+" || op === "-") && Math.abs(r) < 1e-15 * Math.max(Math.abs(a), Math.abs(b)))
        r = 0;
    return { value: r };
}

function setValue(s, v) {
    s.value = v === 0 ? 0 : v;
    s.typed = null;
}

function addHistory(s, expr, v) {
    s.history = [{ expr: expr, value: v }].concat(s.history).slice(0, 20);
}

// Returns a new state; never mutates the one passed in.
function press(state, key) {
    var s = Object.assign({}, state);
    var isDigit = /^[0-9]$/.test(key);

    if (key === "C") {
        var fresh = initial();
        fresh.memory = s.memory;
        fresh.history = s.history;
        return fresh;
    }
    if (s.error) {
        if (!isDigit && key !== "." && key !== "CE" && key !== "BS" && key !== "=" && key !== "MR")
            return s;
        var reset = initial();
        reset.memory = s.memory;
        reset.history = s.history;
        s = reset;
        if (key === "CE" || key === "BS" || key === "=")
            return s;
    }

    // typing after "=" or a unary result starts a new calculation
    if ((isDigit || key === ".") && s.op === null)
        s.expr = "";

    if (isDigit || key === ".") {
        var t = s.typed;
        if (t === null || (s.op !== null && !s.pending))
            t = "0";
        if (key === ".") {
            if (t.indexOf(".") === -1)
                t += ".";
        } else if (t === "0") {
            t = key;
        } else if (t === "-0") {
            t = "-" + key;
        } else if (t.replace(/[^0-9]/g, "").length < MAX_DIGITS) {
            t += key;
        }
        s.typed = t;
        s.pending = true;
        return s;
    }

    var x = current(s);

    switch (key) {
    case "BS":
        if (s.typed !== null && (s.op === null || s.pending)) {
            s.typed = s.typed.slice(0, -1);
            if (s.typed === "" || s.typed === "-")
                s.typed = "0";
        }
        return s;
    case "CE":
        s.typed = "0";
        s.pending = s.op !== null;
        if (s.op === null)
            s.expr = "";
        return s;
    case "neg":
        if (s.typed !== null && (s.op === null || s.pending)) {
            if (s.typed !== "0")
                s.typed = s.typed.charAt(0) === "-" ? s.typed.slice(1) : "-" + s.typed;
        } else {
            setValue(s, -x);
            s.pending = true;
        }
        return s;
    case "+":
    case "-":
    case "*":
    case "/":
        if (s.op !== null && s.pending) {
            var chained = compute(s.acc, s.op, x);
            if (chained.error)
                return fail(s, chained.error);
            x = chained.value;
            s.answer = format(x);
        } else if (s.op !== null) {
            x = s.acc;
        }
        s.acc = x;
        s.op = key;
        s.pending = false;
        s.repeatOp = null;
        setValue(s, x);
        s.expr = format(x) + " " + SYMBOL[key];
        return s;
    case "=":
        var a, op, b;
        if (s.op !== null) {
            a = s.acc;
            op = s.op;
            b = s.pending ? x : s.acc;
        } else if (s.repeatOp !== null) {
            a = x;
            op = s.repeatOp;
            b = s.repeatValue;
        } else {
            setValue(s, x);
            s.expr = format(x) + " =";
            s.answer = format(x);
            return s;
        }
        var result = compute(a, op, b);
        s.expr = format(a) + " " + SYMBOL[op] + " " + format(b) + " =";
        if (result.error)
            return fail(s, result.error);
        s.repeatOp = op;
        s.repeatValue = b;
        s.acc = null;
        s.op = null;
        s.pending = false;
        setValue(s, result.value);
        s.answer = format(result.value);
        addHistory(s, s.expr, result.value);
        return s;
    case "%":
        var p = 0;
        if (s.op === "+" || s.op === "-")
            p = s.acc * x / 100;
        else if (s.op !== null)
            p = x / 100;
        setValue(s, p);
        s.pending = true;
        if (s.op !== null)
            s.expr = format(s.acc) + " " + SYMBOL[s.op] + " " + format(p);
        return s;
    case "inv":
    case "sqr":
    case "sqrt":
        var label, r;
        if (key === "inv") {
            label = "1/(" + format(x) + ")";
            if (x === 0)
                return fail(s, "Cannot divide by zero");
            r = 1 / x;
        } else if (key === "sqr") {
            label = "sqr(" + format(x) + ")";
            r = x * x;
        } else {
            label = "√(" + format(x) + ")";
            if (x < 0)
                return fail(s, "Invalid input");
            r = Math.sqrt(x);
        }
        if (!isFinite(r))
            return fail(s, "Overflow");
        setValue(s, r);
        s.answer = format(r);
        if (s.op !== null) {
            s.pending = true;
            s.expr = format(s.acc) + " " + SYMBOL[s.op] + " " + label;
        } else {
            s.repeatOp = null;
            s.expr = label;
            addHistory(s, label + " =", r);
        }
        return s;
    case "MS":
        s.memory = [x].concat(s.memory).slice(0, 10);
        setValue(s, x);
        return s;
    case "MC":
        s.memory = [];
        return s;
    case "MR":
        if (s.memory.length) {
            setValue(s, s.memory[0]);
            s.pending = true;
        }
        return s;
    case "M+":
    case "M-":
        var m = s.memory.length ? s.memory.slice() : [0];
        m[0] = m[0] + (key === "M+" ? x : -x);
        if (!isFinite(m[0]))
            return fail(s, "Overflow");
        s.memory = m;
        setValue(s, x);
        return s;
    }
    return s;
}

// Put a history or memory value back on the display.
function recall(state, v) {
    var s = Object.assign({}, state);
    s.error = "";
    if (s.op === null)
        s.expr = "";
    setValue(s, v);
    s.pending = true;
    return s;
}
