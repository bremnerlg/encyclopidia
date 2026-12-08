# Portability notes

| Area | Status | Notes |
|---|---|---|
| Distros | Debian/Ubuntu tested; Fedora/RHEL, Arch, openSUSE, Alpine have package lists | `os_family` reads `/etc/os-release` ID and ID_LIKE. Unknown distros skip the package step with a message. A container matrix is not run yet (no Docker access when this was built) |
| Shell | bash ≥ 4.2; `install.sh` re-executes itself under bash | Uses no jq or Python. Needs only awk, sed, grep, tar, df, and curl or wget |
| GPU | NVIDIA: CUDA from source if nvcc exists, else Vulkan prebuilt. AMD/Intel: Vulkan. None: CPU | Prebuilt llama.cpp assets are x86_64 Ubuntu builds; other arches build from source |
| Arch | x86_64 and aarch64 for Node; llama.cpp from source elsewhere | lookup's Makefile uses `-march=native`, so it is built on the target |
| Sandbox | bubblewrap (Linux only) | Without bwrap, the Pi tools that run code fail closed |
| Models | 4B tier is pinned by sha256 | 9B/27B/35B-A3B and the ZuzeTt uabl alternative are not pinned yet (`-`); pin them after the first verified download. The original uabl model was converted locally and needs `--seed` |
| Kiwix | Newest dump picked from download.kiwix.org listings | Old dumps disappear, so installs are "same sources", not byte-identical |
| Personal data | Never in the repo | auth.json, sessions, casebooks, eval runs, books and books-text are git-ignored |

## Known gaps / next steps
- Run `tests/run.sh` and `install.sh --yes --dry-run` in containers: debian, ubuntu, fedora, rocky, arch,
  opensuse and alpine.
- A real end-to-end install into a scratch user (`--seed ~/.local/share/llm-models`, `KIWIX=` empty for speed).
- ESP-IDF/QEMU toolchains (EIM) and ngspice are not installed by the wizard yet, so the embedded-C tools need
  them installed separately.
- Verify the 9B/27B/35B Hugging Face filenames and pin their hashes.
