#!/usr/bin/env bash
# Build the upstream Quickshell that Caelestia's shell needs into a private prefix (no root).
#   scripts/build-quickshell.sh [--rebuild]
#
# Why a private Quickshell: caelestia-shell needs upstream quickshell, but the system qs is noctalia-qs, which
# skwd-wall needs. Upstream is built into $QS_UPSTREAM and only `qs -c caelestia` uses it (bin/qs, put first on
# Hyprland's PATH by hypr/hypr-user.lua). Quickshell uses private Qt APIs, so it is rebuilt whenever the system Qt
# version changes (the stamp file records what it was built for).
set -euo pipefail
QS_UPSTREAM=${QS_UPSTREAM:-$HOME/.local/opt/quickshell-upstream}
SRC=${QS_SRC:-$HOME/.local/src}
QS_REV=9b0f339b19057f4731bf3b48293307d7ef241671   # quickshell-mirror/quickshell master, 2026-12-09 (0.3.2+)
CLI11_TAG=v2.6.1
rebuild=""; [ "${1:-}" = --rebuild ] && rebuild=1

build_missing=()
for p in cmake ninja pkgconf qt6-base qt6-declarative qt6-shadertools qt6-wayland qt6-svg spirv-tools wayland-protocols \
         libdrm mesa jemalloc cpptrace pipewire pam polkit glib2 libxcb vulkan-icd-loader; do
  pacman -Q "$p" >/dev/null 2>&1 || build_missing+=("$p")
done

qt=$(pacman -Q qt6-base 2>/dev/null | awk '{print $2}')
stamp=$QS_UPSTREAM/.built-for
if [ -z "$rebuild" ] && [ -x "$QS_UPSTREAM/bin/qs" ] && [ "$(cat "$stamp" 2>/dev/null)" = "$QS_REV qt6-base $qt" ]; then
  echo "upstream Quickshell in $QS_UPSTREAM is current (rev ${QS_REV:0:7}, Qt $qt)"
  exit 0
fi
if [ ${#build_missing[@]} -gt 0 ]; then
  echo "can't build upstream Quickshell yet; install its build packages first:"
  echo "  sudo pacman -S --needed ${build_missing[*]}"
  exit 1
fi

echo "building upstream Quickshell ${QS_REV:0:7} for Qt $qt into $QS_UPSTREAM (a few minutes)"
mkdir -p "$SRC"
vk=$(pacman -Q vulkan-icd-loader | awk '{print $2}' | sed 's/^[0-9]*://; s/-.*//')
get() {  # get <dir> <url> <ref>
  [ -d "$SRC/$1/.git" ] || timeout 300 git clone -q --filter=blob:none "$2" "$SRC/$1"
  timeout 120 git -C "$SRC/$1" fetch -q --tags origin
  git -C "$SRC/$1" -c advice.detachedHead=false checkout -q "$3"
}
get cli11 https://github.com/CLIUtils/CLI11.git "$CLI11_TAG"
get vulkan-headers https://github.com/KhronosGroup/Vulkan-Headers.git "v$vk"
get quickshell-upstream https://github.com/quickshell-mirror/quickshell.git "$QS_REV"
cmake -S "$SRC/cli11" -B "$SRC/cli11/build" -G Ninja -DCMAKE_INSTALL_PREFIX="$QS_UPSTREAM/cli11" \
  -DCLI11_BUILD_TESTS=OFF -DCLI11_BUILD_EXAMPLES=OFF -DCLI11_BUILD_DOCS=OFF >/dev/null
cmake --install "$SRC/cli11/build" >/dev/null
cmake -S "$SRC/vulkan-headers" -B "$SRC/vulkan-headers/build" -G Ninja \
  -DCMAKE_INSTALL_PREFIX="$QS_UPSTREAM/vulkan-headers" >/dev/null
cmake --install "$SRC/vulkan-headers/build" >/dev/null
b=$SRC/quickshell-upstream/build
rm -rf "$b"
cmake -S "$SRC/quickshell-upstream" -B "$b" -G Ninja -Wno-dev -DCMAKE_BUILD_TYPE=RelWithDebInfo \
  -DCMAKE_INSTALL_PREFIX="$QS_UPSTREAM" -DINSTALL_QMLDIR="$QS_UPSTREAM/lib/qt6/qml" \
  -DCMAKE_PREFIX_PATH="$QS_UPSTREAM/cli11;$QS_UPSTREAM/vulkan-headers" \
  -DDISTRIBUTOR="tsukiyo (private prefix)" -DDISTRIBUTOR_DEBUGINFO_AVAILABLE=NO -DGIT_REVISION="$QS_REV" >/dev/null
nice -n 15 cmake --build "$b" -j"$(( $(nproc) * 3 / 4 ))" > "$b.log" 2>&1 || { tail -20 "$b.log"; echo "build failed (log: $b.log)"; exit 1; }
cmake --install "$b" >/dev/null
echo "$QS_REV qt6-base $qt" > "$stamp"
echo "built: $("$QS_UPSTREAM/bin/qs" --version | head -1)"
