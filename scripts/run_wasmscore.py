#!/usr/bin/env python3
"""
Wasm-Score Integration Script

This script runs wasm-score benchmarks using CLI calls to runtimes.
It extracts .wasm files from wasm-score submodule and runs them.

Usage:
    python3 run_wasmscore.py [--runtimes wasmtime,wasmer] [--suites core-wasmscore]
"""

import subprocess
import time
import json
import statistics
from pathlib import Path
from typing import Dict, List, Optional, Any
import argparse
from datetime import datetime

# Import shared utilities
import sys
sys.path.insert(0, str(Path(__file__).parent))
from run_benchmark import (
    RUNTIMES, 
    get_runtime_version, 
    is_runtime_available,
    get_system_info,
    RESULTS_DIR,
    PROJECT_DIR
)

# Import run_wasm function (returns tuple)
from run_benchmark import run_wasm as run_wasm_original

def run_wasm(runtime: str, wasm_file: Path, function: str = "run", measure_memory: bool = False):
    """Wrapper that calls the original run_wasm function."""
    return run_wasm_original(runtime, wasm_file, function, measure_memory)

# =============================================================================
# Configuration
# =============================================================================

WASMSCORE_DIR = PROJECT_DIR / "wasm-score"
WASMSCORE_BENCHMARKS_DIR = WASMSCORE_DIR / "benchmarks"

# wasm-score test suites (core ones for MVP)
WASMSCORE_SUITES = {
    "core-wasmscore": [
        "ackermann",
        "ctype", 
        "fibonacci"
    ],
    "crypto-wasmscore": [
        "base64",
        "ed25519",
        "seqhash"
    ],
}

# Mapping from wasm-score benchmark names to .wasm file paths
WASMSCORE_BENCHMARKS = {
    "ackermann": "shootout/shootout-ackermann.wasm",
    "ctype": "shootout/shootout-ctype.wasm",
    "fibonacci": "shootout/shootout-fib2.wasm",
    "base64": "shootout/shootout-base64.wasm",
    "ed25519": "shootout/shootout-ed25519.wasm",
    "seqhash": "shootout/shootout-seqhash.wasm",
}

# =============================================================================
# Utility Functions
# =============================================================================

def check_wasmscore_submodule() -> bool:
    """Check if wasm-score submodule is initialized."""
    if not WASMSCORE_DIR.exists():
        return False
    
    # Check if it's a proper git submodule (has .git file or is a directory)
    git_file = WASMSCORE_DIR / ".git"
    if not git_file.exists() and not (WASMSCORE_DIR / ".git").is_file():
        return False
    
    return True

def get_wasm_file_path(benchmark: str) -> Optional[Path]:
    """Get the path to a wasm-score benchmark .wasm file."""
    if benchmark not in WASMSCORE_BENCHMARKS:
        return None
    
    wasm_path = WASMSCORE_BENCHMARKS_DIR / WASMSCORE_BENCHMARKS[benchmark]
    if wasm_path.exists():
        return wasm_path
    return None

def run_wasmscore_benchmark(
    runtime: str,
    benchmark: str,
    iterations: int = 50,
    warmup: int = 10,
) -> Dict[str, Any]:
    """Run a single wasm-score benchmark."""
    wasm_file = get_wasm_file_path(benchmark)
    
    if not wasm_file:
        return {"error": f"Benchmark file not found: {benchmark}"}
    
    if not wasm_file.exists():
        return {"error": f"Wasm file does not exist: {wasm_file}"}
    
    results = []
    total_runs = iterations + warmup
    
    print(f"    Running {total_runs} iterations ({warmup} warmup)...")
    
    for i in range(total_runs):
        # run_wasm returns (elapsed_ms, peak_memory_mb)
        elapsed, _ = run_wasm(runtime, wasm_file, "run", measure_memory=False)
        
        if elapsed < 0:
            if i >= warmup:
                return {"error": "Execution failed"}
            continue
        
        if i >= warmup:
            results.append(elapsed)
        
        if (i + 1) % 10 == 0:
            print(f"      {i + 1}/{total_runs} completed")
    
    if not results:
        return {"error": "No valid results"}
    
    return {
        "source": "wasm-score",
        "iterations": iterations,
        "warmup": warmup,
        "median_ms": round(statistics.median(results), 2),
        "mean_ms": round(statistics.mean(results), 2),
        "stddev_ms": round(statistics.stdev(results) if len(results) > 1 else 0, 2),
        "min_ms": round(min(results), 2),
        "max_ms": round(max(results), 2),
        "p95_ms": round(sorted(results)[int(len(results) * 0.95)], 2),
    }

