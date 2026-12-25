#!/bin/bash
# Run on macOS after updating core: ./rebuild-core.sh
set -euo pipefail
cd "$(dirname "$0")"
root=$PWD

fail() { echo "错误：$*" >&2; exit 1; }
[[ $(uname -s) == Darwin ]] || fail "请在 macOS 上运行此脚本"
for tool in git bun node go xcrun python3; do
  command -v "$tool" >/dev/null || fail "缺少 $tool"
done
xcrun --find clang >/dev/null
xcrun --find llvm-objdump >/dev/null

# Keep the user's current core revision. Only sync its pinned frontend.
if [[ ! -e core/.git ]]; then
  git submodule update --init -- core
fi
cd core
git submodule update --init --recursive -- frontend
echo "构建 core $(git rev-parse --short HEAD)，frontend $(git -C frontend rev-parse --short HEAD)"
mkdir -p build
stage=$(mktemp -d "$PWD/build/rebuild.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT

# Use a project-local compiler and caches without changing the system Python.
tools="$PWD/build/cross-tools"
if [[ ! -x "$tools/ziglang/zig" ]]; then
  python3 -m pip install --target "$tools" --only-binary=:all: --no-deps ziglang==0.14.1
fi
export PATH="$tools/ziglang:$PATH"

echo '[1/4] 构建网页'
(
  cd frontend
  bun install --frozen-lockfile
  bun run build
  test -s dist/index.html
)

echo '[2/4] 构建 macOS ARM64 动态库'
export CGO_ENABLED=1
GOOS=darwin GOARCH=arm64 CC=clang MACOSX_DEPLOYMENT_TARGET=12.0 \
  CGO_CFLAGS='-O2 -arch arm64 -mmacosx-version-min=12.0' \
  CGO_LDFLAGS='-O2 -arch arm64 -mmacosx-version-min=12.0' \
  go build -buildmode=c-shared \
    -ldflags='-s -w -extldflags=-Wl,-install_name,@rpath/libserver.dylib' \
    -o "$stage/libserver.dylib" .

echo '[3/4] 构建 Windows x64 动态库'
GOOS=windows GOARCH=amd64 CC='zig cc -target x86_64-windows-gnu' \
  ZIG_GLOBAL_CACHE_DIR="$PWD/build/zig-cache" ZIG_LOCAL_CACHE_DIR="$PWD/build/zig-local" \
  GOCACHE="$PWD/build/go-win-cache" \
  go build -buildmode=c-shared -ldflags='-s -w' -o "$stage/libserver.dll" .

echo '[4/4] 校验架构、导出接口和网页资源'
[[ $(lipo -archs "$stage/libserver.dylib") == arm64 ]] || fail 'macOS 架构错误'
file "$stage/libserver.dll" | grep -E 'PE32\+.*DLL.*x86-64'
nm -gU "$stage/libserver.dylib" > "$stage/mac.exports"
xcrun llvm-objdump -p "$stage/libserver.dll" > "$stage/win.exports"
for symbol in StartServer StartServices StopServer; do
  grep -q " _$symbol$" "$stage/mac.exports" || fail "macOS 缺少 $symbol"
  grep -q " $symbol$" "$stage/win.exports" || fail "Windows 缺少 $symbol"
done
python3 - "$stage" <<'PY'
from pathlib import Path
import re, sys

web = Path('frontend/dist')
index = (web / 'index.html').read_bytes()
assets = re.findall(r'(?:src|href)="/(assets/[^"]+\.(?:js|css))"', index.decode())
if not assets:
    sys.exit('未找到网页入口资源')
for ext in ('dll', 'dylib'):
    lib = (Path(sys.argv[1]) / ('libserver.' + ext)).read_bytes()
    for name in ['index.html', *assets]:
        content = (web / name).read_bytes()
        if not content or content not in lib:
            sys.exit(f'{ext} 未嵌入最新的 {name}')
PY

# Both libraries are ready. Rename on the same filesystem to avoid partial files.
for target in macos/libserver.dylib windows/libserver.dll; do
  [[ -w "$root/${target%/*}" ]] || fail "无法写入 $target"
done
mv -f "$stage/libserver.dylib" "$root/macos/libserver.dylib"
mv -f "$stage/libserver.dll" "$root/windows/libserver.dll"
echo '已更新 macos/libserver.dylib 和 windows/libserver.dll'
