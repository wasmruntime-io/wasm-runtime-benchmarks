#!/bin/bash
# Build script for WASI-compatible shootout benchmarks
# Compiles C files to wasm32-wasip1 target

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WASI_DIR="$SCRIPT_DIR"
BIN_DIR="$SCRIPT_DIR/bin"

mkdir -p "$BIN_DIR"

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

# Check for WASI SDK or clang with wasm32-wasi target
if command -v wasi-clang &> /dev/null; then
    CC="wasi-clang"
elif command -v clang &> /dev/null && clang --version | grep -q "wasm32"; then
    CC="clang --target=wasm32-wasi"
else
    log_error "wasi-clang or clang with wasm32-wasi target not found"
    log_error "Install WASI SDK: https://github.com/WebAssembly/wasi-sdk"
    exit 1
fi

log_info "Building WASI-compatible shootout benchmarks..."

# Build each C file
for c_file in "$WASI_DIR"/*.c; do
    if [ ! -f "$c_file" ]; then
        continue
    fi
    
    name=$(basename "$c_file" .c)
    wasm_file="$BIN_DIR/${name}.wasm"
    
    log_info "Compiling $name..."
    
    if $CC -O3 -o "$wasm_file" "$c_file" 2>&1; then
        log_info "  ✓ $name.wasm"
    else
        log_error "  ✗ Failed to compile $name"
    fi
done

echo ""
log_info "Build complete! Output: $BIN_DIR"
ls -lh "$BIN_DIR"/*.wasm 2>/dev/null || echo "No .wasm files generated"

