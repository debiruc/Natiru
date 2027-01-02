@echo off
setlocal EnableDelayedExpansion
pushd "%~dp0.."

REM ============================================================================
REM  build.bat - build a configured tree
REM
REM    build.bat                   build qt\build\debug (default)
REM    build.bat qt\build\release  build another tree
REM ============================================================================

set "TREE=%~1"
if "%TREE%"=="" set "TREE=qt\build\debug"

if not exist "!TREE!\CMakeCache.txt" (
    echo [build] !TREE!\ is not configured. Configure it first, e.g.:
    echo [build]   cmake -S qt -B !TREE! -G Ninja -DCMAKE_BUILD_TYPE=Debug
    echo [build]         -DCMAKE_EXPORT_COMPILE_COMMANDS=ON -DCMAKE_PREFIX_PATH=^<path-to-Qt6^>
    popd & exit /b 2
)

set "QT_ROOT=%QT_DIR%"
if not defined QT_ROOT for /f "tokens=2 delims==" %%i in ('findstr /b /c:"CMAKE_PREFIX_PATH" "!TREE!\CMakeCache.txt" 2^>nul') do set "QT_ROOT=%%i"
if defined QT_ROOT for /f "delims=;" %%j in ("!QT_ROOT!") do set "QT_ROOT=%%j"
if defined QT_ROOT set "QT_ROOT=!QT_ROOT:/=\!"
if defined QT_ROOT set "PATH=!QT_ROOT!\bin;!PATH!"

set "PF86=%ProgramFiles(x86)%"
set "VSWHERE=!PF86!\Microsoft Visual Studio\Installer\vswhere.exe"
set "VSPATH="
if exist "!VSWHERE!" for /f "usebackq delims=" %%i in (`"!VSWHERE!" -latest -products * -property installationPath 2^>nul`) do set "VSPATH=%%i"
if not defined VSPATH (
    echo [build] Visual Studio not located - cmake --build needs the MSVC environment
    popd & exit /b 2
)

echo [build] tree : !TREE!
echo [build] Qt   : !QT_ROOT!
call "!VSPATH!\VC\Auxiliary\Build\vcvars64.bat" >nul 2>&1
for /f "tokens=2 delims=:" %%c in ('chcp 2^>nul') do set "OLD_CP=%%c"
chcp 65001 >nul 2>&1
cmake --build "!TREE!" -- -k 0
set "RC=!ERRORLEVEL!"
if defined OLD_CP chcp !OLD_CP! >nul 2>&1

if !RC!==0 ( echo [build] OK ) else ( echo [build] FAILED ^(exit !RC!^) )
popd & exit /b !RC!
