# Shootout Benchmarks - WASI Compatible

These benchmarks have been converted from Sightglass framework to **Standard WASI (wasm32-wasip1)**.

## Changes Made

1. **Removed Sightglass Dependencies**
   - Removed `#include "sightglass.h"`
   - Removed `bench_start()` and `bench_end()` calls
   - Removed `BLACK_BOX()` calls

2. **Added Standard Timing**
   - Uses `clock_gettime(CLOCK_MONOTONIC)` for timing
   - Measures only the core algorithm execution

3. **JSON Output Format**
   - All benchmarks output: `{"benchmark":"<name>","result":<value>,"time_ms":<duration>}`
   - Single-line JSON to stdout

4. **Algorithm Logic Preserved**
   - All algorithm logic kept exactly the same
   - No optimizations or changes to the math

## Building

### Prerequisites

- WASI SDK (wasi-clang) or clang with wasm32-wasi target
- Or use Rust with wasm32-wasip1 target

### Build with WASI SDK

```bash
cd benchmarks/shootout/wasi
./build.sh
```

### Build with Rust (if converted to Rust)

```bash
cd benchmarks/shootout/<benchmark>
cargo build --target wasm32-wasip1 --release
```

## Running

```bash
# With wasmtime
wasmtime run bin/fib2.wasm

# With wasmer
wasmer run bin/fib2.wasm

# With wasmedge
wasmedge bin/fib2.wasm
```

## Output Format

All benchmarks output JSON to stdout:

```json
{"benchmark":"fib2","result":433494437,"time_ms":125.50}
```

## Benchmarks

- `ackermann` - Ackermann function (recursive)
- `fib2` - Fibonacci sequence (recursive)
- `sieve` - Sieve of Eratosthenes
- `nestedloop` - 6-level nested loops
- `ctype` - Character type operations
- `heapsort` - Heap sort algorithm
- `base64` - Base64 encoding/decoding
- ... (more to be converted)

