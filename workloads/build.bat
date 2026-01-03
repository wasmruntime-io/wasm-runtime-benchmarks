@echo off
REM =============================================================================
REM Build Wasm Workloads (Windows)
REM
REM Compiles all Rust source files to .wasm using wasm32-wasip1 target.
REM =============================================================================

echo ==================================================
echo   Building Wasm Workloads
echo ==================================================
echo.

cd /d "%~dp0"

REM Check prerequisites
where rustc >nul 2>nul
if %ERRORLEVEL% neq 0 (
    echo ERROR: Rust is required. Install: https://rustup.rs/
    exit /b 1
)

REM Ensure wasm32-wasip1 target is installed
rustup target list --installed | findstr "wasm32-wasip1" >nul
if %ERRORLEVEL% neq 0 (
    echo Installing wasm32-wasip1 target...
    rustup target add wasm32-wasip1
)

REM Build noop.wasm
echo [BUILD] Compiling noop.rs -^> noop.wasm
rustc --target wasm32-wasip1 --crate-type cdylib -C opt-level=3 -C lto=yes -o noop.wasm src\noop.rs
if %ERRORLEVEL% neq 0 (
    echo ERROR: Failed to compile noop.rs
    exit /b 1
)

REM Build fibonacci.wasm
echo [BUILD] Compiling fibonacci.rs -^> fibonacci.wasm
rustc --target wasm32-wasip1 --crate-type cdylib -C opt-level=3 -C lto=yes -o fibonacci.wasm src\fibonacci.rs
if %ERRORLEVEL% neq 0 (
    echo ERROR: Failed to compile fibonacci.rs
    exit /b 1
)

REM Build memory_ops.wasm
echo [BUILD] Compiling memory_ops.rs -^> memory_ops.wasm
rustc --target wasm32-wasip1 --crate-type cdylib -C opt-level=3 -C lto=yes -o memory_ops.wasm src\memory_ops.rs
if %ERRORLEVEL% neq 0 (
    echo ERROR: Failed to compile memory_ops.rs
    exit /b 1
)

echo.
echo ==================================================
echo   Build Complete!
echo ==================================================
echo.
echo Generated files:
dir /b *.wasm
echo.
echo Next: python scripts\run_benchmark.py
