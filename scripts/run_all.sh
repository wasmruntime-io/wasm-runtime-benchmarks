#!/bin/bash
# =============================================================================
# Quick Run All Benchmarks
#
# Convenience script to run the full benchmark suite.
# =============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

cd "$PROJECT_DIR"

echo "=============================================="
echo "  Wasm Runtime Benchmark Suite"
echo "=============================================="
echo ""

# Check if workloads are built
if [[ ! -f "workloads/noop.wasm" ]]; then
    echo "Building workloads first..."
    cd workloads && bash build.sh && cd ..
    echo ""
fi

# Run benchmarks
python3 scripts/run_benchmark.py "$@"

echo ""
echo "Done! Results: results/latest.json"
