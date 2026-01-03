#!/usr/bin/env python3
"""
Wasm Runtime Benchmark Script

This script runs benchmarks across multiple Wasm runtimes and outputs
results in JSON format.

Usage:
    python3 run_benchmark.py [--runtimes wasmtime,wasmer] [--iterations 50]
"""

import subprocess
import time
import json
import statistics
import platform
import os
import argparse
from datetime import datetime
from pathlib import Path
from typing import Dict, List, Optional, Any

# =============================================================================
# Configuration
# =============================================================================

SCRIPT_DIR = Path(__file__).parent
PROJECT_DIR = SCRIPT_DIR.parent
WORKLOADS_DIR = PROJECT_DIR / "workloads"
RESULTS_DIR = PROJECT_DIR / "results"

# Runtime configurations
RUNTIMES = {
    "wasmtime": {
        "cmd": ["wasmtime", "run"],
        "invoke_flag": "--invoke",
    },
    "wasmer": {
        "cmd": ["wasmer", "run"],
        "invoke_flag": "--invoke",
    },
    "wasmedge": {
        "cmd": ["wasmedge"],
        "invoke_flag": None,  # WasmEdge uses different syntax
    },
    "wazero": {
        "cmd": ["wazero", "run"],
        "invoke_flag": None,
    },
    "wasm3": {
        "cmd": ["wasm3"],
        "invoke_flag": "--func",
    },
}

# Workloads to benchmark
WORKLOADS = {
    "noop": {
        "file": "noop.wasm",
        "function": "run",
        "description": "Cold start measurement",
    },
    "fibonacci": {
        "file": "fibonacci.wasm",
        "function": "run",
        "description": "CPU-intensive (Fibonacci 40)",
    },
    "memory_ops": {
        "file": "memory_ops.wasm",
        "function": "run",
        "description": "Memory operations (1MB)",
    },
}

# Default benchmark parameters
DEFAULT_ITERATIONS = 50
DEFAULT_WARMUP = 10

# =============================================================================
# Utility Functions
# =============================================================================

def is_runtime_available(runtime: str) -> bool:
    """Check if a runtime is installed and available."""
    cmd = RUNTIMES[runtime]["cmd"][0]
    try:
        subprocess.run([cmd, "--version"], capture_output=True, timeout=5)
        return True
    except (subprocess.SubprocessError, FileNotFoundError):
        return False

def get_runtime_version(runtime: str) -> str:
    """Get the version string of a runtime."""
    cmd = RUNTIMES[runtime]["cmd"][0]
    try:
        result = subprocess.run(
            [cmd, "--version"],
            capture_output=True,
            text=True,
            timeout=5
        )
        return result.stdout.strip().split('\n')[0]
    except Exception:
        return "unknown"

def get_system_info() -> Dict[str, Any]:
    """Get system information for reproducibility."""
    return {
        "os": platform.system(),
        "os_version": platform.release(),
        "cpu": platform.processor() or "unknown",
        "python_version": platform.python_version(),
        "timestamp": datetime.utcnow().isoformat() + "Z",
    }

# =============================================================================
# Benchmark Functions
# =============================================================================

def run_wasm(runtime: str, wasm_file: Path, function: str = "run") -> float:
    """
    Run a Wasm file with the specified runtime and return execution time in ms.
    """
    config = RUNTIMES[runtime]
    cmd = config["cmd"].copy()
    
    # Add invoke flag if needed
    if config["invoke_flag"]:
        cmd.extend([config["invoke_flag"], function])
    
    cmd.append(str(wasm_file))
    
    start = time.perf_counter_ns()
    try:
        result = subprocess.run(
            cmd,
            capture_output=True,
            timeout=60,
        )
        end = time.perf_counter_ns()
        
        if result.returncode != 0:
            print(f"  Warning: {runtime} returned non-zero exit code")
            print(f"  stderr: {result.stderr.decode()[:200]}")
            return -1.0
            
        return (end - start) / 1e6  # Convert to milliseconds
        
    except subprocess.TimeoutExpired:
        print(f"  Warning: {runtime} timed out")
        return -1.0
    except Exception as e:
        print(f"  Warning: {runtime} failed: {e}")
        return -1.0

def benchmark_workload(
    runtime: str,
    workload: str,
    iterations: int = DEFAULT_ITERATIONS,
    warmup: int = DEFAULT_WARMUP,
) -> Dict[str, Any]:
    """
    Benchmark a single workload on a single runtime.
    
    Returns statistics including median, mean, p95, stddev.
    """
    wasm_file = WORKLOADS_DIR / WORKLOADS[workload]["file"]
    function = WORKLOADS[workload]["function"]
    
    if not wasm_file.exists():
        return {"error": f"Workload file not found: {wasm_file}"}
    
    results = []
    total_runs = iterations + warmup
    
    print(f"    Running {total_runs} iterations ({warmup} warmup)...")
    
    for i in range(total_runs):
        elapsed = run_wasm(runtime, wasm_file, function)
        
        if elapsed < 0:
            return {"error": "Execution failed"}
        
        # Skip warmup iterations
        if i >= warmup:
            results.append(elapsed)
        
        # Progress indicator
        if (i + 1) % 10 == 0:
            print(f"      {i + 1}/{total_runs} completed")
    
    if not results:
        return {"error": "No valid results"}
    
    # Calculate statistics
    return {
        "iterations": iterations,
        "warmup": warmup,
        "median_ms": round(statistics.median(results), 2),
        "mean_ms": round(statistics.mean(results), 2),
        "stddev_ms": round(statistics.stdev(results) if len(results) > 1 else 0, 2),
        "min_ms": round(min(results), 2),
        "max_ms": round(max(results), 2),
        "p95_ms": round(sorted(results)[int(len(results) * 0.95)], 2),
    }

