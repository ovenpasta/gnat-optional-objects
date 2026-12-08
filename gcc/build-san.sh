#!/bin/bash
# Build libsanitizer (ASan/TSan/LSan/UBSan run-times) for the GCC 16.1.0 tree
# in a separate build directory, without touching build/ or install/.
# Only C and C++ are enabled: the sanitizer run-times do not need Ada, so
# concurrent edits under gcc/ada do not affect this build.
# Install afterwards with:
#   make -C build-san/x86_64-pc-linux-gnu/libsanitizer install
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/." && pwd)
TC=${HOST_GNAT_DIR:-$(ls -d "$HOME"/.local/share/alire/toolchains/gnat_native_16* 2>/dev/null | head -1)}
export PATH=$TC/bin:$PATH
mkdir -p $ROOT/build-san && cd $ROOT/build-san
if [ ! -f Makefile ]; then
  ../src/configure --prefix=$ROOT/install --enable-languages=c,c++ \
    --disable-bootstrap --disable-multilib --disable-nls \
    --disable-libgomp --disable-libquadmath --disable-libssp \
    --disable-libvtv --disable-libitm --disable-libatomic \
    --disable-lto --disable-plugin MAKEINFO=missing
fi
make -j8 all-gcc
make -j8 all-target-libgcc
make -j8 all-target-libstdc++-v3
make -j8 all-target-libsanitizer
echo SAN_BUILD_DONE
