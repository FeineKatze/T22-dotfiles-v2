.pragma library

// Tokenizes and evaluates basic math expressions: + - * / ^ (power), %
// (modulo), sqrt(), parentheses, unary minus. Returns null for anything
// that isn't a valid, fully-consumed expression (including plain text,
// which is how this stays out of the way of normal app search queries).

const CONSTANTS = {
    pi: Math.PI,
    e: Math.E,
    tau: 2 * Math.PI
};

function tokenize(input) {
    const tokens = [];
    let i = 0;

    while (i < input.length) {
        const c = input[i];

        if (/\s/.test(c)) {
            i++;
            continue;
        }

        // accepts both "0.5" and the leading-zero-less ".5"
        const numMatch = /^(\d+(\.\d+)?|\.\d+)/.exec(input.slice(i));
        if (numMatch) {
            tokens.push({
                type: "num",
                value: parseFloat(numMatch[0])
            });
            i += numMatch[0].length;
            continue;
        }

        if (c === "π" || c === "τ") {
            tokens.push({
                type: "num",
                value: c === "π" ? Math.PI : 2 * Math.PI,
                constant: true
            });
            i++;
            continue;
        }

        if (/[a-zA-Z]/.test(c)) {
            const wordMatch = /^[a-zA-Z]+/.exec(input.slice(i));
            const word = wordMatch[0];
            if (word in CONSTANTS) {
                tokens.push({
                    type: "num",
                    value: CONSTANTS[word],
                    constant: true
                });
            } else if (word === "sqrt") {
                tokens.push({
                    type: "sqrt"
                });
            } else if (word === "ln" || word === "lg") {
                tokens.push({
                    type: "func",
                    fn: word === "ln" ? Math.log : Math.log10
                });
            } else if (word === "log") {
                // logY(x): base Y written right after the name, eg log2(8)
                const baseMatch = /^\d+(?:\.\d+)?/.exec(input.slice(i + word.length));
                if (!baseMatch)
                    return null;
                const base = parseFloat(baseMatch[0]);
                tokens.push({
                    type: "func",
                    fn: x => Math.log(x) / Math.log(base)
                });
                i += baseMatch[0].length;
            } else {
                return null; // unknown identifier - not a calculator expression
            }
            i += word.length;
            continue;
        }

        if ("+-*/^%()".includes(c)) {
            tokens.push({
                type: c
            });
            i++;
            continue;
        }

        return null; // unrecognized character
    }

    // a bare constant ("e", "pi", "(pi)") is far more likely the start of an
    // app name than a calculation - only count it with something else in it
    if (tokens.every(t => t.constant || t.type === "(" || t.type === ")"))
        return null;

    return tokens;
}

function parse(tokens) {
    let pos = 0;

    function peek() {
        return tokens[pos];
    }
    function advance() {
        return tokens[pos++];
    }

    function parseExpression() {
        let left = parseTerm();
        if (left === null)
            return null;
        while (peek() && (peek().type === "+" || peek().type === "-")) {
            const op = advance().type;
            const right = parseTerm();
            if (right === null)
                return null;
            left = op === "+" ? left + right : left - right;
        }
        return left;
    }

    function parseTerm() {
        let left = parseFactor();
        if (left === null)
            return null;
        while (peek() && (peek().type === "*" || peek().type === "/" || peek().type === "%")) {
            const op = advance().type;
            const right = parseFactor();
            if (right === null)
                return null;
            if (op === "*")
                left = left * right;
            else if (op === "/")
                left = left / right;
            else
                left = left % right;
        }
        return left;
    }

    // '^' is right-associative and binds tighter than unary minus on its
    // right side is handled via parseUnary recursing back into parseFactor
    function parseFactor() {
        const base = parseUnary();
        if (base === null)
            return null;
        if (peek() && peek().type === "^") {
            advance();
            const exponent = parseFactor();
            if (exponent === null)
                return null;
            return Math.pow(base, exponent);
        }
        return base;
    }

    function parseUnary() {
        if (peek() && peek().type === "-") {
            advance();
            const value = parseUnary();
            if (value === null)
                return null;
            return -value;
        }
        return parsePrimary();
    }

    function parsePrimary() {
        const tok = peek();
        if (!tok)
            return null;

        if (tok.type === "num") {
            advance();
            return tok.value;
        }

        if (tok.type === "(") {
            advance();
            const value = parseExpression();
            if (value === null)
                return null;
            if (!peek() || peek().type !== ")")
                return null;
            advance();
            return value;
        }

        if (tok.type === "sqrt" || tok.type === "func") {
            advance();
            if (!peek() || peek().type !== "(")
                return null;
            advance();
            const value = parseExpression();
            if (value === null)
                return null;
            if (!peek() || peek().type !== ")")
                return null;
            advance();
            return tok.type === "sqrt" ? Math.sqrt(value) : tok.fn(value);
        }

        return null;
    }

    const result = parseExpression();
    if (result === null)
        return null;
    if (pos !== tokens.length)
        return null; // leftover tokens - not a fully valid expression

    return result;
}

