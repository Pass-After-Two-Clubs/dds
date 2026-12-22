#!/usr/bin/env bash
# Build the existing DDS Web C ABI as an Android ARM64 shared library.
set -euo pipefail
cd "$(dirname "$0")/../.."
compiler="${ANDROID_NDK_HOME:?Set ANDROID_NDK_HOME}/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android21-clang++"
output="${1:?Pass an output path for libdds.so}"
mapfile -t sources < <(find library/src -name '*.cpp' -print | sort)
"$compiler" -std=c++20 -O3 -fPIC -shared -static-libstdc++ -pthread \
  -Wall -Wextra -Werror -Wno-unused-parameter \
  -DDDS_WEB_WASM_NO_MAIN -Ilibrary/src \
  -Wl,--no-undefined,-soname,libdds.so,-z,max-page-size=16384 \
  "${sources[@]}" web/dds_web_wasm.cpp -o "$output"
