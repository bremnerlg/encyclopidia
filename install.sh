#!/usr/bin/env bash
# EncycloPIdia installer: a setup wizard (or --config FILE for unattended installs) for the local Pi AI system.
#   ./install.sh                 wizard
#   ./install.sh --yes           accept every default (no questions)
#   ./install.sh --config F      install from a saved answers file (written by the wizard)
#   ./install.sh --dry-run       show what would happen
#   ./install.sh --seed DIR      copy model/ZIM files from DIR instead of downloading when names match
#   ./install.sh check           hardware report only
if [ -z "${BASH_VERSION:-}" ]; then exec bash "$0" "$@" 2>/dev/null || { echo "EncycloPIdia needs bash (e.g. apk add bash)"; exit 1; }; fi
set -Eeuo pipefail
ENCY_REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
for _ency_lib in core sys ui fetch catalog steps; do . "$ENCY_REPO/lib/$_ency_lib.sh"; done
. "$ENCY_REPO/manifests/versions.env"
trap 'log "failed at line $LINENO: $BASH_COMMAND"' ERR

hw_report() {
  local v; v=$(gpu_vendor)
  printf 'OS family: %s (%s)\nCPU: %s, AVX2: %s\nRAM: %s\nGPU: %s, VRAM %s\nBackend: %s\nFree disk in %s: %s\n' \
    "$(os_family)" "$(os_id)" "$(arch)" "$(cpu_flag avx2 && echo yes || echo no)" "$(human "$(ram_mib)")" \
    "$v" "$(human "$(vram_mib)")" "$(backend "$v")" "$HOME" "$(human "$(disk_free_mib "$HOME")")"
}

# wizard: ask everything, write the answers file
wizard() {
  local vram ram v slot args id fit_m data kiwix_args
  v=$(gpu_vendor); vram=$(vram_mib); ram=$(ram_mib)
  ui_msg "Welcome to EncycloPIdia: a local AI assistant with offline Wikipedia, Stack Exchange and checked tools.

$(hw_report)"
  data=$(ui_input "Folder for ZIM files and books (needs lots of space)" "${ENCY_DATA_DEFAULT:-$HOME/encyclopidia-data}")
  : >"$ENCY_CONFIG"
  kv_set "$ENCY_CONFIG" DATA_DIR "$data"; kv_set "$ENCY_CONFIG" VRAM_MIB "$vram"
  kv_set "$ENCY_CONFIG" BACKEND "$(ui_menu "llama.cpp backend" "$(backend "$v")" cuda "NVIDIA, built from source (needs CUDA toolkit)" vulkan "any modern GPU, prebuilt" cpu "no GPU")"
  for slot in core fast abl uabl; do
    args=()
    while IFS=$'\t' read -r id s label size need _; do
      fit_m=$(fit "$size" "$need" "$vram" "$ram"); [ "$fit_m" = no ] && continue
      args+=("$id" "$label [$(human "$size"), $(fit_label "$fit_m")]")
    done < <(cat_rows)
    args+=(skip "leave this picker entry empty")
    kv_set "$ENCY_CONFIG" "SLOT_$slot" "$(ui_menu "Model for picker entry '$slot' (Normal / Normal fast / Abliterated / Ultra-abliterated)" "$(default_for "$slot" "$vram" "$ram")" "${args[@]}")"
  done
  kiwix_args=()
  while IFS=$'\t' read -r k _ _ label def; do kiwix_args+=("$k" "$label" "$def"); done < <(grep -v '^#' "$ENCY_REPO/manifests/kiwix.tsv")
  kv_set "$ENCY_CONFIG" KIWIX "$(ui_checklist "Offline knowledge to download (Kiwix)" "${kiwix_args[@]}")"
  kv_set "$ENCY_CONFIG" PACKAGES "$(ui_yesno "Install system packages with sudo ($(os_family)): $(pkg_list "$(os_family)" | head -c 200)…?" y && echo yes || echo no)"
  kv_set "$ENCY_CONFIG" LOOKUP_BUILD "$(ui_yesno "Build the search indexes now? (Wikipedia can take hours; you can run it later)" n && echo yes || echo no)"
  ui_yesno "Answers saved to $ENCY_CONFIG. Install now?" y || { log "not installing; re-run with --config $ENCY_CONFIG"; exit 0; }
}

# default_for SLOT VRAM RAM: catalogue entry for that slot that fits best (largest that fits the GPU, else the first)
default_for() {
  local best="" bsize=0 id s size need file url
  while IFS=$'\t' read -r id s _ size need _ file url _; do
    [ "$s" = "$1" ] || continue
    [ "$url" != - ] || [ -f "${ENCY_SEED_DIR:-/nonexistent}/$file" ] || continue   # seed-only models need --seed
    [ -z "$best" ] && best=$id
    if [ "$(fit "$size" "$need" "$2" "$3")" = gpu ] && [ "$size" -gt "$bsize" ]; then best=$id; bsize=$size; fi
  done < <(cat_rows)
  echo "${best:-skip}"
}

main() {
  ENCY_CONFIG=${ENCY_CONFIG:-$HOME/.config/encyclopidia/answers.env}; local cmd=wizard given=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --yes|-y) ENCY_YES=1 ;; --dry-run|-n) ENCY_DRY_RUN=1 ;; --plain) ENCY_PLAIN=1 ;;
      --config) ENCY_CONFIG=$2; given=1; shift ;; --seed) ENCY_SEED_DIR=$2; shift ;;
      check|wizard|install) cmd=$1 ;; -h|--help) sed -n 2,9p "$ENCY_REPO/install.sh"; exit 0 ;;
      *) die "unknown option: $1 (see --help)" ;;
    esac; shift
  done
  export ENCY_YES ENCY_DRY_RUN ENCY_PLAIN ENCY_SEED_DIR
  ENCY_LOG=$HOME/.local/state/encyclopidia/install.log; mkdir -p "$(dirname "$ENCY_LOG")" "$(dirname "$ENCY_CONFIG")"
  need awk sed grep tar uname df
  have curl || have wget || die "need curl or wget"
  case "$cmd" in
    check) hw_report ;;
    *) if [ -z "$given" ]; then wizard; else [ -f "$ENCY_CONFIG" ] || die "no config $ENCY_CONFIG"; fi
       install_all ;;
  esac
}
[ "${ENCY_TESTING:-0}" = 1 ] || main "$@"
