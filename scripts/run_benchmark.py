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
import psutil
import shutil
from datetime import datetime
from pathlib import Path
from typing import Dict, List, Optional, Any, Tuple

# =============================================================================
# Configuration
# =============================================================================

SCRIPT_DIR = Path(__file__).parent
PROJECT_DIR = SCRIPT_DIR.parent
WORKLOADS_DIR = PROJECT_DIR / "workloads"
WORKLOADS_BIN_DIR = WORKLOADS_DIR / "bin"  # Compiled .wasm files
RESULTS_DIR = PROJECT_DIR / "results"
RESULTS_RAW_DIR = RESULTS_DIR / "raw"  # Raw benchmark data
RUNTIMES_DIR = PROJECT_DIR / "runtimes"  # Downloaded runtime binaries

# Runtime configurations
RUNTIMES = {
    "wasmtime": {
        "cmd": ["wasmtime", "run"],
        "invoke_flag": "--invoke",
        "binary_name": "wasmtime",
        "subdir": None,  # Binary is directly in the versioned directory
    },
    "wasmer": {
        "cmd": ["wasmer", "run"],
        "invoke_flag": "--invoke",
        "binary_name": "wasmer",
        "subdir": "bin",  # Binary is in bin/ subdirectory
    },
    "wasmedge": {
        "cmd": ["wasmedge", "--reactor"],
        "invoke_flag": None,  # WasmEdge uses --reactor <wasm_file> <function_name>
        "binary_name": "wasmedge",
        "subdir": "bin",
    },
    "wazero": {
        "cmd": ["wazero", "run"],
        "invoke_flag": None,
        "binary_name": "wazero",
        "subdir": None,
    },
    "wasm3": {
        "cmd": ["wasm3"],
        "invoke_flag": "--func",
        "binary_name": "wasm3",
        "subdir": None,
    },
    "wamr": {
        "cmd": ["iwasm"],
        "invoke_flag": "--invoke",
        "binary_name": "iwasm",
        "subdir": None,  # May be in bin/ or root
    },
    "wasmi": {
        "cmd": ["wasmi"],
        "invoke_flag": "--invoke",
        "binary_name": "wasmi",
        "subdir": None,
    },
}

