t_log_warn_to_stderr() { eq "$(log hi 2>&1)" hi; eq "$(warn x 2>&1)" "WARNING: x"; }
t_die_exits_nonzero() { fails die boom; eq "$( (die boom) 2>&1)" "ERROR: boom"; }
t_run_executes_and_dry_runs() { eq "$(run echo ok 2>/dev/null)" ok; ENCY_DRY_RUN=1; eq "$(run echo ok 2>&1)" "[dry-run] echo ok"; }
t_have_and_need() { have bash; fails have no-such-cmd-xyz; need bash awk; fails need bash no-such-cmd-xyz; }
t_ver_ge() { ver_ge 4.2 4.2; ver_ge 5.10 5.9; fails ver_ge 4.1 4.2; ver_ge 26.13.1 26.2; }
t_retry_until_success() { ENCY_RETRY_SLEEP=0; n=0; f() { n=$((n + 1)); [ $n -ge 3 ]; }; retry 5 f; eq $n 3; fails retry 2 false; }
t_human_sizes() { eq "$(human 500)" "500 MB"; eq "$(human 2777)" "2.7 GB"; }
t_kv_get_set_roundtrip() { f="$TMP/a b/kv"; kv_set "$f" A 1; kv_set "$f" B "x y"; kv_set "$f" A 2; eq "$(kv_get "$f" A)" 2; eq "$(kv_get "$f" B)" "x y"; eq "$(kv_get "$TMP/none" A)" ""; }
