"""Comparing answers from different sources: quantities (with units), dates and names. Pure code, no model."""
import re
import unicodedata
from functools import lru_cache

SUP = str.maketrans("⁰¹²³⁴⁵⁶⁷⁸⁹⁻⁺", "0123456789-+")
MULT = {"thousand": 1e3, "million": 1e6, "billion": 1e9, "trillion": 1e12, "hundred": 1e2, "dozen": 12}
UNIT = {"m": "m", "km": "km", "cm": "cm", "mm": "mm", "nm": "nm", "µm": "um", "μm": "um", "ft": "ft", "mi.": "mile", "kilometres per hour": "km/hour",
        "metres per second": "m/s", "meters per second": "m/s", "metres": "m", "metre": "m", "meters": "m", "meter": "m", "kilometres": "km", "kilometre": "km", "kilometers": "km", "kilometer": "km",
        "centimetres": "cm", "centimeters": "cm", "millimetres": "mm", "millimeters": "mm", "feet": "ft", "foot": "ft", "inches": "inch", "inch": "inch", "in": "inch",
        "miles": "mile", "mi": "mile", "yards": "yard", "km²": "km**2", "km^2": "km**2", "m²": "m**2", "m^2": "m**2", "m^3": "m**3", "km^3": "km**3", "sq mi": "mile**2",
        "square kilometres": "km**2", "square kilometers": "km**2", "square miles": "mile**2", "°c": "degC", "℃": "degC", "degrees celsius": "degC", "celsius": "degC",
        "°f": "degF", "degrees fahrenheit": "degF", "fahrenheit": "degF", "k": "kelvin", "kelvins": "kelvin", "kelvin": "kelvin", "kg": "kg", "kilograms": "kg", "grams": "g", "g": "g",
        "tonnes": "tonne", "tons": "ton", "pounds": "lb", "lb": "lb", "seconds": "s", "second": "s", "s": "s", "minutes": "min", "min": "min", "hours": "hour", "h": "hour", "hour": "hour",
        "days": "day", "day": "day", "years": "year", "year": "year", "m/s": "m/s", "m·s−1": "m/s", "m⋅s−1": "m/s", "km/h": "km/hour", "mph": "mile/hour", "v": "volt", "volts": "volt",
        "mv": "mV", "kv": "kV", "a": "ampere", "amps": "ampere", "amperes": "ampere", "ma": "mA", "µa": "uA", "μa": "uA", "w": "watt", "watts": "watt", "kw": "kW", "mw": "mW",
        "ohm": "ohm", "ohms": "ohm", "ω": "ohm", "kω": "kohm", "mω": "mohm", "MΩ": "Mohm", "mΩ": "mohm", "MW": "MW", "MV": "MV", "MA": "MA", "hz": "Hz", "khz": "kHz", "mhz": "MHz", "ghz": "GHz", "f": "farad", "µf": "uF", "μf": "uF", "nf": "nF", "pf": "pF",
        "ev": "eV", "kev": "keV", "mev": "MeV", "j": "joule", "joules": "joule", "kj": "kJ", "pa": "Pa", "kpa": "kPa", "mpa": "MPa", "bar": "bar", "atm": "atm", "psi": "psi",
        "barn": "barn", "barns": "barn", "b": "barn", "%": "percent", "percent": "percent", "bytes": "byte", "byte": "byte", "kb": "kilobyte", "kib": "kibibyte", "mb": "megabyte", "mib": "mebibyte",
        "gb": "gigabyte", "gib": "gibibyte", "bits": "bit", "bit": "bit", "l": "liter", "litres": "liter", "liters": "liter", "ml": "milliliter", "mol": "mol", "u": "dalton", "da": "dalton"}
MONTHS = {m: i for i, m in enumerate("january february march april may june july august september october november december".split(), 1)}


@lru_cache(1)
def ureg():
    import pint
    return pint.UnitRegistry(autoconvert_offset_to_baseunit=True)


def clean(s):
    s = unicodedata.normalize("NFKC", s.replace("−", "-").replace("–", "-")).replace(" ", " ")
    return re.sub(r"\[\d+\]", "", s)


def quantities(s):
    """[(value, unit or None, significant digits)] in order of appearance."""
    s = clean(s.translate(SUP))
    out = []
    for m in re.finditer(r"(?<![\w.^])(-?\d{1,3}(?:[, ]\d{3})+(?:\.\d+)?|-?\d+(?:\.\d+)?)(?:\s*(?:±|\+/-)\s*[\d.,]+)?(?:\s*[×x]\s*10\^?\(?(-?\d+)\)?)?", s):
        raw = m.group(1).replace(",", "").replace(" ", "")
        try: v = float(raw)
        except ValueError: continue
        if m.group(2): v *= 10.0 ** int(m.group(2))
        rest = s[m.end():m.end() + 28].lstrip()
        w = re.match(r"(hundred|thousand|million|billion|trillion|dozen)\b", rest, re.I)
        if w: v *= MULT[w.group(1).lower()]; rest = rest[w.end():].lstrip()
        unit = None
        for n in (3, 2, 1):
            u = re.match(r"((?:[°µμΩ%A-Za-z/·⋅^²³\d−-]+)(?:\s+[A-Za-z]+){0," + str(n - 1) + "})", rest)
            tok = u.group(1).strip(".,;)") if u else ""
            if tok in UNIT or tok.lower() in UNIT:                  # exact case first: mΩ / MΩ, mW / MW differ by 1e9
                unit = UNIT[tok] if tok in UNIT else UNIT[tok.lower()]; break
        if "." in raw: digits = len(raw.replace("-", "").replace(".", "").lstrip("0"))
        else:
            d = raw.replace("-", "").lstrip("0")
            zeros = len(d) - len(d.rstrip("0"))
            digits = max(1, len(d) - zeros if zeros >= 3 else len(d))   # 2,000,000 is rounded; 400 is not
        out.append((v, unit, digits))
    return out


