"""Query planning: what to search for, where, and which property is being asked for."""
import re

from . import llm

KINDS = ["fact", "howto", "explain", "compare", "list"]
SYS = """You plan lookups in an offline library: English Wikipedia (wp), Stack Overflow (so: programming), Electronics Stack Exchange (ee: circuits, components), German language Stack Exchange (de), Spanish language Stack Exchange (es), and a book library (bk: textbooks and manuals on C, embedded systems, ESP32, assembly, electronics, mathematics, engineering, nuclear engineering, languages, religion).
Reply with JSON:
kind: fact (one short answer), howto (procedure or code), explain, compare, list.
answer_type: what the answer itself is: name (of a thing, effect, condition, term), person, place, number (a value, with unit), date, definition, explanation, procedure, list, yes/no.
sources: the 1-3 most useful, best first.
titles: 2-4 exact Wikipedia article titles most likely to contain the answer: the specific article about the answer itself first, then the general topic article.
questions: 2-4 differently worded Stack Exchange question titles under which this is most likely filed, including the well-known canonical wording and the exact technology name. Empty if this is not a programming, electronics or language-usage question.
tags: 0-2 lower-case tags naming the technology (python, c, esp32, op-amp).
passage: two or three sentences as they would appear in the source that answers this, using precise names and technical terms.
attribute: the exact property asked for (for example: maximum depth, date of birth, doctoral advisor). Empty if none.
unit: the unit asked for or implied, else empty.
english: the question in English if it is in another language, else empty."""

_s = lambda n: {"type": "string", "maxLength": n}
SCHEMA = llm.obj({
    "kind": {"enum": KINDS},
    "answer_type": {"enum": ["name", "person", "place", "number", "date", "definition", "explanation", "procedure", "list", "yes/no"]},
    "sources": {"type": "array", "items": {"enum": ["wp", "so", "ee", "de", "es", "bk"]}, "minItems": 1, "maxItems": 3},
    "titles": {"type": "array", "items": _s(90), "maxItems": 4},
    "questions": {"type": "array", "items": _s(110), "maxItems": 4},
    "tags": {"type": "array", "items": _s(24), "maxItems": 2},
    "passage": _s(440), "attribute": _s(60), "unit": _s(24), "english": _s(240)})

CODE = re.compile(r"\b(c\+\+|c#|c99|python|java(script)?|rust|golang|php|sql|bash|shell|linux|git|gcc|clang|makefile|cmake|regex|html|css|json|api|compile[rd]?|linker|"
                  r"segfault|pointer|malloc|printf|struct|array|function|loop|thread|mutex|exception|stack trace|numpy|pandas|django|react|node(\.js)?|docker|kernel|"
                  r"variable|string|integer|float|class|method|library|framework|script|code|program(ming)?|esp-?idf|freertos|arduino)\b", re.I)
ELEC = re.compile(r"\b(resistors?|capacitors?|inductors?|transistors?|mosfets?|bjt|diodes?|op-?amps?|voltage|current|ohms?|amps?|watts?|circuit|pcb|solder|oscilloscope|"
                  r"gpio|i2c|spi|uart|adc|dac|pwm|relay|transformer|regulator|ldo|buck|boost|esp32\w*|microcontroller|led|datasheet|schematic|impedance|decoupling|pull-?up)\b", re.I)
LATEST = re.compile(r"\b(current(ly)?|latest|newest|today|right now|as of now|this (year|month|week)|still|price of|stock|weather|news)\b", re.I)


def language(q):
    """Very small language guess for routing and reranker choice."""
    w = re.findall(r"\w+", q.lower())
    n = lambda words: sum(1 for x in w if x in words)
    score = {"es": n({"el", "la", "los", "las", "de", "que", "qué", "cuál", "cómo", "cuándo", "dónde", "quién", "por", "una", "un", "es", "está", "en", "del", "para", "con", "son", "se"}) + 2 * ("¿" in q),
             "de": n({"der", "die", "das", "und", "ist", "nicht", "ein", "eine", "wie", "was", "warum", "wann", "wer", "wo", "den", "dem", "für", "mit", "von", "zu", "auf", "sind", "welche", "welcher"}),
             "fr": n({"le", "la", "les", "des", "est", "une", "un", "que", "qui", "où", "comment", "pourquoi", "quel", "quelle", "dans", "pour", "avec", "du"}),
             "pt": n({"o", "os", "as", "uma", "um", "é", "não", "como", "onde", "quando", "qual", "porque", "para", "com", "do", "da"}),
             "en": n({"the", "is", "are", "of", "what", "how", "why", "when", "who", "which", "where", "in", "to", "does", "do", "a", "an", "and", "for", "did", "was", "can", "with", "it"})}
    best = max(score, key=lambda k: score[k])
    return best if score[best] >= 2 and score[best] > score["en"] else "en"


def routed(q):
    """Sources suggested by the wording alone (used with the planner's choice, never instead of it)."""
    s = []
    if ELEC.search(q): s += ["ee", "bk"]
    if CODE.search(q): s += ["so", "bk"]
    lang = language(q)
    if lang == "de" or re.search(r"\bgerman\b", q, re.I): s.append("de")
    if lang == "es" or re.search(r"\bspanish\b", q, re.I): s.append("es")
    return list(dict.fromkeys(s))


def make(q, scope=None):
    p = llm.ask(SYS, q, SCHEMA, 520) or {}
    out = {k: p.get(k) or ([] if k in ("sources", "titles", "questions", "tags") else "") for k in SCHEMA["properties"]}
    out["kind"] = out["kind"] or "fact"
    out["answer_type"] = out.get("answer_type") or ""
    src = list(dict.fromkeys(list(out["sources"]) + routed(q)))
    if not set(src) & {"wp"}: src.append("wp")                  # Wikipedia is always consulted
    out["sources"] = [s for s in src if not scope or s in scope] or list(scope or ["wp"])
    out["lang"] = language(q)
    out["latest"] = bool(LATEST.search(q))
    for k in ("titles", "questions", "tags"): out[k] = [" ".join(str(x).split()) for x in out[k] if str(x).strip()]
    return out


def fallback(q, scope=None):
    """Plan without the model (used by /find)."""
    src = list(dict.fromkeys(["wp"] + (routed(q) or ["so", "ee"]) + ["bk"]))
    return {"kind": "fact", "answer_type": "", "sources": [s for s in src if not scope or s in scope] or list(scope or ["wp"]), "titles": [], "questions": [], "tags": [], "passage": "",
            "attribute": "", "unit": "", "english": "", "lang": language(q), "latest": bool(LATEST.search(q))}
