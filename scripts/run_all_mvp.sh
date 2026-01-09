#!/bin/bash
# MVP Runner Script
# Runs both custom-suite and wasm-score benchmarks, then aggregates results
#
# Usage:
#   ./run_all_mvp.sh [--memory]  # Enable memory measurement (slower but more complete)

set -e

SCRIPT_DIR="$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
RESULTS_DIR="$PROJECT_DIR/results"

# Parse arguments
MEASURE_MEMORY=""
if [[ "$1" == "--memory" ]]; then
    MEASURE_MEMORY="--memory"
    echo "ℹ️  Memory measurement enabled (this will make benchmarks slower)"
fi

echo "============================================================"
echo "  Wasm Runtime Benchmarks - MVP Runner"
echo "============================================================"
echo ""

# Step 1: Check if wasm-score submodule is initialized
if [ ! -d "$PROJECT_DIR/wasm-score/benchmarks" ]; then
    echo "⚠️  wasm-score submodule not found. Initializing..."
    cd "$PROJECT_DIR"
    git submodule update --init --recursive wasm-score || {
        echo "❌ Failed to initialize wasm-score submodule"
        echo "   You can skip wasm-score by running only custom-suite:"
        echo "   python3 scripts/run_benchmark.py --compare"
        exit 1
    }
fi

# Step 2: Run custom-suite benchmarks
echo "📊 Step 1: Running custom-suite benchmarks..."
echo ""
python3 "$SCRIPT_DIR/run_benchmark.py" \
    --runtimes wasmtime,wasmer,wasmedge,wazero,wasm3 \
    --compare \
    $MEASURE_MEMORY \
    --output "$RESULTS_DIR/custom_suite_results.json"

if [ $? -ne 0 ]; then
    echo "❌ Custom-suite benchmarks failed"
    exit 1
fi

echo ""
echo "✅ Custom-suite benchmarks completed"
echo ""

# Step 3: Run wasm-score benchmarks (optional, may fail if submodule not available)
echo "📊 Step 2: Running wasm-score benchmarks..."
echo ""

if python3 "$SCRIPT_DIR/run_wasmscore.py" \
    --runtimes wasmtime,wasmer,wasmedge \
    --suites core-wasmscore \
    --output "$RESULTS_DIR/wasmscore_results.json" 2>/dev/null; then
    echo ""
    echo "✅ Wasm-score benchmarks completed"
    echo ""
    
    # Step 4: Aggregate results
    echo "📊 Step 3: Aggregating results..."
    echo ""
    python3 "$SCRIPT_DIR/aggregate.py" \
        --custom "$RESULTS_DIR/custom_suite_results.json" \
        --wasmscore "$RESULTS_DIR/wasmscore_results.json" \
        --output "$RESULTS_DIR/aggregated.json" \
        --comparison "$RESULTS_DIR/comparison.json"
else
    echo "⚠️  Wasm-score benchmarks skipped (submodule not available or failed)"
    echo ""
    echo "📊 Step 3: Using custom-suite results only..."
    echo ""
    cp "$RESULTS_DIR/custom_suite_results.json" "$RESULTS_DIR/aggregated.json"
fi

echo ""
echo "============================================================"
echo "  MVP Benchmark Complete!"
echo "============================================================"
echo ""
echo "📁 Results:"
echo "   - Custom Suite: $RESULTS_DIR/custom_suite_results.json"
if [ -f "$RESULTS_DIR/wasmscore_results.json" ]; then
    echo "   - Wasm-Score:  $RESULTS_DIR/wasmscore_results.json"
fi
echo "   - Aggregated:   $RESULTS_DIR/aggregated.json"
if [ -f "$RESULTS_DIR/comparison.json" ]; then
    echo "   - Comparison:  $RESULTS_DIR/comparison.json"
fi
echo ""

