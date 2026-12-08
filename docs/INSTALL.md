# Installing EncycloPIdia

```bash
git clone <this repo> encyclopidia && cd encyclopidia
./install.sh check          # hardware report only
./install.sh                # wizard (whiptail if present, plain prompts otherwise)
./install.sh --yes          # take every default, no questions
./install.sh --dry-run      # print every command instead of running it
./install.sh --config ~/.config/encyclopidia/answers.env   # replay saved answers (unattended)
./install.sh --seed /path/to/models   # copy GGUF/ZIM files from a folder instead of downloading
```

## What the wizard asks
1. **Data folder** for ZIMs and books (can be on another disk).
2. **llama.cpp backend:** CUDA (built from source, needs nvcc), Vulkan (prebuilt, any modern GPU) or CPU.
3. **A model for each `/model` picker entry** (`core`, `fast`, `abl`, `uabl`) from `manifests/models.tsv`. Each
   entry is marked "fits GPU", "partial offload" or "CPU only" for this machine's VRAM and RAM, and models that
   can't run are hidden.
4. **Kiwix content:** Wikipedia maxi, nopic or mini; Stack Overflow; Electronics, German and Spanish Stack
   Exchange. The newest dump is found automatically.
5. **System packages:** installed with sudo, only if you say yes. The package list for each distro family is in
   `manifests/packages.tsv`.
6. **Index build:** now, or later with `lookup-build`. Wikipedia takes hours.

## Steps (resumable)
The steps run in this order: `packages files llama models node_pi python kiwix lookup verify`.
- Finished steps are recorded in `~/.local/state/encyclopidia/state`, so re-running `install.sh` resumes after a
  failure.
- To redo a step, delete its line from that file.
- The log is `~/.local/state/encyclopidia/install.log`.

Everything installs to the same places as on the original machine, so all the scripts work unchanged:
- `~/.local/share/cartridges`
- `~/.pi/agent`
- `~/.local/bin`
- `~/.local/share/llm-models`
- `~/.local/opt/llama.cpp-<tag>`

Machine-specific paths are in `~/.config/encyclopidia/env`, which `qwen-server` and `pi-local` read.

Start it with `pi-local`.

## Profiles
- On a 4 GB GPU, the four original models get the original hand-tuned profiles (`templates/profiles/`).
- Every other model, or any other amount of VRAM, gets a generated profile (`templates/generic.conf.in`):
  - full offload at 24K context when the model fits;
  - otherwise partial `n-gpu-layers` at 8K context.
- Tune the result in `~/.local/share/llm-models/profiles/<slot>.conf`.

## Tests
`tests/run.sh` runs the whole suite. It needs only bash and coreutils, with no bats. External tools are faked
with PATH stubs. It also runs the coverage gate: every function in `lib/` and `install.sh` must be named in a test.
