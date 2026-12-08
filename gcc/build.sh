#!/bin/bash
# Fetch GCC 16.1.0 and build a C+Ada compiler with the Alire GNAT as host compiler.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/." && pwd)
TC=${HOST_GNAT_DIR:-$(ls -d "$HOME"/.local/share/alire/toolchains/gnat_native_16* 2>/dev/null | head -1)}
export PATH=$TC/bin:$PATH
cd $ROOT
if [ ! -d src ]; then
  curl -fL --retry 3 -o gcc-16.1.0.tar.xz https://ftp.gnu.org/gnu/gcc/gcc-16.1.0/gcc-16.1.0.tar.xz
  mkdir src && tar -xf gcc-16.1.0.tar.xz -C src --strip-components=1
  (cd src && ./contrib/download_prerequisites)
  (cd src && git init -q && git add -A >/dev/null 2>&1 && git -c user.name=local -c user.email=local@localhost commit -q -m "GCC 16.1.0 pristine" )
fi
mkdir -p build && cd build
if [ ! -f Makefile ]; then
  ../src/configure --prefix=$ROOT/install --enable-languages=c,ada \
    --disable-bootstrap --disable-multilib --disable-nls \
    --disable-libsanitizer --disable-libgomp --disable-libquadmath \
    --disable-libssp --disable-libvtv --disable-libitm --disable-libatomic \
    --disable-lto --disable-plugin MAKEINFO=missing
fi
make -j16
make install
echo BUILD_DONE
