# Wasm Runtime Benchmark Methodology

**Version**: 1.0.0  
**Last Updated**: 2026-01-03  
**Maintainer**: [WasmX Team](https://wasmx.com)

This document describes the methodology used for benchmarking WebAssembly runtimes. Our goal is **transparency, reproducibility, and fairness**.

---

## Table of Contents

1. [Philosophy](#philosophy)
2. [Test Environment](#test-environment)
3. [Runtime Configuration](#runtime-configuration)
4. [Test Workloads](#test-workloads)
5. [Measurement Methodology](#measurement-methodology)
6. [Statistical Analysis](#statistical-analysis)
7. [Limitations & Caveats](#limitations--caveats)
8. [Version History](#version-history)

---

## Philosophy

### Core Principles

1. **Transparency**: All test code, scripts, and configurations are open source
2. **Reproducibility**: Anyone can clone this repo and reproduce our results
3. **Fairness**: Each runtime is tested with its recommended production settings
4. **Relevance**: Test workloads represent real-world use cases
5. **Consistency**: Same hardware, same OS, same methodology for all runtimes

### What We Do NOT Do

- ❌ Cherry-pick favorable benchmarks
- ❌ Use non-default or experimental flags
- ❌ Compare debug builds vs release builds
- ❌ Test on different hardware for different runtimes

---

## Test Environment

### Hardware Specification

| Component | Specification |
|-----------|---------------|
| **CPU** | AMD EPYC 7763 (or equivalent) |
| **Cores Used** | Single-core (pinned via `taskset`) |
| **Memory** | 16 GB DDR4 |
| **Storage** | NVMe SSD |

### Software Specification

| Component | Version |
|-----------|---------|
| **OS** | Ubuntu 22.04 LTS |
| **Kernel** | 5.15.x |
| **Docker** | 24.x |
| **Rust** | 1.75+ (for compiling workloads) |
| **Python** | 3.10+ (for benchmark scripts) |

### Isolation Measures

To ensure consistent results:

```bash
# 1. Disable CPU frequency scaling
sudo cpupower frequency-set --governor performance

# 2. Pin to single core
taskset -c 0 <command>

# 3. Clear file system cache
sync && echo 3 | sudo tee /proc/sys/vm/drop_caches

# 4. Disable ASLR for memory measurements
echo 0 | sudo tee /proc/sys/kernel/randomize_va_space
```

---

## Runtime Configuration

### Version Pinning

All runtimes are pinned to specific versions for reproducibility:

```json
{
  "wasmtime": "v28.0.0",
  "wasmer": "v5.0.0",
  "wasmedge": "0.14.1",
  "wazero": "v1.8.0",
  "wasm3": "v0.5.0"
}
```

### Compilation Mode

| Runtime | Mode | Flags |
|---------|------|-------|
| Wasmtime | JIT (Cranelift) | Default production settings |
| Wasmer | JIT (Cranelift) | Default production settings |
| WasmEdge | AOT | Pre-compiled for fair comparison |
| wazero | JIT (Native) | Default settings |
| Wasm3 | Interpreter | Default settings |

### Installation Commands

```bash
# Wasmtime
curl https://wasmtime.dev/install.sh -sSf | bash

# Wasmer
curl https://get.wasmer.io -sSfL | sh

# WasmEdge
curl -sSf https://raw.githubusercontent.com/WasmEdge/WasmEdge/master/utils/install.sh | bash

# wazero
go install github.com/aspect-build/wazero/cmd/wazero@latest

# Wasm3
# Build from source or use pre-built binary
```

---

## Test Workloads

### Workload 1: Cold Start (`noop.wasm`)

**Purpose**: Measure pure module loading and instantiation time

**Implementation**:
```rust
// workloads/src/noop.rs
#[no_mangle]
pub extern "C" fn run() {}
```

**What It Measures**:
- Wasm binary parsing
- Module validation
- Instance creation
- Memory allocation

**Why It Matters**:
- Critical for Serverless/FaaS where cold starts happen frequently
- Reflects runtime initialization overhead

---

### Workload 2: Fibonacci (`fibonacci.wasm`)

**Purpose**: Measure CPU-intensive compute performance

**Implementation**:
```rust
// workloads/src/fibonacci.rs
#[no_mangle]
pub extern "C" fn fibonacci(n: i32) -> i64 {
    if n <= 1 {
        return n as i64;
    }
    fibonacci(n - 1) + fibonacci(n - 2)
}

#[no_mangle]
pub extern "C" fn run() {
    let _ = fibonacci(40);
}
```

**Why Fibonacci(40)?**
- ~1-2 seconds execution time (enough for statistical significance)
- Pure CPU workload (no I/O, no memory allocation after start)
- Tests recursive call overhead
- Well-understood baseline across all languages

**What It Measures**:
- JIT/AOT code quality
- Function call overhead
- Integer arithmetic performance

---

### Workload 3: Memory Operations (`memory_ops.wasm`)

**Purpose**: Measure memory read/write performance

**Implementation**:
```rust
// workloads/src/memory_ops.rs
const BUFFER_SIZE: usize = 1024 * 1024; // 1 MB

#[no_mangle]
pub extern "C" fn run() {
    let mut buffer = vec![0u8; BUFFER_SIZE];
    
    // Write pass
    for i in 0..BUFFER_SIZE {
        buffer[i] = (i & 0xFF) as u8;
    }
    
    // Read pass (with checksum to prevent optimization)
    let mut checksum: u64 = 0;
    for i in 0..BUFFER_SIZE {
        checksum = checksum.wrapping_add(buffer[i] as u64);
    }
    
    // Prevent dead code elimination
    if checksum == 0 {
        panic!("unexpected");
    }
}
```

**What It Measures**:
- Linear memory access speed
- Memory allocation efficiency
- Cache behavior

---

## Measurement Methodology

### Cold Start Measurement

```bash
# Measure time to load and run noop.wasm
for i in {1..100}; do
    # Clear cache
    sync && echo 3 > /proc/sys/vm/drop_caches
    
    # Measure wall-clock time
    /usr/bin/time -f "%e" wasmtime run noop.wasm 2>&1
done
```

**Process**:
1. Clear file system cache before each run
2. Run 100 iterations
3. Discard first 10 runs (warm-up)
4. Report median, P95, and mean

### Execution Performance Measurement

```python
# Pseudo-code for benchmark loop
def benchmark_execution(runtime, workload, iterations=50):
    results = []
    
    for i in range(iterations + 10):  # +10 for warm-up
        start = time.perf_counter_ns()
        run_wasm(runtime, workload)
        end = time.perf_counter_ns()
        
        if i >= 10:  # Skip warm-up
            results.append(end - start)
    
    return {
        "median_ms": statistics.median(results) / 1e6,
        "mean_ms": statistics.mean(results) / 1e6,
        "stddev_ms": statistics.stdev(results) / 1e6,
        "p95_ms": numpy.percentile(results, 95) / 1e6
    }
```

### Memory Measurement

```bash
# Use /usr/bin/time for peak RSS
/usr/bin/time -v wasmtime run workload.wasm 2>&1 | grep "Maximum resident set size"
```

---

## Statistical Analysis

### Sample Size

| Metric | Iterations | Warm-up Discarded |
|--------|------------|-------------------|
| Cold Start | 100 | 10 |
| Execution | 50 | 10 |
| Memory | 10 | 2 |

### Reported Statistics

For each metric, we report:

| Statistic | Description |
|-----------|-------------|
| **Median** | Primary metric (robust to outliers) |
| **Mean** | For reference |
| **P95** | 95th percentile (tail latency) |
| **StdDev** | Variance indicator |
| **Min/Max** | Range |

### Significance

We consider a difference **significant** if:
- The difference in medians > 2× standard deviation
- P-value < 0.05 (when applicable)

---

## Limitations & Caveats

### What These Benchmarks Show

✅ Relative performance for specific workloads  
✅ Cold start characteristics  
✅ Memory footprint  
✅ Consistent comparison on identical hardware  

### What These Benchmarks Do NOT Show

❌ Performance for your specific use case  
❌ Multi-threaded/concurrent performance  
❌ WASI I/O performance  
❌ Network/socket performance  
❌ Real-world application behavior  

### Known Biases

| Bias | Impact | Mitigation |
|------|--------|------------|
| Single-core testing | Underestimates parallel runtimes | Document clearly |
| Linux-only | May differ on Windows/macOS | Test on canonical environment |
| Synthetic workloads | May not reflect real apps | Use representative algorithms |

---

## Version History

| Version | Date | Changes |
|---------|------|---------|
| 1.0.0 | 2026-01-03 | Initial methodology |

---

## References

1. [Wasmtime Benchmarking](https://docs.wasmtime.dev/examples-rust-wasi.html)
2. [Wasmer Benchmarks](https://github.com/aspect-build/wasmer-bench)
3. [Computer Language Benchmarks Game](https://benchmarksgame-team.pages.debian.net/benchmarksgame/)
4. [How to Benchmark Code Execution Times on Intel Processors](https://www.intel.com/content/www/us/en/developer/articles/technical/how-to-benchmark-code-execution-times-on-intel-r-ia-32-and-ia-64-instruction-set-architectures.html)

---

**Questions?** Open an issue or contact us at [benchmarks@wasmx.com](mailto:benchmarks@wasmx.com)