def benchmark_runtime(
    runtime: str,
    workloads: List[str],
    iterations: int = DEFAULT_ITERATIONS,
) -> Dict[str, Any]:
    """
    Benchmark all workloads on a single runtime.
    """
    print(f"\n  Benchmarking {runtime}...")
    
    if not is_runtime_available(runtime):
        print(f"    Skipping (not installed)")
        return {"error": "Runtime not available"}
    
    version = get_runtime_version(runtime)
    print(f"    Version: {version}")
    
    results = {
        "version": version,
        "workloads": {},
    }
    
    for workload in workloads:
        print(f"    Workload: {workload}")
        results["workloads"][workload] = benchmark_workload(
            runtime, workload, iterations
        )
    
    return results

# =============================================================================
# Main
# =============================================================================

def main():
    parser = argparse.ArgumentParser(description="Wasm Runtime Benchmark Suite")
    parser.add_argument(
        "--runtimes",
        type=str,
        default=",".join(RUNTIMES.keys()),
        help="Comma-separated list of runtimes to benchmark",
    )
    parser.add_argument(
        "--workloads",
        type=str,
        default=",".join(WORKLOADS.keys()),
        help="Comma-separated list of workloads to run",
    )
    parser.add_argument(
        "--iterations",
        type=int,
        default=DEFAULT_ITERATIONS,
        help=f"Number of iterations per benchmark (default: {DEFAULT_ITERATIONS})",
    )
    parser.add_argument(
        "--output",
        type=str,
        default=str(RESULTS_DIR / "latest.json"),
        help="Output file path",
    )
    
    args = parser.parse_args()
    
    runtimes_to_test = [r.strip() for r in args.runtimes.split(",")]
    workloads_to_test = [w.strip() for w in args.workloads.split(",")]
    
    print("=" * 60)
    print("  Wasm Runtime Benchmark Suite")
    print("=" * 60)
    print(f"\n  Runtimes: {', '.join(runtimes_to_test)}")
    print(f"  Workloads: {', '.join(workloads_to_test)}")
    print(f"  Iterations: {args.iterations}")
    print(f"  Output: {args.output}")
    
    # Check workload files exist
    missing_workloads = []
    for workload in workloads_to_test:
        wasm_file = WORKLOADS_DIR / WORKLOADS[workload]["file"]
        if not wasm_file.exists():
            missing_workloads.append(workload)
    
    if missing_workloads:
        print(f"\n  Error: Missing workload files: {missing_workloads}")
        print(f"  Run: cd workloads && ./build.sh")
        return 1
    
    # Run benchmarks
    results = {
        "version": "1.0.0",
        "environment": get_system_info(),
        "parameters": {
            "iterations": args.iterations,
            "warmup": DEFAULT_WARMUP,
        },
        "runtimes": {},
    }
    
    for runtime in runtimes_to_test:
        if runtime not in RUNTIMES:
            print(f"\n  Unknown runtime: {runtime}")
            continue
        
        results["runtimes"][runtime] = benchmark_runtime(
            runtime, workloads_to_test, args.iterations
        )
    
    # Save results
    RESULTS_DIR.mkdir(exist_ok=True)
    output_path = Path(args.output)
    
    with open(output_path, "w") as f:
        json.dump(results, f, indent=2)
    
    print("\n" + "=" * 60)
    print("  Benchmark Complete!")
    print("=" * 60)
    print(f"\n  Results saved to: {output_path}")
    
    # Print summary
    print("\n  Summary (median execution time in ms):")
    print("  " + "-" * 50)
    
    header = "  Runtime".ljust(15)
    for workload in workloads_to_test:
        header += workload.ljust(15)
    print(header)
    print("  " + "-" * 50)
    
    for runtime, data in results["runtimes"].items():
        if "error" in data:
            continue
        row = f"  {runtime}".ljust(15)
        for workload in workloads_to_test:
            if workload in data.get("workloads", {}):
                wl_data = data["workloads"][workload]
                if "median_ms" in wl_data:
                    row += f"{wl_data['median_ms']:.1f}".ljust(15)
                else:
                    row += "ERROR".ljust(15)
            else:
                row += "-".ljust(15)
        print(row)
    
    return 0

if __name__ == "__main__":
    exit(main())