function formatNumber(n) {
    if (!isFinite(n))
        return "Error";
    if (Number.isInteger(n))
        return n.toString();

    // 12 significant digits, not fixed decimals - toFixed(10) printed the
    // binary representation error of big values (8941698415/1000 gave
    // 8941698.4149999991)
    return String(parseFloat(n.toPrecision(12)));
}

// "1:30 + 2:00 - 0:45" style duration arithmetic - a chain of H:MM (or
// HH:MM) terms joined only by + and - (no *, /, ^, %). Handled separately
// from the general tokenizer/parser above since it's a different value type
// (a duration, not a plain number) that can only ever be added/subtracted.
const TIME_TERM = "\\d{1,2}:\\d{2}";
const TIME_EXPR_RE = new RegExp("^\\s*" + TIME_TERM + "\\s*(?:[+-]\\s*" + TIME_TERM + "\\s*)+$");

function parseTimeTerm(token) {
    const [h, m] = token.split(":").map(Number);
    return h * 60 + m;
}

// "Xd HH:MM" - the day part only appears once the total reaches 24h in
// either direction; negative totals get a single leading "-" rather than
// negative-looking hours/minutes
function formatTimeMath(totalMinutes) {
    const sign = totalMinutes < 0 ? "-" : "";
    const abs = Math.abs(totalMinutes);
    const days = Math.floor(abs / 1440);
    const rem = abs % 1440;
    const hh = String(Math.floor(rem / 60)).padStart(2, "0");
    const mm = String(rem % 60).padStart(2, "0");
    return sign + (days > 0 ? days + "d " : "") + hh + ":" + mm;
}

function evaluateTimeMath(input) {
    if (!TIME_EXPR_RE.test(input))
        return null;

    const termRe = new RegExp("([+-]?)\\s*(" + TIME_TERM + ")", "g");
    let total = 0;
    let m;
    while ((m = termRe.exec(input)) !== null)
        total += (m[1] === "-" ? -1 : 1) * parseTimeTerm(m[2]);

    return formatTimeMath(total);
}

// decimal-hours arithmetic: "1.5h + 0.25h" -> "01.75h" (always two
// decimals, hours padded to two digits, so 00.25h is 15 minutes) - same
// +/- only chain shape as the H:MM math above
const HOURS_TERM = "\\d+(?:\\.\\d+)?h";
const HOURS_EXPR_RE = new RegExp("^\\s*" + HOURS_TERM + "\\s*(?:[+-]\\s*" + HOURS_TERM + "\\s*)+$", "i");

function formatDecimalHours(hours) {
    const sign = hours < 0 ? "-" : "";
    const [whole, frac] = Math.abs(hours).toFixed(2).split(".");
    return sign + whole.padStart(2, "0") + "." + frac + "h";
}

// a lone decimal-hours value ("1.25h", the dot is required so "5h" alone
// stays a plain search) -> clock-style "01:15h"
function formatHoursAsClock(hours) {
    const totalMinutes = Math.round(hours * 60);
    const hh = String(Math.floor(totalMinutes / 60)).padStart(2, "0");
    const mm = String(totalMinutes % 60).padStart(2, "0");
    return hh + ":" + mm + "h";
}

function evaluateDecimalHours(input) {
    if (HOURS_EXPR_RE.test(input)) {
        const termRe = new RegExp("([+-]?)\\s*(\\d+(?:\\.\\d+)?)h", "gi");
        let total = 0;
        let m;
        while ((m = termRe.exec(input)) !== null)
            total += (m[1] === "-" ? -1 : 1) * parseFloat(m[2]);
        return formatDecimalHours(total);
    }

    const single = /^\s*(\d+\.\d+)h\s*$/i.exec(input);
    if (single)
        return formatHoursAsClock(parseFloat(single[1]));

    return null;
}

function evaluate(input) {
    const trimmed = input.trim();
    if (trimmed.length === 0)
        return null;

    const timeResult = evaluateTimeMath(trimmed);
    if (timeResult !== null)
        return timeResult;

    const hoursResult = evaluateDecimalHours(trimmed);
    if (hoursResult !== null)
        return hoursResult;

    // require an operator/function so a bare number (eg. while searching
    // for an app whose name starts with a digit) doesn't show a result
    if (!/[+\-*/^%]|sqrt|ln|lg|log/.test(trimmed))
        return null;

    const tokens = tokenize(trimmed);
    if (!tokens || tokens.length === 0)
        return null;

    const result = parse(tokens);
    if (result === null)
        return null;

    return formatNumber(result);
}