# Workloads to benchmark
WORKLOADS = {
    "noop": {
        "file": "noop.wasm",
        "function": "run",
        "description": "Cold start measurement",
    },
    "simple_execution": {
        "file": "simple_execution.wasm",
        "function": "run",
        "description": "Lightweight steady-state execution (~10ms)",
    },
    "hash_computation": {
        "file": "hash_computation.wasm",
        "function": "run",
        "description": "Cryptographic hash computation (1MB)",
    },
    "string_ops": {
        "file": "string_ops.wasm",
        "function": "run",
        "description": "String manipulation operations",
    },
    "base64": {
        "file": "base64.wasm",
        "function": "run",
        "description": "Base64 encoding/decoding (64KB)",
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

def find_runtime_binary(runtime: str) -> Optional[str]:
    """
    Find the runtime binary path.
    Priority: 1) System PATH (local installation), 2) Downloaded version in runtimes/
    """
    if runtime not in RUNTIMES:
        return None
    
    config = RUNTIMES[runtime]
    binary_name = config["binary_name"]
    subdir = config.get("subdir")
    
    # First, try to find in system PATH (prefer local installation)
    system_binary = shutil.which(binary_name)
    if system_binary:
        # Verify it's actually executable
        try:
            result = subprocess.run([system_binary, "--version"], capture_output=True, timeout=5)
            if result.returncode == 0:
                return system_binary
        except (subprocess.SubprocessError, FileNotFoundError):
            pass
    
    # Fallback to downloaded version in runtimes/
    if RUNTIMES_DIR.exists():
        # Look for versioned directories (e.g., wasmtime-v21.0.1, wasmer-v5.0.0, wamr-WAMR-1.2.2)
        patterns = [f"{runtime}-v*", f"{runtime}-*"]
        for pattern in patterns:
            for version_dir in RUNTIMES_DIR.glob(pattern):
                # Try subdir first if specified
                if subdir:
                    binary_path = version_dir / subdir / binary_name
                    if binary_path.exists() and binary_path.is_file():
                        return str(binary_path)
                
                # Try root directory
                binary_path = version_dir / binary_name
                if binary_path.exists() and binary_path.is_file():
                    return str(binary_path)
                
                # For WAMR, also check bin/ directory even if subdir is None
                if runtime == "wamr":
                    binary_path = version_dir / "bin" / binary_name
                    if binary_path.exists() and binary_path.is_file():
                        return str(binary_path)
    
    # Last resort: return binary name (might work if in PATH)
    return binary_name

def is_runtime_available(runtime: str) -> bool:
    """Check if a runtime is installed and available."""
    binary_path = find_runtime_binary(runtime)
    if not binary_path:
        return False
    
    try:
        subprocess.run([binary_path, "--version"], capture_output=True, timeout=5)
        return True
    except (subprocess.SubprocessError, FileNotFoundError):
        return False

def get_runtime_version(runtime: str) -> str:
    """Get the version string of a runtime."""
    binary_path = find_runtime_binary(runtime)
    if not binary_path:
        return "unknown"
    
    try:
        result = subprocess.run(
            [binary_path, "--version"],
            capture_output=True,
            text=True,
            timeout=5
        )
        version_str = result.stdout.strip().split('\n')[0]
        # If using downloaded version, try to extract version from directory name
        if binary_path.startswith(str(RUNTIMES_DIR)):
            # Extract version from path like runtimes/wasmtime-v21.0.1/wasmtime
            import re
            match = re.search(rf'{runtime}-(v?[\d.]+)', binary_path)
            if match:
                return f"{version_str} (from {match.group(1)})"
        return version_str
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

def run_wasm(runtime: str, wasm_file: Path, function: str = "run", measure_memory: bool = False) -> Tuple[float, Optional[float]]:
    """
    Run a Wasm file with the specified runtime and return execution time in ms.
    
    Returns:
        Tuple of (execution_time_ms, peak_memory_mb) or (-1.0, None) on error
    """
    config = RUNTIMES[runtime]
    binary_path = find_runtime_binary(runtime)
    if not binary_path:
        return -1.0, None
    
    # Build command: [binary_path, ...rest of cmd args]
    cmd = [binary_path] + config["cmd"][1:]  # Skip the binary name, use actual path
    
    # Special handling for WasmEdge (uses --reactor <wasm_file> <function_name>)
    if runtime == "wasmedge":
        cmd.append(str(wasm_file))
        cmd.append(function)
    else:
        # Add invoke flag if needed
        if config["invoke_flag"]:
            cmd.extend([config["invoke_flag"], function])
        cmd.append(str(wasm_file))
    
    start = time.perf_counter_ns()
    peak_memory_mb = None
    
    try:
        if measure_memory:
            # Use psutil to measure memory
            process = subprocess.Popen(
                cmd,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
            )
            
            peak_memory = 0
            try:
                proc = psutil.Process(process.pid)
                while process.poll() is None:
                    try:
                        mem_info = proc.memory_info()
                        peak_memory = max(peak_memory, mem_info.rss)
                        time.sleep(0.001)  # Check every 1ms
                    except (psutil.NoSuchProcess, psutil.AccessDenied):
                        break
                
                process.wait(timeout=60)
                peak_memory_mb = peak_memory / (1024 * 1024)  # Convert to MB
            except psutil.NoSuchProcess:
                pass
            
            result = process
        else:
            result = subprocess.run(
                cmd,
                capture_output=True,
                timeout=60,
            )
        
        end = time.perf_counter_ns()
        
        if result.returncode != 0:
            stderr_msg = result.stderr.decode()[:200] if hasattr(result, 'stderr') else ""
            print(f"  Warning: {runtime} returned non-zero exit code")
            if stderr_msg:
                print(f"  stderr: {stderr_msg}")
            return (-1.0, None)
            
        execution_time_ms = (end - start) / 1e6  # Convert to milliseconds
        return (execution_time_ms, peak_memory_mb)
        
    except subprocess.TimeoutExpired:
        print(f"  Warning: {runtime} timed out")
        return (-1.0, None)
    except FileNotFoundError:
        print(f"  Error: {runtime} not found. Is it installed?")
        return (-1.0, None)
    except Exception as e:
        print(f"  Warning: {runtime} failed: {e}")
        return (-1.0, None)

def benchmark_workload(
    runtime: str,
    workload: str,
    iterations: int = DEFAULT_ITERATIONS,
    warmup: int = DEFAULT_WARMUP,
    measure_memory: bool = False,
) -> Dict[str, Any]:
    """
    Benchmark a single workload on a single runtime.
    
    Returns statistics including median, mean, p95, stddev, and optionally peak memory.
    """
    # Try bin/ directory first, fallback to workloads/ for backward compatibility
    wasm_file = WORKLOADS_BIN_DIR / WORKLOADS[workload]["file"]
    if not wasm_file.exists():
        wasm_file = WORKLOADS_DIR / WORKLOADS[workload]["file"]
    function = WORKLOADS[workload]["function"]
    
    if not wasm_file.exists():
        return {"error": f"Workload file not found: {wasm_file}"}
    
    results = []
    memory_results = []
    total_runs = iterations + warmup
    
    print(f"    Running {total_runs} iterations ({warmup} warmup)...")
    
    for i in range(total_runs):
        # Only measure memory on the first non-warmup iteration to save time
        should_measure_mem = measure_memory and (i == warmup)
        elapsed, peak_memory = run_wasm(runtime, wasm_file, function, should_measure_mem)
        
        if elapsed < 0:
            if i >= warmup:  # Only fail if it's not a warmup iteration
                return {"error": "Execution failed"}
            continue  # Skip failed warmup iterations
        
        # Skip warmup iterations
        if i >= warmup:
            results.append(elapsed)
            if peak_memory is not None:
                memory_results.append(peak_memory)
        
        # Progress indicator
        if (i + 1) % 10 == 0:
            print(f"      {i + 1}/{total_runs} completed")
    
    if not results:
        return {"error": "No valid results"}
    
    # Calculate statistics
    sorted_results = sorted(results)
    stats = {
        "iterations": iterations,
        "warmup": warmup,
        "median_ms": round(statistics.median(results), 2),
        "mean_ms": round(statistics.mean(results), 2),
        "stddev_ms": round(statistics.stdev(results) if len(results) > 1 else 0, 2),
        "min_ms": round(min(results), 2),
        "max_ms": round(max(results), 2),
        "p95_ms": round(sorted_results[int(len(sorted_results) * 0.95)], 2),
        "p99_ms": round(sorted_results[int(len(sorted_results) * 0.99)], 2),
    }
    
    # Add memory statistics if measured
    if memory_results:
        stats["peak_memory_mb"] = round(statistics.median(memory_results), 2)
        stats["peak_memory_min_mb"] = round(min(memory_results), 2)
        stats["peak_memory_max_mb"] = round(max(memory_results), 2)
    
    return stats

def benchmark_runtime(
    runtime: str,
    workloads: List[str],
    iterations: int = DEFAULT_ITERATIONS,
    measure_memory: bool = False,
) -> Dict[str, Any]:
    """
    Benchmark all workloads on a single runtime.
    """
    print(f"\n  Benchmarking {runtime}...")
    
    if not is_runtime_available(runtime):
        print(f"    ⚠️  Skipping (not installed)")
        print(f"    💡 Install with: ./runtimes/install.sh")
        return {"error": "Runtime not available"}
    
    version = get_runtime_version(runtime)
    print(f"    Version: {version}")
    
    results = {
        "version": version,
        "workloads": {},
    }
    
    for workload in workloads:
        print(f"    Workload: {workload}")
        workload_result = benchmark_workload(
            runtime, workload, iterations, measure_memory=measure_memory
        )
        
        if "error" in workload_result:
            print(f"      ❌ Error: {workload_result['error']}")
        else:
            print(f"      ✅ Median: {workload_result['median_ms']} ms")
            if "peak_memory_mb" in workload_result:
                print(f"      📊 Peak Memory: {workload_result['peak_memory_mb']} MB")
        
        results["workloads"][workload] = workload_result
    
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
    parser.add_argument(
        "--memory",
        action="store_true",
        help="Measure peak memory usage (slower, but provides memory metrics)",
    )
    parser.add_argument(
        "--compare",
        action="store_true",
        help="Generate comparison report after benchmarking",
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
    
    # Check workload files exist (try bin/ first, then workloads/)
    missing_workloads = []
    for workload in workloads_to_test:
        wasm_file = WORKLOADS_BIN_DIR / WORKLOADS[workload]["file"]
        if not wasm_file.exists():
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
            runtime, workloads_to_test, args.iterations, measure_memory=args.memory
        )
    
    # Save results
    RESULTS_DIR.mkdir(exist_ok=True)
    RESULTS_RAW_DIR.mkdir(exist_ok=True)
    output_path = Path(args.output)
    
    # Save main results
    with open(output_path, "w") as f:
        json.dump(results, f, indent=2)
    
    # Save raw data with timestamp
    timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    raw_output_path = RESULTS_RAW_DIR / f"raw_{timestamp}.json"
    with open(raw_output_path, "w") as f:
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
            row = f"  {runtime}".ljust(15) + "N/A (not available)".ljust(15)
            print(row)
            continue
        row = f"  {runtime}".ljust(15)
        for workload in workloads_to_test:
            if workload in data.get("workloads", {}):
                wl_data = data["workloads"][workload]
                if "median_ms" in wl_data:
                    row += f"{wl_data['median_ms']:.1f}".ljust(15)
                elif "error" in wl_data:
                    row += "ERROR".ljust(15)
                else:
                    row += "N/A".ljust(15)
            else:
                row += "-".ljust(15)
        print(row)
    
    # Generate comparison report if requested
    if args.compare:
        comparison = generate_comparison_report(results, workloads_to_test)
        comparison_path = RESULTS_DIR / "comparison.json"
        with open(comparison_path, "w") as f:
            json.dump(comparison, f, indent=2)
        print(f"\n  Comparison report saved to: {comparison_path}")
        print_comparison_summary(comparison, workloads_to_test)
    
    return 0

def generate_comparison_report(results: Dict[str, Any], workloads: List[str]) -> Dict[str, Any]:
    """Generate a comparison report across all runtimes."""
    comparison = {
        "timestamp": results["environment"]["timestamp"],
        "workloads": {},
    }
    
    for workload in workloads:
        workload_comparison = {
            "runtimes": {},
            "fastest": None,
            "slowest": None,
        }
        
        runtime_times = {}
        for runtime, data in results["runtimes"].items():
            if "error" in data:
                continue
            if workload in data.get("workloads", {}):
                wl_data = data["workloads"][workload]
                if "median_ms" in wl_data:
                    runtime_times[runtime] = wl_data["median_ms"]
                    workload_comparison["runtimes"][runtime] = {
                        "median_ms": wl_data["median_ms"],
                        "mean_ms": wl_data.get("mean_ms"),
                        "p95_ms": wl_data.get("p95_ms"),
                        "peak_memory_mb": wl_data.get("peak_memory_mb"),
                    }
        
        if runtime_times:
            workload_comparison["fastest"] = min(runtime_times.items(), key=lambda x: x[1])[0]
            workload_comparison["slowest"] = max(runtime_times.items(), key=lambda x: x[1])[0]
        
        comparison["workloads"][workload] = workload_comparison
    
    return comparison

def print_comparison_summary(comparison: Dict[str, Any], workloads: List[str]):
    """Print a human-readable comparison summary."""
    print("\n  " + "=" * 60)
    print("  Comparison Summary")
    print("  " + "=" * 60)
    
    for workload in workloads:
        if workload not in comparison["workloads"]:
            continue
        
        wl_comp = comparison["workloads"][workload]
        if not wl_comp["runtimes"]:
            continue
        
        print(f"\n  📊 {workload.upper()}:")
        print(f"     🏆 Fastest: {wl_comp['fastest']}")
        print(f"     🐌 Slowest: {wl_comp['slowest']}")
        
        # Sort by performance
        sorted_runtimes = sorted(
            wl_comp["runtimes"].items(),
            key=lambda x: x[1]["median_ms"]
        )
        
        print(f"     Rankings:")
        for rank, (runtime, data) in enumerate(sorted_runtimes, 1):
            mem_info = ""
            if data.get("peak_memory_mb"):
                mem_info = f" (Memory: {data['peak_memory_mb']} MB)"
            print(f"       {rank}. {runtime}: {data['median_ms']} ms{mem_info}")

if __name__ == "__main__":
    exit(main())
