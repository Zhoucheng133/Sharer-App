#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
[[ $(uname -s) == Darwin ]] || { echo 'Use rebuild-core.bat on Windows.' >&2; exit 1; }

[[ -e core/.git ]] || git submodule update --init -- core
cd core
[[ -e frontend/.git ]] || git submodule update --init --recursive -- frontend
(
  cd frontend
  bun install --frozen-lockfile
  bun run build
  test -s dist/index.html
)

mkdir -p build
export CGO_ENABLED=1 GOARCH=arm64 CC=clang MACOSX_DEPLOYMENT_TARGET=12.0
export CGO_CFLAGS='-O2 -arch arm64 -mmacosx-version-min=12.0'
export CGO_LDFLAGS="$CGO_CFLAGS"
go build -buildmode=c-shared \
  -ldflags='-s -w -extldflags=-Wl,-install_name,@rpath/libserver.dylib' \
  -o build/libserver.dylib .

lipo build/libserver.dylib -verify_arch arm64
exports=$(nm -gU build/libserver.dylib)
for symbol in StartServer StartServices StopServer; do
  grep -q " _$symbol$" <<< "$exports" || { echo "Missing $symbol" >&2; exit 1; }
done
mv -f build/libserver.dylib ../macos/libserver.dylib
echo 'Updated macos/libserver.dylib'
