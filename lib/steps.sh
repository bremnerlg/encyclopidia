# shellcheck shell=bash
# steps: each step_X is idempotent; install_all runs them in order and records progress in $ENCY_STATE.
# Layout matches the original machine, so every script works unchanged:
#   ~/.local/share/cartridges  ~/.pi/agent  ~/.local/bin  ~/.local/share/llm-models  ~/.local/opt/llama.cpp-TAG
ENCY_HOME=${ENCY_HOME:-$HOME}
ENCY_STATE=${ENCY_STATE:-$ENCY_HOME/.local/state/encyclopidia/state}
ENCY_ENV=${ENCY_ENV:-$ENCY_HOME/.config/encyclopidia/env}
STEPS="packages files llama models node_pi python kiwix lookup verify"

models_dir() { echo "$ENCY_HOME/.local/share/llm-models"; }
llama_dir()  { echo "$ENCY_HOME/.local/opt/llama.cpp-$LLAMA_TAG/$1/llama-$LLAMA_TAG"; }
cfg()        { kv_get "$ENCY_CONFIG" "$1"; }

step_done()  { [ "$(kv_get "$ENCY_STATE" "step_$1")" = done ]; }
mark_done()  { [ "$ENCY_DRY_RUN" = 1 ] || kv_set "$ENCY_STATE" "step_$1" done; }

step_packages() {
  [ "$(cfg PACKAGES)" = yes ] || { log "skipping system packages (PACKAGES != yes)"; return 0; }
  local fam cmd; fam=$(os_family); cmd=$(pkg_cmd "$fam") || die "unknown distro: install the packages in manifests/packages.tsv by hand"
  [ "$fam" = debian ] && run sudo apt-get update
  # shellcheck disable=SC2086
  run sudo $cmd $(pkg_list "$fam")
}

# copy_tree SRC DEST: copy a repo folder into place without touching runtime data already there
copy_tree() {
  run mkdir -p "$2"
  run cp -a "$1/." "$2/"
}

step_files() {
  copy_tree "$ENCY_REPO/cartridges" "$ENCY_HOME/.local/share/cartridges"
  copy_tree "$ENCY_REPO/pi-agent" "$ENCY_HOME/.pi/agent"          # auth.json and sessions/ are never in the repo
  copy_tree "$ENCY_REPO/bin" "$ENCY_HOME/.local/bin"
  write_env
}

write_env() {
  [ "$ENCY_DRY_RUN" = 1 ] && { log "[dry-run] write $ENCY_ENV"; return 0; }
  mkdir -p "$(dirname "$ENCY_ENV")"
  cat >"$ENCY_ENV" <<ENV
# written by EncycloPIdia install.sh
LLAMA_DIR="$(llama_dir "$(cfg BACKEND)")"
LOOKUP_BOOKS="$(cfg DATA_DIR)"
export LLAMA_DIR LOOKUP_BOOKS
ENV
}

# llama_asset_url TAG BACKEND: prebuilt Linux x64 asset from the GitHub release (cpu | vulkan), empty if none
llama_asset_url() {
  local pat; [ "$2" = vulkan ] && pat='ubuntu-vulkan-x64' || pat='ubuntu-x64'
  curl -fsL --max-time 60 "https://api.github.com/repos/ggml-org/llama.cpp/releases/tags/$1" 2>/dev/null \
    | grep -oE '"browser_download_url": *"[^"]+"' | cut -d'"' -f4 | grep -E "bin-$pat\.(zip|tar\.gz)$" | head -n1
}

step_llama() {
  local be dir url tmp src; be=$(cfg BACKEND); dir=$(llama_dir "$be")
  [ -x "$dir/llama-server" ] && { log "ok: llama.cpp $LLAMA_TAG ($be)"; return 0; }
  tmp="$ENCY_HOME/.cache/encyclopidia"; run mkdir -p "$tmp" "$dir"
  url=""; [ "$be" = cuda ] || [ "$(arch)" != x86_64 ] || url=$(llama_asset_url "$LLAMA_TAG" "$be")
  if [ -n "$url" ]; then
    fetch "$url" "$tmp/$(basename "$url")"
    run rm -rf "$tmp/llama-x"; run mkdir -p "$tmp/llama-x"
    case "$url" in *.zip) run unzip -qo "$tmp/$(basename "$url")" -d "$tmp/llama-x" ;; *) run tar -xzf "$tmp/$(basename "$url")" -C "$tmp/llama-x" ;; esac
    [ "$ENCY_DRY_RUN" = 1 ] && return 0
    src=$(dirname "$(find "$tmp/llama-x" -name llama-server -type f | head -n1)")
    cp -a "$src/." "$dir/"
  else
    local flag=""; [ "$be" = cuda ] && flag="-DGGML_CUDA=ON"; [ "$be" = vulkan ] && flag="-DGGML_VULKAN=ON"
    [ -d "$tmp/llama.cpp" ] || run git clone --depth 1 --branch "$LLAMA_TAG" https://github.com/ggml-org/llama.cpp "$tmp/llama.cpp"
    run cmake -S "$tmp/llama.cpp" -B "$tmp/llama.cpp/build" -DCMAKE_BUILD_TYPE=Release $flag
    run cmake --build "$tmp/llama.cpp/build" -j "$(nproc 2>/dev/null || echo 2)" --target llama-server llama-cli
    run cp -a "$tmp/llama.cpp/build/bin/." "$dir/"
  fi
}

