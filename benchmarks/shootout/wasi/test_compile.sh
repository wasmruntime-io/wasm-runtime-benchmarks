#!/bin/bash
# Test compilation of WASI benchmarks
# Tests with available compilers (wasi-clang, clang, or rustc)

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WASI_DIR="$SCRIPT_DIR"
BIN_DIR="$SCRIPT_DIR/bin"

mkdir -p "$BIN_DIR"

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info() {
    echo -e "${GREEN}[TEST]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

# Detect compiler
CC=""
CC_FLAGS=""

if command -v wasi-clang &> /dev/null; then
    CC="wasi-clang"
    CC_FLAGS="-O3"
    log_info "Using wasi-clang"
elif command -v clang &> /dev/null; then
    # Check if clang supports wasm32-wasi
    if clang --target=wasm32-wasi --version &> /dev/null; then
        CC="clang"
        CC_FLAGS="--target=wasm32-wasi -O3"
        log_info "Using clang with wasm32-wasi target"
    else
        log_warn "clang found but wasm32-wasi target not available"
        log_warn "Trying standard compilation (may not work)"
        CC="clang"
        CC_FLAGS="-O3"
    fi
else
    log_error "No suitable C compiler found"
    log_error "Install WASI SDK: https://github.com/WebAssembly/wasi-sdk"
    exit 1
fi

log_info "Testing compilation of WASI benchmarks..."
echo ""

# Test files to compile (start with simple ones)
TEST_FILES=("fib2.c" "ackermann.c" "sieve.c" "nestedloop.c")

SUCCESS=0
FAILED=0

for c_file in "${TEST_FILES[@]}"; do
    if [ ! -f "$WASI_DIR/$c_file" ]; then
        log_warn "File not found: $c_file"
        continue
    fi
    
    name=$(basename "$c_file" .c)
    wasm_file="$BIN_DIR/${name}.wasm"
    
    echo -n "Compiling $name... "
    
    if $CC $CC_FLAGS -o "$wasm_file" "$WASI_DIR/$c_file" 2>&1; then
        echo -e "${GREEN}✓${NC}"
        SUCCESS=$((SUCCESS + 1))
        
        # Check if file was created and is valid
        if [ -f "$wasm_file" ]; then
            size=$(stat -f%z "$wasm_file" 2>/dev/null || stat -c%s "$wasm_file" 2>/dev/null || echo "0")
            echo "  Size: $size bytes"
        fi
    else
        echo -e "${RED}✗${NC}"
        FAILED=$((FAILED + 1))
    fi
done

echo ""
echo "=========================================="
echo "Compilation Test Results"
echo "=========================================="
echo -e "${GREEN}Success: $SUCCESS${NC}"
echo -e "${RED}Failed: $FAILED${NC}"
echo ""

if [ $SUCCESS -gt 0 ]; then
    log_info "Successfully compiled files are in: $BIN_DIR"
    ls -lh "$BIN_DIR"/*.wasm 2>/dev/null || echo "No .wasm files found"
fi

if [ $FAILED -gt 0 ]; then
    log_error "Some files failed to compile"
    log_error "Check compiler output above for details"
    exit 1
fi

exit 0

