"""Paths, ports and tunable numbers. Everything mutable is local; indexes and archives are read-only."""
import json, os

HOME = os.path.expanduser("~")
ROOT = os.path.dirname(os.path.dirname(os.path.realpath(__file__)))
BOOKS = os.environ.get("LOOKUP_BOOKS", f"{HOME}/Documents/shared/Notes/Books")
ZIMS, INDEX = f"{BOOKS}/kiwix", f"{BOOKS}/index"
MODELS = os.environ.get("LOOKUP_MODELS", f"{HOME}/.local/share/llm-models/lookup")
STATE = f"{HOME}/.local/state/lookup"
RUN = os.environ.get("XDG_RUNTIME_DIR", "/tmp")
SOCK = f"{RUN}/lookupd.sock"
LLAMA = f"{HOME}/.local/opt/llama.cpp-b12580/cuda/llama-b12580"
LLM, RERANK, EMBED = 9931, 9932, 9933            # model server (existing), reranker, query embedder
RERANK_EN, RERANK_ML = "gte-reranker-modernbert-base-Q8_0.gguf", "multilingual-reranker-small-v1.2-Q8_0.gguf"
EMBED_MODEL = "bekko-embedding-v1-a25m-Q8_0.gguf"

# Tuned values; an optional thresholds.json next to lk/ overrides them
T = {
    "suff": 0.50, "supp": 0.50,                  # gate thresholds (probability of Yes)
    "pool_se": 90, "pool_wp": 80, "pool_bk": 60, # candidates per source family sent to the snippet reranker
    "pages": 8, "passages": 8,
    "vote_w": 0.35, "link_w": 0.25,              # popularity added to the reranker logit (per decade)
    "agree_w": 0.8,                              # bonus for candidates found by many channels (RRF)
    "min_logit": -4.0,
}
try:
    T.update(json.load(open(f"{ROOT}/thresholds.json")))
except (OSError, ValueError):
    pass

SOURCES = {}
with open(f"{ROOT}/sources.tsv") as _f:
    for _l in _f:
        if not _l.startswith("#") and _l.strip():
            _k, _kind, _pre, _lang, _label = _l.rstrip("\n").split("\t")
            SOURCES[_k] = {"kind": _kind, "lang": _lang, "label": _label}