def date(s):
    """(year, month, day) with None for missing parts; None if there is no year."""
    t = clean(s).lower()
    mon = next((MONTHS[m] for m in MONTHS if re.search(rf"\b{m}\b|\b{m[:3]}\b", t)), None)
    y = re.search(r"\b(1\d{3}|20\d{2})\b", t)
    if not y: return None
    d = re.search(r"\b(\d{1,2})(?:st|nd|rd|th)?\b(?!\d)", re.sub(r"\b(1\d{3}|20\d{2})\b", " ", t)) if mon else None
    day = int(d.group(1)) if d and 1 <= int(d.group(1)) <= 31 else None
    iso = re.search(r"\b(1\d{3}|20\d{2})-(\d{2})-(\d{2})\b", t)
    if iso: return int(iso.group(1)), int(iso.group(2)), int(iso.group(3))
    return int(y.group(1)), mon, day


def is_date(s):
    d = date(s)
    return d if d and (d[1] or re.fullmatch(r"\D{0,12}\d{4}\D{0,4}", clean(s).strip())) else None


def same_quantity(a, b):
    """True / False / None (cannot tell) for two (value, unit, digits)."""
    (va, ua, da), (vb, ub, db) = a, b
    if ua and ub and ua != ub:
        try:
            u = ureg()
            qa, qb = u.Quantity(va, ua), u.Quantity(vb, ub)
            if qa.dimensionality != qb.dimensionality: return None
            if "deg" in ua or "deg" in ub or "kelvin" in (ua, ub):
                x, y = qa.to("kelvin").magnitude, qb.to("kelvin").magnitude
                return abs(x - y) <= max(0.6, 0.004 * abs(x))
            va, vb = qa.to_base_units().magnitude, qb.to_base_units().magnitude
        except Exception:
            return None
    elif (ua is None) != (ub is None) and not (va == vb):
        pass                                                    # compare the bare numbers
    if va == vb: return True
    if va == 0 or vb == 0: return False
    if ua in ("degC", "degF"): return abs(va - vb) <= 0.6
    tol = max(0.5 * 10.0 ** (1 - min(da, db)), 0.015)            # rounding of the less precise value, or 1.5 %
    return abs(va - vb) / max(abs(va), abs(vb)) <= min(tol, 0.05)


def values(s):
    """Distinct leading quantities, for noting small differences between agreeing sources."""
    q = quantities(s)
    return q[0] if q else None


STOP = set("the a an of and or in on at to for is was were are by with from as its it his her their about approximately around roughly nearly almost over "
           "el la los las un una de del y en es der die das ein eine und von im".split())


def tokens(s):
    s = unicodedata.normalize("NFD", clean(s).lower())
    s = "".join(c for c in s if not unicodedata.combining(c))
    return [w for w in re.findall(r"[\w+#.]+", s.replace("'s ", " ")) if w.strip(".") and w not in STOP]


def same(a, b):
    """Do two short answers state the same thing? True / False / None (undecided)."""
    if not a.strip() or not b.strip(): return False
    da, db = is_date(a), is_date(b)
    if da and db:
        return all(x is None or y is None or x == y for x, y in zip(da, db))
    qa, qb = quantities(a), quantities(b)
    ta, tb = tokens(a), tokens(b)
    wordy = lambda t: len([w for w in t if not re.match(r"^[\d.]+$", w)])
    if qa and qb and wordy(ta) <= 8 and wordy(tb) <= 8:
        hits = [same_quantity(x, y) for x in qa[:3] for y in qb[:3]]
        if any(h is True for h in hits): return True
        first = same_quantity(qa[0], qb[0])
        if first is False and all(h is not True for h in hits): return False
    sa, sb = set(ta), set(tb)
    if not sa or not sb: return None
    if sa == sb or sa <= sb or sb <= sa: return True
    j = len(sa & sb) / len(sa | sb)
    if j >= 0.6: return True
    if not (sa & sb) and len(sa) <= 4 and len(sb) <= 4 and not (qa or qb): return None   # maybe two names for one thing
    return None if j > 0.15 else (None if len(sa) > 4 or len(sb) > 4 else False)


def untraceable(answer, allowed):
    """Numbers and proper names in the answer that occur in none of the allowed texts."""
    al = clean(" ".join(allowed).translate(SUP))
    nums = {x.replace(",", "").replace(" ", "").lstrip("-") for x in re.findall(r"\d[\d, ]*(?:\.\d+)?", al)} | set(re.findall(r"\d+(?:\.\d+)?", al.replace(",", "")))
    nums = {n.strip(" ,.") for n in nums}
    bad = []
    ans = clean(answer.translate(SUP))
    for x in re.findall(r"\d[\d,]*(?:\.\d+)?", ans):
        if x.replace(",", "").strip(".") not in nums: bad.append(x)
    words = set(tokens(al))
    for w in re.findall(r"(?<![.!?]\s)(?<!^)\b[A-ZÀ-Þ][\w'-]{2,}", ans):
        t = tokens(w)
        if t and t[0] not in words and not any(t[0][:5] == x[:5] for x in words if len(x) > 4): bad.append(w)
    return bad
