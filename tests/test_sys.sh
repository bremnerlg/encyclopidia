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
t_pkg_missing_asks_each_package_manager() {
  stub pacman 'shift; for p; do [ "$p" = sox ] && echo "$p"; done; exit 127'; eq "$(pkg_missing arch espeak-ng sox)" sox
  stub dpkg-query '[ "$3" = sox ] || echo "install ok installed"'; eq "$(pkg_missing debian espeak-ng sox)" sox
  stub rpm '[ "$3" != sox ]'; eq "$(pkg_missing fedora espeak-ng sox)" sox; eq "$(pkg_missing suse sox)" sox
  stub apk '[ "$3" != sox ]'; eq "$(pkg_missing alpine espeak-ng sox)" sox
  eq "$(pkg_missing unknown a b | paste -sd' ' -)" "a b"; }
t_pkg_ensure_installs_only_what_is_missing() { fake_root arch; stub sudo 'echo "$@" >>"$TMP/sudo"'
  stub pacman 'shift; for p; do [ "$p" = sox ] && echo "$p"; done; exit 127'
  out=$(pkg_ensure "the voice" espeak-ng sox 2>&1); has "$out" "installing sox for the voice"
  has "$(cat "$TMP/sudo")" "pacman -S --needed --noconfirm sox"; case "$(cat "$TMP/sudo")" in *espeak*) echo "reinstalled espeak-ng"; return 1 ;; esac
  : >"$TMP/sudo"; pkg_ensure "the voice" espeak-ng 2>/dev/null; eq "$(cat "$TMP/sudo")" ""
  # no terminal and no cached sudo password: stop with the reason instead of failing inside sudo
  stub sudo 'exit 1'; fails pkg_ensure "the voice" sox
  # as root: the package manager runs directly, without sudo
  stub sudo 'echo "$@" >>"$TMP/sudo"'; : >"$TMP/sudo"; stub pacman 'echo "$@" >>"$TMP/pm"; [ "$1" != -T ] || echo sox; exit 0'
  ENCY_UID=0 pkg_ensure "the voice" sox 2>/dev/null; eq "$(cat "$TMP/sudo")" ""; has "$(cat "$TMP/pm")" "-S --needed --noconfirm sox"
  fake_root nixos; fails pkg_ensure "the voice" sox; }
t_pkg_list_uses_the_el_row_on_rhel_likes() {
  fake_root fedora; has "$(pkg_list fedora)" libzim-devel
  fake_root rocky "rhel centos fedora"; case "$(pkg_list fedora)" in *libzim*) echo "libzim on Rocky"; return 1 ;; esac
  has "$(pkg_list fedora)" xapian-core-devel; eq "$(pkg_list fedora voice-packages.tsv)" "espeak-ng sox"   # no el row: the family's
  eq "$(lookup_lib_packages fedora)" xapian-core-devel; }