def run_wasmscore_suite(
    runtime: str,
    suite: str,
    iterations: int = 50,
) -> Dict[str, Any]:
    """Run all benchmarks in a wasm-score suite."""
    if suite not in WASMSCORE_SUITES:
        return {"error": f"Unknown suite: {suite}"}
    
    benchmarks = WASMSCORE_SUITES[suite]
    results = {
        "suite": suite,
        "source": "wasm-score",
        "benchmarks": {},
    }
    
    for benchmark in benchmarks:
        print(f"    Benchmark: {benchmark}")
        benchmark_result = run_wasmscore_benchmark(
            runtime, benchmark, iterations
        )
        results["benchmarks"][benchmark] = benchmark_result
    
    return results

# =============================================================================
# Main
# =============================================================================

def main():
    parser = argparse.ArgumentParser(description="Run wasm-score benchmarks")
    parser.add_argument(
        "--runtimes",
        type=str,
        default=",".join(RUNTIMES.keys()),
        help="Comma-separated list of runtimes",
    )
    parser.add_argument(
        "--suites",
        type=str,
        default=",".join(WASMSCORE_SUITES.keys()),
        help="Comma-separated list of suites to run",
    )
    parser.add_argument(
        "--iterations",
        type=int,
        default=50,
        help="Number of iterations per benchmark",
    )
    parser.add_argument(
        "--output",
        type=str,
        default=str(RESULTS_DIR / "wasmscore_results.json"),
        help="Output file path",
    )
    
    args = parser.parse_args()
    
    # Check wasm-score submodule
    if not check_wasmscore_submodule():
        print("❌ Error: wasm-score submodule not found!")
        print("   Initialize it with: git submodule update --init --recursive")
        return 1
    
    print("=" * 60)
    print("  Wasm-Score Integration")
    print("=" * 60)
    print(f"\n  Runtimes: {args.runtimes}")
    print(f"  Suites: {args.suites}")
    print(f"  Iterations: {args.iterations}")
    
    runtimes_to_test = [r.strip() for r in args.runtimes.split(",")]
    suites_to_test = [s.strip() for s in args.suites.split(",")]
    
    results = {
        "version": "1.0.0",
        "source": "wasm-score",
        "environment": get_system_info(),
        "parameters": {
            "iterations": args.iterations,
            "warmup": 10,
        },
        "runtimes": {},
    }
    
    for runtime in runtimes_to_test:
        if runtime not in RUNTIMES:
            print(f"\n  ⚠️  Unknown runtime: {runtime}")
            continue
        
        if not is_runtime_available(runtime):
            print(f"\n  ⚠️  Runtime not available: {runtime}")
            continue
        
        print(f"\n  Benchmarking {runtime}...")
        version = get_runtime_version(runtime)
        print(f"    Version: {version}")
        
        runtime_results = {
            "version": version,
            "suites": {},
        }
        
        for suite in suites_to_test:
            print(f"    Suite: {suite}")
            suite_result = run_wasmscore_suite(runtime, suite, args.iterations)
            runtime_results["suites"][suite] = suite_result
        
        results["runtimes"][runtime] = runtime_results
    
    # Save results
    RESULTS_DIR.mkdir(exist_ok=True)
    output_path = Path(args.output)
    
    with open(output_path, "w") as f:
        json.dump(results, f, indent=2)
    
    print("\n" + "=" * 60)
    print("  Wasm-Score Benchmark Complete!")
    print("=" * 60)
    print(f"\n  Results saved to: {output_path}")
    
    return 0

if __name__ == "__main__":
    exit(main())

