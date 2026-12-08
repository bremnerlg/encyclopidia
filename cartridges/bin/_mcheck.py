import random, re, sys
import sympy as sp
from sympy.parsing.sympy_parser import parse_expr, standard_transformations, implicit_multiplication_application, convert_xor

tol = 1e-9
T = standard_transformations + (implicit_multiplication_application, convert_xor)
LOCAL = {"e": sp.E, "pi": sp.pi, "i": sp.I, "ln": sp.log, "arcsin": sp.asin, "arccos": sp.acos, "arctan": sp.atan}

def clean(s):
    s = s.strip().replace("\\cdot", "*").replace("\\pi", "pi").replace("−", "-").replace("×", "*")
    s = s.replace("·", "*").replace("π", "pi").replace("∞", "oo")
    s = re.sub(r"√\s*\(", "sqrt(", s)
    s = re.sub(r"√\s*([A-Za-z0-9_.]+)", r"sqrt(\1)", s)
    s = re.sub(r"\\frac\{([^{}]*)\}\{([^{}]*)\}", r"((\1)/(\2))", s)
    s = re.sub(r"\\sqrt\{([^{}]*)\}", r"sqrt(\1)", s)
    s = s.replace("\\left", "").replace("\\right", "").replace("{", "(").replace("}", ")") if s[:1] not in "{[" else s
    return s

SAFE = re.compile(r"[\w\s+\-*/^().,=<>!|{}\[\]]*")
BAD = re.compile(r"__|import|lambda|exec|eval|open|getattr", re.I)

def parse(s):
    if not s.strip(): raise ValueError("empty input")
    if BAD.search(s): raise ValueError("disallowed text in expression")
    s = clean(s)
    if BAD.search(s): raise ValueError("disallowed text in expression")
    if not SAFE.fullmatch(s): raise ValueError("disallowed characters in expression")
    if s[:1] in "{[" and s[-1:] in "}]":
        inner = s[1:-1].strip()
        items = [parse(x) for x in split_top(inner)] if inner else []
        return ("set" if s[0] == "{" else "list", items)
    if "=" in s and "==" not in s:
        l, r = s.split("=", 1)
        return ("expr", parse_expr(clean(l), local_dict=LOCAL, transformations=T) - parse_expr(clean(r), local_dict=LOCAL, transformations=T), True)
    return ("expr", parse_expr(s, local_dict=LOCAL, transformations=T), False)

def split_top(s):
    out, depth, cur = [], 0, ""
    for ch in s:
        if ch in "([{": depth += 1
        if ch in ")]}": depth -= 1
        if ch == "," and depth == 0: out.append(cur); cur = ""
        else: cur += ch
    out.append(cur); return [x for x in (y.strip() for y in out) if x]

def eq_expr(a, b, is_eq=False):
    try:
        d = sp.simplify(a - b)
        if d == 0: return True
        if is_eq and d != 0:
            r = sp.simplify(a / b) if b != 0 else None
            if r is not None and r.free_symbols == set() and r != 0: return True   # same equation scaled
    except Exception:
        pass
    syms = sorted((a - b).free_symbols, key=str)
    ok = 0
    for _ in range(30):
        sub = {s: sp.Rational(random.randint(-900, 900), random.randint(1, 97)) for s in syms}
        try:
            va, vb = complex(sp.N(a.subs(sub), 30)), complex(sp.N(b.subs(sub), 30))
        except Exception:
            continue
        if abs(va - vb) > tol * max(1.0, abs(vb)): return False
        ok += 1
    return True if ok >= 10 else None

def equal(x, y):
    if x[0] != y[0] and not (x[0] in ("set", "list") and y[0] in ("set", "list")): return False
    if x[0] == "expr": return eq_expr(x[1], y[1], x[2] or y[2])
    if len(x[1]) != len(y[1]) and x[0] == "list": return False
    if x[0] == "list" and y[0] == "list":
        return all(equal(a, b) for a, b in zip(x[1], y[1]))
    used = set()
    for a in x[1]:
        hit = next((j for j, b in enumerate(y[1]) if j not in used and equal(a, b)), None)
        if hit is None: return False
        used.add(hit)
    return len(used) == len(y[1])

def compare(a, b):
    """True / False / None (undecided) for two answer strings; raises on parse errors."""
    return equal(parse(a), parse(b))

if __name__ == "__main__":
    args = sys.argv[1:]
    if "--tol" in args:
        i = args.index("--tol"); tol = float(args[i + 1]); del args[i:i + 2]
    if len(args) != 2:
        print("usage: mcheck 'ANSWER' 'EXPECTED' [--tol 1e-9]"); sys.exit(2)
    try:
        A, B = parse(args[0]), parse(args[1])
    except Exception as e:
        print(f"UNSURE: could not parse ({e.__class__.__name__}: {e})"); sys.exit(3)
    r = equal(A, B)
    print({True: "EQUAL", False: "NOT EQUAL", None: "UNSURE: could not decide numerically"}[r])
    sys.exit({True: 0, False: 1, None: 3}[r])
