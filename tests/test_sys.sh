t_os_id_and_family() {
  for p in "debian:debian" "ubuntu:debian" "linuxmint:debian:ubuntu debian" "fedora:fedora" "rocky:fedora:rhel centos fedora" \
           "arch:arch" "endeavouros:arch:arch" "opensuse-leap:suse:suse opensuse" "alpine:alpine" "nixos:unknown"; do
    IFS=: read -r id fam like <<<"$p"; fake_root "$id" "$like"; eq "$(os_family)" "$fam"; has "$(os_id)" "$id"
  done
  ENCY_ROOT="$TMP/missing"; eq "$(os_family)" unknown
}
t_pkg_cmd_and_list() { eq "$(pkg_cmd debian)" "apt-get install -y"; eq "$(pkg_cmd alpine)" "apk add"; fails pkg_cmd unknown
  for f in debian fedora arch suse alpine; do has "$(pkg_list $f)" bubblewrap; done; eq "$(pkg_list nope)" ""; }
t_ram_cpu_arch() { fake_root debian; printf 'MemTotal:       16000000 kB\n' >"$ENCY_ROOT/proc/meminfo"; printf 'flags : fpu avx2 sse\n' >"$ENCY_ROOT/proc/cpuinfo"
  eq "$(ram_mib)" 15625; cpu_flag avx2; fails cpu_flag avx512f; [ -n "$(arch)" ]; }
t_disk_free_mib_for_missing_dir() { v=$(disk_free_mib "$TMP/not/yet/there"); [ "$v" -gt 0 ]; }
t_pkg_prepare_refreshes_apt_and_enables_epel() { stub sudo 'echo "$@" >>"$TMP/sudo"'
  fake_root debian; pkg_prepare debian sudo 2>/dev/null; eq "$(cat "$TMP/sudo")" "apt-get update"
  fake_root fedora; : >"$TMP/sudo"; pkg_prepare fedora sudo 2>/dev/null; eq "$(cat "$TMP/sudo")" ""
  fake_root rocky "rhel centos fedora"; pkg_prepare fedora sudo 2>/dev/null
  has "$(cat "$TMP/sudo")" "dnf install -y epel-release dnf-plugins-core"; has "$(cat "$TMP/sudo")" "dnf config-manager --set-enabled crb"
  : >"$TMP/sudo"; pkg_prepare arch sudo; eq "$(cat "$TMP/sudo")" ""; }