# slot_model SLOT: model id chosen for a picker slot ("" when skipped)
slot_model() { local m; m=$(cfg "SLOT_$1"); [ "$m" = skip ] && m=""; echo "$m"; }

step_models() {
  local md slot id vram; md=$(models_dir); vram=$(cfg VRAM_MIB); vram=${vram:-0}
  run mkdir -p "$md/profiles" "$md/lookup"
  while IFS=$'\t' read -r f u s; do fetch "$u" "$md/lookup/$f" "$s"; done < <(grep -v '^#' "$ENCY_REPO/manifests/lookup-models.tsv")
  for slot in core fast abl uabl; do
    id=$(slot_model "$slot"); [ -n "$id" ] || { run rm -f "$md/profiles/$slot.conf"; continue; }
    fetch "$(cat_field "$id" 8)" "$md/$(cat_field "$id" 7)" "$(cat_field "$id" 9)"
    if [ "$ENCY_DRY_RUN" = 1 ]; then log "[dry-run] render profile $slot from $id"
    else render_profile "$id" "$slot" "$vram" "$md" >"$md/profiles/$slot.conf"; fi
  done
}

step_node_pi() {
  local nd="$ENCY_HOME/.local/opt/node-v$NODE_VERSION-linux-x64" a
  case "$(arch)" in x86_64) a=x64 ;; aarch64) a=arm64 ;; *) die "no Node build for $(arch)" ;; esac
  nd="${nd%-x64}-$a"
  if [ ! -x "$nd/bin/node" ]; then
    fetch "https://nodejs.org/dist/v$NODE_VERSION/node-v$NODE_VERSION-linux-$a.tar.xz" "$ENCY_HOME/.cache/encyclopidia/node.tar.xz"
    run mkdir -p "$ENCY_HOME/.local/opt"; run tar -xJf "$ENCY_HOME/.cache/encyclopidia/node.tar.xz" -C "$ENCY_HOME/.local/opt"
  fi
  run mkdir -p "$ENCY_HOME/.local/bin"; run ln -sf "$nd/bin/node" "$ENCY_HOME/.local/bin/node"
  run env PATH="$nd/bin:$PATH" npm install -g --prefix "$ENCY_HOME/.local/npm-global" "$PI_PACKAGE@$PI_VERSION"
}

step_python() {
  local v="$ENCY_HOME/.local/share/cartridges/venv"
  [ -x "$v/bin/python" ] || run python3 -m venv "$v"
  run "$v/bin/pip" install -q -r "$ENCY_REPO/manifests/requirements.txt"
}

step_kiwix() {
  local key dir prefix f
  for key in $(cfg KIWIX); do
    dir=$(awk -F'\t' -v k="$key" '$1 == k { print $2 }' "$ENCY_REPO/manifests/kiwix.tsv")
    prefix=$(awk -F'\t' -v k="$key" '$1 == k { print $3 }' "$ENCY_REPO/manifests/kiwix.tsv")
    [ -n "$dir" ] || { warn "unknown Kiwix key $key"; continue; }
    f=$(kiwix_latest "$dir" "$prefix"); [ -n "$f" ] || die "no $prefix dump found at $dir"
    fetch "$dir$f" "$(cfg DATA_DIR)/kiwix/$f"
  done
}

step_lookup() {
  local c="$ENCY_HOME/.local/share/cartridges/lookup"
  run make -C "$c/src"
  [ "$(cfg LOOKUP_BUILD)" = yes ] || { log "index build deferred: run 'LOOKUP_BOOKS=$(cfg DATA_DIR) $c/bin/lookup-build' later"; return 0; }
  run env LOOKUP_BOOKS="$(cfg DATA_DIR)" "$c/bin/lookup-build"
}

step_verify() {
  run env HOME="$ENCY_HOME" "$ENCY_HOME/.local/bin/qwen-server" start
  run curl -fsS "http://127.0.0.1:${QWEN_PORT:-9931}/health"
}

install_all() {
  local s
  for s in $STEPS; do
    if step_done "$s"; then log "== $s: already done"; continue; fi
    log "== $s"; "step_$s" || die "step $s failed (re-run install.sh to resume)"; mark_done "$s"
  done
  log "EncycloPIdia is installed. Start it with: pi-local"
}
