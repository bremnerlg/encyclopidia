t_hw_report() { stub nvidia-smi 'case "$1" in -L) echo GPU;; *) echo 4096;; esac'; out=$(hw_report); has "$out" "GPU: nvidia, VRAM 4.0 GB"; has "$out" "OS family:"; }
t_default_for_picks_largest_fitting() { eq "$(default_for core 4096 16000)" qwen35-4b; eq "$(default_for core 8192 32000)" qwen35-9b
  eq "$(default_for core 24576 64000)" qwen35-35b-a3b; eq "$(default_for abl 4096 16000)" qwen35-4b-heretic; eq "$(default_for uabl 4096 16000)" qwen35-4b-heretic-zuzett; mkdir -p "$TMP/s"; : >"$TMP/s/Qwen3.5-4B-heretic-coder3101-Q4_K_M.gguf"; eq "$(ENCY_SEED_DIR=$TMP/s default_for uabl 4096 16000)" qwen35-4b-heretic-uabl; eq "$(default_for nothing 4096 16000)" skip; }
t_wizard_auto_writes_answers() { ENCY_YES=1; ENCY_CONFIG="$TMP/a.env"; stub nvidia-smi 'case "$1" in -L) echo GPU;; *) echo 4096;; esac'
  wizard 2>/dev/null; for k in DATA_DIR VRAM_MIB BACKEND SLOT_core SLOT_fast SLOT_abl SLOT_uabl KIWIX PACKAGES LOOKUP_BUILD; do [ -n "$(kv_get "$ENCY_CONFIG" $k)" ] || { echo "missing $k"; return 1; }; done
  eq "$(kv_get "$ENCY_CONFIG" SLOT_core)" qwen35-4b; eq "$(kv_get "$ENCY_CONFIG" KIWIX)" "wpn ee"; eq "$(kv_get "$ENCY_CONFIG" LOOKUP_BUILD)" no; }
t_main_options_and_dry_run_install() { out=$(main --help); has "$out" "--seed"; fails main --bogus; has "$(main check 2>&1)" "Backend:"
  ENCY_CONFIG="$TMP/none.env"; fails main --config "$TMP/none.env"
  out=$( (main --yes --dry-run --config "$TMP/new.env") 2>&1 || true); has "$out" "no config"
  out=$( (ENCY_DATA_DEFAULT="$TMP/data" main --yes --dry-run) 2>&1 || true); has "$out" "== packages"; has "$out" "== verify"; has "$out" "EncycloPIdia is installed"; }
