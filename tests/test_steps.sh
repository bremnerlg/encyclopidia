t_paths_cfg_slot_model() { setup_cfg; has "$(models_dir)" .local/share/llm-models; has "$(llama_dir cpu)" "llama.cpp-$LLAMA_TAG/cpu/llama-$LLAMA_TAG"
  eq "$(cfg BACKEND)" cpu; eq "$(slot_model core)" qwen35-4b; eq "$(slot_model fast)" ""; }
t_step_done_mark_done() { setup_cfg; fails step_done files; mark_done files; step_done files; ENCY_DRY_RUN=1; mark_done llama; fails step_done llama; }
t_step_packages() { setup_cfg; step_packages 2>/dev/null; kv_set "$ENCY_CONFIG" PACKAGES yes; fake_root debian; stub sudo 'echo "$@" >>"$TMP/sudo"'
  step_packages 2>/dev/null; has "$(cat "$TMP/sudo")" "apt-get install -y build-essential"; fake_root nixos; fails step_packages; }
t_copy_tree_and_step_files_keep_runtime_data() { setup_cfg; mkdir -p "$HOME/.pi/agent/sessions"; echo secret >"$HOME/.pi/agent/auth.json"
  step_files 2>/dev/null; [ -f "$HOME/.pi/agent/extensions/loop-guard.ts" ]; [ -x "$HOME/.local/bin/qwen-server" ]; [ -d "$HOME/.local/share/cartridges/lookup" ]
  eq "$(cat "$HOME/.pi/agent/auth.json")" secret; copy_tree "$TMP/data2" "$TMP/x" 2>/dev/null || true
  # a destination symlink is replaced, never written through (e.g. a linked ~/.agents/AGENTS.md)
  mkdir -p "$TMP/src2" "$TMP/dest2"; echo new >"$TMP/src2/AGENTS.md"; echo global >"$TMP/outside"
  ln -s "$TMP/outside" "$TMP/dest2/AGENTS.md"
  copy_tree "$TMP/src2" "$TMP/dest2" 2>/dev/null
  eq "$(cat "$TMP/outside")" global; [ ! -L "$TMP/dest2/AGENTS.md" ]; eq "$(cat "$TMP/dest2/AGENTS.md")" new
  has "$(cat "$ENCY_ENV")" "LOOKUP_BOOKS=\"$TMP/data\""; has "$(cat "$ENCY_ENV")" "/cpu/llama-$LLAMA_TAG"; ENCY_DRY_RUN=1; rm "$ENCY_ENV"; write_env 2>/dev/null; [ ! -f "$ENCY_ENV" ]; }
t_step_models_dry_and_real() { setup_cfg; mkdir -p "$TMP/seed"; for f in Qwen3.5-4B-UD-Q4_K_XL.gguf bekko-embedding-v1-a25m-Q8_0.gguf gte-reranker-modernbert-base-Q8_0.gguf multilingual-reranker-small-v1.2-Q8_0.gguf; do : >"$TMP/seed/$f"; done
  ENCY_SEED_DIR="$TMP/seed"; sha_ok() { return 0; }; step_models 2>/dev/null; has "$(cat "$(models_dir)/profiles/core.conf")" "model $(models_dir)/Qwen3.5-4B-UD-Q4_K_XL.gguf"
  [ ! -f "$(models_dir)/profiles/fast.conf" ]; ENCY_DRY_RUN=1; has "$(step_models 2>&1)" "render profile core"; }
t_step_node_pi() { setup_cfg; ENCY_DRY_RUN=1; arch() { echo x86_64; }; out=$(step_node_pi 2>&1); has "$out" "node-v$NODE_VERSION-linux-x64.tar.xz"; has "$out" "$PI_PACKAGE@$PI_VERSION"
  arch() { echo aarch64; }; has "$(step_node_pi 2>&1)" linux-arm64; arch() { echo riscv64; }; fails step_node_pi; }
t_step_python() { setup_cfg; ENCY_DRY_RUN=1; out=$(step_python 2>&1); has "$out" "python3 -m venv"; has "$out" requirements.txt; }
t_step_kiwix() { setup_cfg; ENCY_DRY_RUN=1; kiwix_latest() { echo "${2}_2026-10.zim"; }; out=$(step_kiwix 2>&1); has "$out" "electronics.stackexchange.com_en_all_2026-10.zim"
  kv_set "$ENCY_CONFIG" KIWIX "bogus"; has "$(step_kiwix 2>&1)" "unknown Kiwix key"; kv_set "$ENCY_CONFIG" KIWIX ee; kiwix_latest() { :; }; fails step_kiwix; }
t_step_lookup_and_verify() { setup_cfg; ENCY_DRY_RUN=1; out=$(step_lookup 2>&1); has "$out" "make -C"; has "$out" "index build deferred"
  kv_set "$ENCY_CONFIG" LOOKUP_BUILD yes; has "$(step_lookup 2>&1)" lookup-build; has "$(step_verify 2>&1)" "qwen-server start"; }
t_step_lookup_build_failure_is_fatal() { setup_cfg; local d="$HOME/.local/share/cartridges/lookup"
  mkdir -p "$d/src" "$d/bin"; printf 'all:\n\t@false\n' >"$d/src/Makefile"; fails step_lookup
  printf 'all:\n\t@true\n' >"$d/src/Makefile"; fails step_lookup; touch "$d/bin"/{lkbuild,lkdump,lookupd,lkbooks}; chmod +x "$d/bin"/*
  step_lookup 2>/dev/null; }
t_install_all_resumes() { setup_cfg; for s in $STEPS; do eval "step_$s() { echo $s >>\"\$TMP/ran\"; }"; done; step_kiwix() { return 1; }
  fails install_all; has "$(cat "$TMP/ran")" python; step_kiwix() { echo kiwix >>"$TMP/ran2"; }; : >"$TMP/ran"; install_all 2>/dev/null
  eq "$(cat "$TMP/ran" | tr '\n' ' ')" "lookup voice verify "; eq "$(cat "$TMP/ran2")" kiwix; }
t_install_all_records_each_step_by_name() { setup_cfg; for st in $STEPS; do eval "step_$st() { :; }"; done
  step_models() { s=clobbered; step=clobbered; f=x; u=x; }; install_all 2>/dev/null
  for st in $STEPS; do step_done "$st" || { echo "step $st not recorded"; return 1; }; done
  ! grep -q '^step_=' "$ENCY_STATE"; ! grep -q clobbered "$ENCY_STATE"; }
t_files_step_reruns_when_repo_files_change() { local r="$TMP/repo" a b
  mkdir -p "$r/bin" "$r/pi-agent" "$r/cartridges"; echo one >"$r/bin/tool"; a=$(tree_sum "$r/bin" "$r/pi-agent")
  eq "$(tree_sum "$r/bin" "$r/pi-agent")" "$a"; echo two >"$r/bin/tool"; b=$(tree_sum "$r/bin" "$r/pi-agent"); [ "$a" != "$b" ]
  echo x >"$r/pi-agent/new"; [ "$(tree_sum "$r/bin" "$r/pi-agent")" != "$b" ]
  setup_cfg; ENCY_REPO="$r" mark_done files; ENCY_REPO="$r" step_done files; echo three >"$r/bin/tool"; ENCY_REPO="$r" fails step_done files; }
