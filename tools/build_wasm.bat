@echo off
setlocal EnableDelayedExpansion
pushd "%~dp0.."

REM ============================================================================
REM  build_wasm.bat - configure and build the gallery for WebAssembly
REM
REM    build_wasm.bat                  configure + build qt\build\wasm (Release)
REM    build_wasm.bat qt\build\wasm    build another tree
REM
REM  Environment overrides:
REM    EMSDK               emsdk root (default S:\SDK\emsdk)
REM    QT_WASM_KIT         Qt wasm_singlethread kit (default S:\SDK\Qt\6.11.1\wasm_singlethread)
REM    QT_HOST_KIT         Qt host msvc2022_64 kit   (default S:\SDK\Qt\6.11.1\msvc2022_64)
REM ============================================================================

set "TREE=%~1"
if "%TREE%"=="" set "TREE=qt\build\wasm"

if not defined EMSDK (
    if exist "S:\SDK\emsdk" set "EMSDK=S:\SDK\emsdk"
)
if not defined QT_WASM_KIT (
    if exist "S:\SDK\Qt\6.11.1\wasm_singlethread" set "QT_WASM_KIT=S:\SDK\Qt\6.11.1\wasm_singlethread"
)
if not defined QT_HOST_KIT (
    if exist "S:\SDK\Qt\6.11.1\msvc2022_64" set "QT_HOST_KIT=S:\SDK\Qt\6.11.1\msvc2022_64"
)

if not defined EMSDK (
    echo [wasm] EMSDK not set and S:\SDK\emsdk not found
    popd & exit /b 2
)
if not defined QT_WASM_KIT (
    echo [wasm] QT_WASM_KIT not set and wasm_singlethread kit not found
    popd & exit /b 2
)
if not defined QT_HOST_KIT (
    echo [wasm] QT_HOST_KIT not set and host msvc2022_64 kit not found
    popd & exit /b 2
)

set "EMSDK=%EMSDK:\=/%"
set "QT_WASM_KIT=%QT_WASM_KIT:\=/%"
set "QT_HOST_KIT=%QT_HOST_KIT:\=/%"

if not exist "%EMSDK%\.emscripten" (
    echo [wasm] Emscripten is not activated: %EMSDK%\.emscripten missing
    popd & exit /b 2
)

set "EMSDK_NODE=%EMSDK%/node/22.16.0_64bit/bin/node.exe"
if not exist "%EMSDK_NODE%" set "EMSDK_NODE="
set "EMSDK_PYTHON=%EMSDK%/python/3.13.3_64bit/python.exe"
if not exist "%EMSDK_PYTHON%" set "EMSDK_PYTHON="
set "PATH=%EMSDK%;%EMSDK%/upstream/emscripten;%PATH%"

echo [wasm] EMSDK  : %EMSDK%
echo [wasm] wasmQt : %QT_WASM_KIT%
echo [wasm] hostQt : %QT_HOST_KIT%
echo [wasm] tree   : %TREE%

call "%QT_WASM_KIT%/bin/qt-cmake.bat" -S qt -B "%TREE%" -G Ninja ^
    -DCMAKE_BUILD_TYPE=Release ^
    -DQT_HOST_PATH=%QT_HOST_KIT% ^
    -DNATIRU_BUILD_GALLERY=ON
if errorlevel 1 (
    echo [wasm] configure FAILED
    popd & exit /b 1
)

cmake --build "%TREE%"
if errorlevel 1 (
    echo [wasm] build FAILED
    popd & exit /b 1
)

set "OUT=%TREE%\gallery"
echo [wasm] OK - artifacts in %OUT%
echo [wasm] preview: python -m http.server 8080 -d %OUT%
popd & exit /b 0
