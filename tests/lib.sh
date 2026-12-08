# shellcheck shell=bash
# assertions and stubs for tests/run.sh
eq()  { [ "$1" = "$2" ] || { echo "expected [$2] got [$1]"; return 1; }; }
has() { case "$1" in *"$2"*) ;; *) echo "[$1] does not contain [$2]"; return 1 ;; esac; }
fails() { if ( "$@" ) >/dev/null 2>&1; then echo "expected failure: $*"; return 1; fi; }
# stub NAME 'shell body': fake command on PATH
stub() { printf '#!/usr/bin/env bash\n%s\n' "$2" >"$TMP/bin/$1"; chmod +x "$TMP/bin/$1"; }
# hide NAME: make a real command invisible (PATH shadow that reports "not found")
hide() { stub "$1" 'exit 127'; eval "have() { [ \"\$1\" = $1 ] && return 1; command -v \"\$1\" >/dev/null 2>&1; }"; }
fake_root() { export ENCY_ROOT="$TMP/root"; mkdir -p "$ENCY_ROOT/etc" "$ENCY_ROOT/proc"; printf 'ID=%s\nID_LIKE="%s"\n' "$1" "${2:-}" >"$ENCY_ROOT/etc/os-release"; }
