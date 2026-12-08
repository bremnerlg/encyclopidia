# EncycloPIdia

A local AI research and coding assistant: the Pi coding agent on a llama.cpp model server, with offline knowledge
(Kiwix ZIMs, books, ESP-IDF docs) and checked tools for C99/embedded, assembly, electronics and maths. The pure-bash
setup wizard (`install.sh`, still to be written) reproduces the setup on any Linux machine.

| Folder | Contents |
|---|---|
| `cartridges/` | Domain modules, tools, the lookup engine (C++/Python), evals, harness |
| `pi-agent/` | Pi config: AGENTS.md, extensions, models.json, settings |
| `profiles/` | llama-server profiles (these become templates) |
| `bin/` | `qwen-server`, `pi-local`, `book-search`, `books-index`, `ccheck` |

Large or personal data never goes in the repo: models, ZIMs, indexes, books, sessions, casebooks and eval runs.

## Install
See [docs/INSTALL.md](docs/INSTALL.md): `./install.sh` (wizard), `./install.sh --yes`, `./install.sh --dry-run`. Tests: `tests/run.sh`. Portability: [docs/PORTING.md](docs/PORTING.md).
