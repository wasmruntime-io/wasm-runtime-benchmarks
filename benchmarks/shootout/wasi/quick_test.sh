#!/bin/bash
# Quick test compilation - tests if files can compile

cd "$(dirname "$0")"
mkdir -p bin

echo "Testing compilation..."
echo ""

# Check available compilers
echo "Checking for compilers..."
if command -v wasi-clang &> /dev/null; then
    echo "  ✓ wasi-clang found"
    CC="wasi-clang"
    FLAGS="-O3"
elif command -v clang &> /dev/null; then
    echo "  ✓ clang found"
    # Test if wasm32-wasi target is available
    if clang --target=wasm32-wasi --version &> /dev/null 2>&1; then
        CC="clang"
        FLAGS="--target=wasm32-wasi -O3 -nostdlib -Wl,--no-entry -Wl,--export-dynamic"
        echo "  ✓ wasm32-wasi target available"
    else
        echo "  ⚠ clang found but wasm32-wasi target not available"
        echo ""
        echo "Options:"
        echo "  1. Install WASI SDK: https://github.com/WebAssembly/wasi-sdk/releases"
        echo "  2. Use Rust to compile (if available)"
        echo "  3. Test syntax only (no actual compilation)"
        echo ""
        read -p "Continue with syntax check only? (y/n) " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            exit 1
        fi
        # Just check syntax
        CC="clang"
        FLAGS="-fsyntax-only"
    fi
else
    echo "  ✗ No C compiler found"
    echo ""
    echo "Please install one of:"
    echo "  - WASI SDK (wasi-clang): https://github.com/WebAssembly/wasi-sdk/releases"
    echo "  - Clang with wasm32-wasi support"
    echo ""
    exit 1
fi

# Test simple file first
if [ -f "fib2.c" ]; then
    echo "Testing fib2.c..."
    echo "Command: $CC $FLAGS fib2.c"
    echo ""
    
    if $CC $FLAGS -o bin/fib2.wasm fib2.c 2>&1; then
        echo "✓ fib2.c compiled successfully"
        if [ -f "bin/fib2.wasm" ]; then
            size=$(stat -c%s bin/fib2.wasm 2>/dev/null || stat -f%z bin/fib2.wasm 2>/dev/null || echo "unknown")
            echo "  File size: $size bytes"
            
            # Try to run it if wasmtime is available
            if command -v wasmtime &> /dev/null; then
                echo ""
                echo "Testing execution..."
                wasmtime run bin/fib2.wasm 2>&1 | head -3
            fi
        fi
    else
        echo "✗ fib2.c compilation failed"
        echo ""
        echo "Common issues:"
        echo "  1. Missing WASI SDK - install from https://github.com/WebAssembly/wasi-sdk/releases"
        echo "  2. clock_gettime not available - may need newer WASI SDK"
        echo "  3. Missing system headers - check compiler installation"
        exit 1
    fi
else
    echo "✗ fib2.c not found"
    exit 1
fi

echo ""
echo "Compilation test complete!"
if [ -f "bin/fib2.wasm" ]; then
    echo "To test run: wasmtime run bin/fib2.wasm"
fi

