#!/bin/bash
# =============================================================================
# Build Wasm Workloads
#
# Compiles all Rust source files to .wasm using wasm32-wasip1 target.
# =============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="$SCRIPT_DIR/src"
OUT_DIR="$SCRIPT_DIR/bin"

# Create bin directory if it doesn't exist
mkdir -p "$OUT_DIR"

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

log_info() {
    echo -e "${GREEN}[BUILD]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check prerequisites
if ! command -v rustc &> /dev/null; then
    log_error "Rust is required. Install: curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh"
    exit 1
fi

# Ensure wasm32-wasip1 target is installed
if ! rustup target list --installed | grep -q wasm32-wasip1; then
    log_info "Installing wasm32-wasip1 target..."
    rustup target add wasm32-wasip1
fi

# Build each workload
build_workload() {
    local name=$1
    local src_file="$SRC_DIR/$name.rs"
    local out_file="$OUT_DIR/$name.wasm"
    
    if [[ ! -f "$src_file" ]]; then
        log_error "Source file not found: $src_file"
        return 1
    fi
    
    log_info "Compiling $name.rs -> $name.wasm"
    
    rustc \
        --target wasm32-wasip1 \
        --crate-type cdylib \
        -C opt-level=3 \
        -C lto=yes \
        -o "$out_file" \
        "$src_file"
    
    # Show file size
    local size=$(ls -lh "$out_file" | awk '{print $5}')
    log_info "  -> $name.wasm ($size)"
}

# Main
echo "=============================================="
echo "  Building Wasm Workloads"
echo "=============================================="
echo ""

# Build all workloads
build_workload "noop"
build_workload "simple_execution"
build_workload "hash_computation"
build_workload "string_ops"
build_workload "base64"
build_workload "fibonacci"
build_workload "memory_ops"

echo ""
echo "=============================================="
echo "  Build Complete!"
echo "=============================================="
echo ""
echo "Generated files:"
ls -lh "$OUT_DIR"/*.wasm 2>/dev/null || echo "  (no .wasm files found)"
echo ""
echo "All .wasm files are now in: $OUT_DIR"
echo "Next: python3 scripts/run_benchmark.py"
