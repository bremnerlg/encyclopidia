# shellcheck shell=bash
# sys: distro, package manager and hardware probes. ENCY_ROOT lets the tests fake /etc and /proc.
ENCY_ROOT=${ENCY_ROOT:-}

os_id() { ( . "$ENCY_ROOT/etc/os-release" 2>/dev/null; printf '%s %s\n' "${ID:-unknown}" "${ID_LIKE:-}" ); }

# os_family: debian | fedora | arch | suse | alpine | unknown
os_family() {
  local ids; ids=" $(os_id) "
  case "$ids" in
    *" debian "*|*" ubuntu "*) echo debian ;;
    *" fedora "*|*" rhel "*|*" centos "*|*" rocky "*|*" almalinux "*) echo fedora ;;
    *" arch "*|*" manjaro "*|*" endeavouros "*) echo arch ;;
    *" suse "*|*" opensuse"*) echo suse ;;
    *" alpine "*) echo alpine ;;
    *) echo unknown ;;
  esac
}

# pkg_cmd FAMILY: the install command prefix for that family
pkg_cmd() {
  case "$1" in
    debian) echo "apt-get install -y" ;; fedora) echo "dnf install -y" ;; arch) echo "pacman -S --needed --noconfirm" ;;
    suse) echo "zypper install -y" ;; alpine) echo "apk add" ;; *) return 1 ;;
  esac
}

# pkg_list FAMILY: build and runtime packages EncycloPIdia needs (from manifests/packages.tsv)
pkg_list() { awk -F'\t' -v f="$1" '$1 == f { print $2 }' "$ENCY_REPO/manifests/packages.tsv"; }

ram_mib()  { awk '/^MemTotal:/ { print int($2 / 1024) }' "$ENCY_ROOT/proc/meminfo" 2>/dev/null || echo 0; }
cpu_flag() { grep -qw "$1" "$ENCY_ROOT/proc/cpuinfo" 2>/dev/null; }
arch()     { uname -m; }

# disk_free_mib DIR: free space where DIR is (or would be) created
disk_free_mib() {
  local d=$1
  while [ ! -d "$d" ]; do d=$(dirname "$d"); done
  df -Pm "$d" | awk 'NR == 2 { print $4 }'
}

# gpu_vendor: nvidia | amd | intel | none
gpu_vendor() {
  if have nvidia-smi && nvidia-smi -L >/dev/null 2>&1; then echo nvidia; return; fi
  local l; l=$(lspci 2>/dev/null | grep -iE 'vga|3d|display' || true)
  case "$l" in
    *NVIDIA*|*nvidia*) echo nvidia ;; *AMD*|*ATI*|*Radeon*) echo amd ;; *Intel*) echo intel ;; *) echo none ;;
  esac
}

# vram_mib: total VRAM of the first GPU, 0 when unknown or none
vram_mib() {
  local v=""
  if have nvidia-smi; then v=$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits 2>/dev/null | head -n1 | tr -dc 0-9); fi
  if [ -z "$v" ] && have rocm-smi; then
    v=$(rocm-smi --showmeminfo vram --csv 2>/dev/null | awk -F, 'NR == 2 { print int($2 / 1048576) }')
  fi
  echo "${v:-0}"
}

# backend VENDOR: llama.cpp build to install (CUDA only when nvcc exists, else Vulkan; CPU without a GPU)
backend() {
  case "$1" in
    nvidia) if have nvcc; then echo cuda; else echo vulkan; fi ;;
    amd|intel) echo vulkan ;;
    *) echo cpu ;;
  esac
}
