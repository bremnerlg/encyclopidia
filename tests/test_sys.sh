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
t_gpu_vendor_nvidia_amd_none() {
  stub nvidia-smi 'case "$1" in -L) echo "GPU 0: RTX";; *) echo 4096;; esac'; eq "$(gpu_vendor)" nvidia; eq "$(vram_mib)" 4096
  stub nvidia-smi 'exit 1'; stub lspci 'echo "03:00.0 VGA compatible controller: Advanced Micro Devices [AMD/ATI] Radeon"'; eq "$(gpu_vendor)" amd
  stub lspci 'echo "00:02.0 VGA compatible controller: Intel Corporation UHD"'; eq "$(gpu_vendor)" intel
  stub lspci 'echo "00:01.0 Host bridge"'; eq "$(gpu_vendor)" none
}
t_vram_mib_rocm_and_unknown() { hide nvidia-smi; stub rocm-smi 'printf "device,vram total\ncard0,8589934592\n"'; eq "$(vram_mib)" 8192
  rm "$TMP/bin/rocm-smi"; hide rocm-smi; eq "$(vram_mib)" 0; }
t_backend_choice() { stub nvcc 'exit 0'; eq "$(backend nvidia)" cuda; eq "$(backend amd)" vulkan; eq "$(backend none)" cpu
  hide nvcc; eq "$(backend nvidia)" vulkan; }
