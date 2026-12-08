#!/bin/bash
# Build GCC 16.1.0 with the optional-objects patches (C and Ada only).
#
# Needs: a GNAT 16 compiler on PATH (for example from Alire:
#   alr toolchain --select gnat_native=16.1.0, then add its bin/ to PATH),
# gcc, make, curl, tar, patch, and about 10 GB of disk.
# The compiler is installed in $PREFIX (default: gcc/install here).
#
#   ./build.sh                 # download, patch, configure, build, install
#   JOBS=8 PREFIX=$HOME/gnat-optional ./build.sh
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
WORK=${WORK:-$HERE/gcc}
PREFIX=${PREFIX:-$WORK/install}
JOBS=${JOBS:-$(nproc)}
VERSION=16.1.0

command -v gnat >/dev/null || { echo "error: a GNAT 16 compiler must be on PATH" >&2; exit 1; }
mkdir -p "$WORK" && cd "$WORK"
if [ ! -d src ]; then
  [ -f gcc-$VERSION.tar.xz ] ||
    curl -fL -o gcc-$VERSION.tar.xz https://ftp.gnu.org/gnu/gcc/gcc-$VERSION/gcc-$VERSION.tar.xz
  mkdir src.tmp && tar -xf gcc-$VERSION.tar.xz -C src.tmp --strip-components=1
  (cd src.tmp && ./contrib/download_prerequisites)
  (cd src.tmp && for p in "$HERE"/patches/*.patch; do patch -p1 -s --no-backup-if-mismatch < "$p"; done)
  mv src.tmp src
fi
mkdir -p build && cd build
[ -f Makefile ] ||
  ../src/configure --prefix="$PREFIX" --enable-languages=c,ada \
    --disable-bootstrap --disable-multilib --disable-nls \
    --disable-libsanitizer --disable-libgomp --disable-libquadmath \
    --disable-libssp --disable-libvtv --disable-libitm --disable-libatomic \
    --disable-lto --disable-plugin MAKEINFO=missing
make -j"$JOBS"
make install
echo "Installed in $PREFIX. Use: export PATH=$PREFIX/bin:\$PATH"
