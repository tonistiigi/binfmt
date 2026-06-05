#!/usr/bin/env sh

set -e

: "${QEMU_TARGETS=}"

arch="$(xx-info arch)"

if [ -z "$QEMU_TARGETS" ]; then
  case "$arch" in
    386|arm)
      # Since 10.0, QEMU has disabled configuration of 64-bit guests on 32-bit hosts: https://www.qemu.org/docs/master/about/removed-features.html#bit-hosts-for-64-bit-guests-removed-in-10-0
      if [ "$arch" != "386" ] ; then
        QEMU_TARGETS="$QEMU_TARGETS i386-linux-user"
      fi
      if [ "$arch" != "arm" ] ; then
        QEMU_TARGETS="$QEMU_TARGETS arm-linux-user"
      fi
      ;;
    *)
      if [ "$arch" != "amd64" ]; then
        QEMU_TARGETS="$QEMU_TARGETS x86_64-linux-user"
      fi
      if [ "$arch" != "arm64" ]; then
        QEMU_TARGETS="$QEMU_TARGETS aarch64-linux-user"
      fi
      if [ "$arch" != "arm" ]; then
        QEMU_TARGETS="$QEMU_TARGETS arm-linux-user"
      fi
      if [ "$arch" != "riscv64" ]; then
        QEMU_TARGETS="$QEMU_TARGETS riscv64-linux-user"
      fi
      if [ "$arch" != "ppc64le" ]; then
        QEMU_TARGETS="$QEMU_TARGETS ppc64le-linux-user"
      fi
      if [ "$arch" != "ppc64" ]; then
        QEMU_TARGETS="$QEMU_TARGETS ppc64-linux-user"
      fi
      if [ "$arch" != "s390x" ]; then
        QEMU_TARGETS="$QEMU_TARGETS s390x-linux-user"
      fi
      if [ "$arch" != "386" ] ; then
        QEMU_TARGETS="$QEMU_TARGETS i386-linux-user"
      fi
      if [ "$arch" != "mips64le" ] ; then
        QEMU_TARGETS="$QEMU_TARGETS mips64el-linux-user"
      fi
      if [ "$arch" != "mips64" ] ; then
        QEMU_TARGETS="$QEMU_TARGETS mips64-linux-user"
      fi
      if [ "$arch" != "loong64" ] ; then
        QEMU_TARGETS="$QEMU_TARGETS loongarch64-linux-user"
      fi
      ;;
  esac
fi

extra_cflags=
if [ "$arch" = "riscv64" ]; then
  # Clang 23.1.6 passes QEMU's -fzero-call-used-regs=used-gpr probe but
  # crashes compiling target/arm/helper.c for riscv64. Use all-gpr to
  # avoid the crash while keeping register clearing enabled.
  # https://github.com/qemu/qemu/blob/v11.1.4/meson.build#L706-L710
  extra_cflags=-fzero-call-used-regs=all-gpr
fi

set -x
./configure \
  --prefix=/usr \
  --with-pkgversion=$QEMU_VERSION \
  --enable-linux-user \
  --disable-system \
  --static \
  --disable-brlapi \
  --disable-cap-ng \
  --disable-capstone \
  --disable-curl \
  --disable-curses \
  --disable-docs \
  --disable-gcrypt \
  --disable-gnutls \
  --disable-gtk \
  --disable-guest-agent \
  --disable-guest-agent-msi \
  --disable-libiscsi \
  --disable-libnfs \
  --disable-mpath \
  --disable-nettle \
  --disable-opengl \
  --disable-sdl \
  --disable-spice \
  --disable-tools \
  --disable-vte \
  --disable-werror \
  --disable-debug-info \
  --cross-prefix=$(xx-info)- \
  --host-cc=$(TARGETPLATFORM= TARGETPAIR= xx-clang --print-target-triple)-clang \
  --cc=$(xx-clang --print-target-triple)-clang \
  --extra-cflags="$extra_cflags" \
  --extra-ldflags=-latomic \
  --target-list="$QEMU_TARGETS"
