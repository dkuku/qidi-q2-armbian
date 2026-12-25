#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$DIR/build"

# Minimalny, czysty obraz Armbian Debian Bookworm/Trixie dla Qidi Q2 (X-9-1 / RK3308B-S).
# Wymaga dzialajacego Dockera.
RELEASE="${RELEASE:-bookworm}"

exec ./compile.sh \
  BOARD=qidi-q2 \
  BRANCH=current \
  RELEASE="$RELEASE" \
  BUILD_DESKTOP=no \
  BUILD_MINIMAL=yes \
  KERNEL_CONFIGURE=no \
  ENABLE_EXTENSIONS="" \
  "$@"
