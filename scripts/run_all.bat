@echo off
REM =============================================================================
REM Run All Benchmarks (Windows)
REM =============================================================================

echo ==================================================
echo   Wasm Runtime Benchmark Suite
echo ==================================================
echo.

cd /d "%~dp0\.."

REM Check if workloads are built
if not exist "workloads\noop.wasm" (
    echo Building workloads first...
    cd workloads
    call build.bat
    cd ..
    echo.
)

REM Run benchmarks
python scripts\run_benchmark.py %*

echo.
echo Done! Results: results\latest.json
