"""Nomination: many cheap lists from many channels, merged into one candidate pool. Nothing here decides relevance."""
import base64, math, struct, time

from . import conf, net

RRF = 60.0


def embed(texts):
    """Query vectors as the hex strings lookupd expects."""
    d = net.post(conf.EMBED, "/v1/embeddings", {"input": [t[:900] or " " for t in texts], "encoding_format": "base64"})["data"]
    out = []
    for x in sorted(d, key=lambda x: x["index"]):
        e = x["embedding"]
        out.append((base64.b64decode(e) if isinstance(e, str) else struct.pack(f"<{len(e)}f", *e)).hex())
    return out


class Pool:
    """Candidates keyed by (source, path) with the channels that found them."""

    def __init__(self):
        self.c = {}

    def add(self, src, hits, channel, weight=1.0):
        for rank, h in enumerate(hits):
            k = (src, h["p"])
            c = self.c.get(k)
            if c is None:
                c = self.c[k] = {"src": src, "p": h["p"], "t": h.get("t", ""), "s": h.get("s"), "l": h.get("l"), "g": h.get("g", ""), "y": h.get("y"),
                                 "ta": h.get("ta"), "ac": h.get("ac"), "ch": {}, "rrf": 0.0, "x": h.get("x")}
            if channel not in c["ch"] or rank < c["ch"][channel]:
                c["rrf"] += weight / (RRF + rank) - (weight / (RRF + c["ch"][channel]) if channel in c["ch"] else 0)
                c["ch"][channel] = rank

    def of(self, *src):
        return [c for c in self.c.values() if c["src"] in src]


def votes(c):
    return math.log10(1 + max(0, c.get("s") or 0))


def links(c):
    return math.log10(1 + max(0, c.get("l") or 0))


def nominated(hits, n_rel=30, n_lo=18, n_hi=12):
    """Three short lists from one scored list: by relevance, and by relevance plus a little or more popularity."""
    if not hits: return []
    top = max(h["w"] for h in hits) or 1.0
    key = lambda lam: (lambda h: -(h["w"] / top + lam * votes(h)))
    return [("", hits[:n_rel]), ("+v", sorted(hits, key=key(0.1))[:n_lo]), ("+V", sorted(hits, key=key(0.3))[:n_hi])]


def nominate(q, plan, sources=None, dense=True):
    """Runs all channels in parallel; returns (Pool, timing)."""
    t0 = time.time()
    sources = sources or plan["sources"]
    en = plan.get("english") or q
    P, jobs = Pool(), []
    call = net.d.call
    go = lambda src, ch, w, *a: jobs.append((src, ch, w, net.pool.submit(call, *a)))
    tag = f" ({', '.join(plan['tags'])})" if plan["tags"] else ""
    for s in sources:
        kind = conf.SOURCES.get(s, {}).get("kind")
        if kind == "wp":
            go(s, "ft", 1.0, "search", s, "ft", 60, 0.4, 0.3, "OR", 0, en)
            go(s, "alias", 1.2, "alias", s, 2, en)
            if plan["passage"]: go(s, "hyde", 1.0, "search", s, "ft", 50, 0.4, 0.3, "OR", 40, f"{en} {en} {plan['passage']}")
            for i, t in enumerate(plan["titles"]):
                go(s, f"title{i}", 1.5, "alias", s, 2, t)
                go(s, f"tft{i}", 0.7, "search", s, "ft", 20, 0.4, 0.3, "OR", 0, t)
                go(s, f"ttl{i}", 0.7, "search", s, "title", 8, 0.4, 0.3, "OR", 0, t)
        elif kind == "se":
            sq = en if conf.SOURCES[s]["lang"] == "en" else q
            go(s, "ft", 1.0, "search", s, "ft", 300, 0.8, 0.3, "OR", 14, sq)
            if plan["passage"]: go(s, "hyde", 0.8, "search", s, "ft", 200, 0.8, 0.3, "OR", 20, f"{sq} {sq} {plan['passage']}")
            for i, t in enumerate(plan["questions"]): go(s, f"q{i}", 0.9, "search", s, "ft", 200, 0.8, 0.3, "OR", 14, t)
        elif kind == "bk":
            for lang, text in ([("en", en)] + ([(plan["lang"], q)] if plan["lang"] != "en" else [])):
                go(s, f"ft-{lang}", 1.0, "search", s, lang, 80, 0.9, 0.4, "OR", 0, text)
            if plan["passage"]: go(s, "hyde", 0.8, "search", s, "en", 50, 0.9, 0.4, "OR", 40, f"{en} {en} {plan['passage']}")
    if dense:
        texts = [q + tag] + ([plan["passage"]] if plan["passage"] else [])
        nq = len(texts)
        texts += [t + tag for t in plan["questions"]]
        nt = len(texts)
        try:
            vec = embed(texts)
        except Exception:
            vec = []                                           # keyword channels still work without the embedder
        for s in sources if vec else ():
            kind = conf.SOURCES.get(s, {}).get("kind")
            use = range(0, nt if kind == "se" else nq)
            for i in use:
                go(s, f"vec{i}", 1.0, "dense", s, 80 if kind != "se" else 60, 0, vec[i])
                if kind == "se": go(s, f"vecv{i}", 0.8, "dense", s, 50, 0.08, vec[i])
    for src, ch, w, fut in jobs:
        try:
            hits = fut.result(timeout=30)["hits"]
        except Exception:
            continue                                           # one failed channel must not sink the lookup
        if conf.SOURCES[src]["kind"] == "se" and not ch.startswith("vec"):
            for suffix, part in nominated(hits): P.add(src, part, ch + suffix, w)
        else:
            P.add(src, hits, ch, w)
    return P, time.time() - t0
