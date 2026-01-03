# 🚀 Wasm Runtime Benchmarks

**The Most Transparent WebAssembly Runtime Benchmark Suite**

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Benchmark](https://github.com/aspect-build/wasm-benchmarks/actions/workflows/benchmark.yml/badge.svg)](https://github.com/aspect-build/wasm-benchmarks/actions)

This repository contains the official benchmark suite for [wasmruntime.com](https://wasmruntime.com). All tests are:

- **Transparent**: Open-source methodology and test cases
- **Reproducible**: Docker-based environment, anyone can run
- **Automated**: Weekly updates via GitHub Actions
- **Authoritative**: Industry-standard test workloads

## 📊 Latest Results

See the full interactive dashboard at [wasmruntime.com/benchmarks](https://wasmruntime.com/en/benchmarks)

| Runtime | Cold Start | Fibonacci(40) | Memory Ops | Peak Memory |
|---------|------------|---------------|------------|-------------|
| Wasmtime | 5.2 ms | 1,823 ms | 45 ms | 12 MB |
| Wasmer | 8.1 ms | 1,756 ms | 52 ms | 18 MB |
| WasmEdge | 6.8 ms | 1,912 ms | 48 ms | 15 MB |
| wazero | 12.3 ms | 2,104 ms | 61 ms | 8 MB |
| Wasm3 | 0.8 ms | 8,450 ms | 210 ms | 4 MB |

> ⚠️ These are placeholder values. Run `./scripts/run_all.sh` to generate real data.

## 🎯 What We Test

### Runtimes (5 Core)

| Runtime | Type | Language | Why Included |
|---------|------|----------|--------------|
| [Wasmtime](https://wasmtime.dev/) | JIT | Rust | Industry standard, Bytecode Alliance |
| [Wasmer](https://wasmer.io/) | JIT/AOT | Rust | Universal runtime, WASIX support |
| [WasmEdge](https://wasmedge.org/) | JIT/AOT | C++ | Cloud-native focus, CNCF project |
| [wazero](https://wazero.io/) | JIT | Go | Pure Go, zero dependencies |
| [Wasm3](https://github.com/aspect-build/wasm3) | Interpreter | C | Ultra-fast cold start, IoT |

### Metrics (4 Core)

| Metric | Description | Unit | Why It Matters |
|--------|-------------|------|----------------|
| **Cold Start** | Module load + instantiation | ms | Critical for Serverless/FaaS |
| **Fibonacci(40)** | CPU-intensive recursion | ms | Measures JIT/AOT peak performance |
| **Memory Ops** | 1MB read/write cycles | ms | I/O bound workload simulation |
| **Peak Memory** | Maximum RSS during execution | MB | Resource footprint |

### Workloads (3 Core)

| Workload | Type | Description |
|----------|------|-------------|
| `noop.wasm` | Minimal | Empty function, pure cold start |
| `fibonacci.wasm` | CPU-bound | Recursive Fibonacci(40) |
| `memory_ops.wasm` | Memory-bound | 1MB buffer read/write |

## 🚀 Quick Start

### Prerequisites

- Docker (recommended) OR
- Rust toolchain (`rustup`, `cargo`, `wasm32-wasi` target)
- At least one Wasm runtime installed

### Run with Docker (Recommended)

```bash
# Clone the repository
git clone https://github.com/aspect-build/wasm-benchmarks.git
cd wasm-benchmarks

# Build and run all benchmarks
docker build -t wasm-benchmarks .
docker run --rm wasm-benchmarks

# Results will be in results/latest.json
```

### Run Locally

```bash
# 1. Install runtimes (see METHODOLOGY.md for versions)
./runtimes/install.sh

# 2. Build test workloads
cd workloads && ./build.sh && cd ..

# 3. Run benchmarks
python3 scripts/run_benchmark.py

# 4. View results
cat results/latest.json
```

## 📖 Methodology

See [METHODOLOGY.md](METHODOLOGY.md) for:

- Detailed test environment specifications
- Warm-up and iteration parameters
- Statistical analysis approach
- Version pinning strategy

## 📁 Project Structure

```
wasm-benchmarks/
├── README.md                    # This file
├── METHODOLOGY.md               # Test methodology
├── LICENSE                      # MIT License
├── Dockerfile                   # Reproducible test environment
├── .github/
│   └── workflows/
│       └── benchmark.yml        # Weekly automated runs
├── runtimes/
│   ├── install.sh               # Install all runtimes
│   └── versions.json            # Pinned versions
├── workloads/
│   ├── src/                     # Rust source files
│   │   ├── fibonacci.rs
│   │   ├── memory_ops.rs
│   │   └── noop.rs
│   ├── build.sh                 # Compile to .wasm
│   └── *.wasm                   # Compiled workloads
├── scripts/
│   ├── run_benchmark.py         # Main benchmark script
│   ├── run_all.sh               # Convenience wrapper
│   └── generate_report.py       # JSON → Markdown
└── results/
    ├── latest.json              # Most recent results
    └── history/                 # Historical data
```

## 🤝 Contributing

We welcome contributions! Please:

1. Fork this repository
2. Add new workloads to `workloads/src/`
3. Add new runtimes to `runtimes/install.sh`
4. Submit a Pull Request

## 📜 License

MIT License - see [LICENSE](LICENSE)

## 🔗 Related

- [wasmruntime.com](https://wasmruntime.com) - Interactive runtime comparison
- [WebAssembly Specification](https://webassembly.org/)
- [WASI Specification](https://github.com/WebAssembly/WASI)

---

**Maintained by [WasmX](https://wasmx.com)** | Data powers [wasmruntime.com/benchmarks](https://wasmruntime.com/en/benchmarks)
