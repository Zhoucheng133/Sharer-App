@echo off
setlocal
cd /d "%~dp0" || exit /b 1
if not exist core\.git (
  git submodule update --init -- core || exit /b 1
)
cd core || exit /b 1
if not exist frontend\.git (
  git submodule update --init --recursive -- frontend || exit /b 1
)
cd frontend || exit /b 1
bun install --frozen-lockfile || exit /b 1
bun run build || exit /b 1
if not exist dist\index.html exit /b 1
cd .. || exit /b 1

set "CGO_ENABLED=1"
set "GOARCH=amd64"
set "CC=gcc"
if not exist build (mkdir build || exit /b 1)
go build -buildmode=c-shared -ldflags="-s -w" -o build\libserver.dll . || exit /b 1

objdump -p build\libserver.dll > build\win.exports || exit /b 1
findstr /C:"pei-x86-64" build\win.exports >nul || exit /b 1
for %%S in (StartServer StartServices StopServer) do (
  findstr /E /C:"%%S" build\win.exports >nul || (
    echo Missing %%S
    exit /b 1
  )
)
move /Y build\libserver.dll ..\windows\libserver.dll || exit /b 1
echo Updated windows\libserver.dll
