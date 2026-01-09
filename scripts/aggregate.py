#!/usr/bin/env python3
"""
Data Aggregation Script

Aggregates results from custom-suite and wasm-score into a unified format.

Usage:
    python3 aggregate.py --custom results/latest.json --wasmscore results/wasmscore_results.json
"""

import json
import argparse
from pathlib import Path
from typing import Dict, Any, List
from datetime import datetime

def load_json(file_path: Path) -> Dict[str, Any]:
    """Load JSON file."""
    with open(file_path, "r") as f:
        return json.load(f)

def aggregate_results(
    custom_results: Dict[str, Any],
    wasmscore_results: Optional[Dict[str, Any]] = None,
) -> Dict[str, Any]:
    """Aggregate results from multiple sources into unified format."""
    
    aggregated = {
        "version": "1.0.0",
        "timestamp": datetime.utcnow().isoformat() + "Z",
        "environment": custom_results.get("environment", {}),
        "sources": {
            "custom-suite": True,
            "wasm-score": wasmscore_results is not None,
        },
        "runtimes": {},
    }
    
    # Process custom-suite results
    for runtime, data in custom_results.get("runtimes", {}).items():
        if "error" in data:
            continue
        
        aggregated["runtimes"][runtime] = {
            "version": data.get("version", "unknown"),
            "custom_suite": {
                "workloads": data.get("workloads", {}),
            },
        }
    
    # Process wasm-score results
    if wasmscore_results:
        for runtime, data in wasmscore_results.get("runtimes", {}).items():
            if runtime not in aggregated["runtimes"]:
                aggregated["runtimes"][runtime] = {
                    "version": data.get("version", "unknown"),
                    "custom_suite": {},
                }
            
            aggregated["runtimes"][runtime]["wasm_score"] = {
                "suites": data.get("suites", {}),
            }
    
    return aggregated

def generate_comparison_report(aggregated: Dict[str, Any]) -> Dict[str, Any]:
    """Generate a comprehensive comparison report."""
    
    comparison = {
        "timestamp": aggregated["timestamp"],
        "runtimes": {},
        "workloads": {},
    }
    
    # Collect all workloads and benchmarks
    all_workloads = set()
    for runtime_data in aggregated["runtimes"].values():
        if "custom_suite" in runtime_data:
            all_workloads.update(runtime_data["custom_suite"].get("workloads", {}).keys())
    
    # Generate per-workload comparison
    for workload in all_workloads:
        workload_comparison = {
            "runtimes": {},
            "fastest": None,
            "slowest": None,
        }
        
        runtime_times = {}
        for runtime, data in aggregated["runtimes"].items():
            custom_workloads = data.get("custom_suite", {}).get("workloads", {})
            if workload in custom_workloads:
                wl_data = custom_workloads[workload]
                if "median_ms" in wl_data:
                    runtime_times[runtime] = wl_data["median_ms"]
                    workload_comparison["runtimes"][runtime] = {
                        "median_ms": wl_data["median_ms"],
                        "mean_ms": wl_data.get("mean_ms"),
                        "p95_ms": wl_data.get("p95_ms"),
                        "source": "custom-suite",
                    }
        
        if runtime_times:
            workload_comparison["fastest"] = min(runtime_times.items(), key=lambda x: x[1])[0]
            workload_comparison["slowest"] = max(runtime_times.items(), key=lambda x: x[1])[0]
        
        comparison["workloads"][workload] = workload_comparison
    
    # Generate per-runtime summary
    for runtime, data in aggregated["runtimes"].items():
        comparison["runtimes"][runtime] = {
            "version": data.get("version"),
            "has_custom_suite": "custom_suite" in data,
            "has_wasm_score": "wasm_score" in data,
        }
    
    return comparison

def main():
    parser = argparse.ArgumentParser(description="Aggregate benchmark results")
    parser.add_argument(
        "--custom",
        type=str,
        required=True,
        help="Path to custom-suite results JSON",
    )
    parser.add_argument(
        "--wasmscore",
        type=str,
        help="Path to wasm-score results JSON",
    )
    parser.add_argument(
        "--output",
        type=str,
        default="results/aggregated.json",
        help="Output file path",
    )
    parser.add_argument(
        "--comparison",
        type=str,
        help="Also generate comparison report to this file",
    )
    
    args = parser.parse_args()
    
    # Load results
    custom_results = load_json(Path(args.custom))
    wasmscore_results = None
    if args.wasmscore:
        wasmscore_results = load_json(Path(args.wasmscore))
    
    # Aggregate
    aggregated = aggregate_results(custom_results, wasmscore_results)
    
    # Save aggregated results
    output_path = Path(args.output)
    output_path.parent.mkdir(parents=True, exist_ok=True)
    
    with open(output_path, "w") as f:
        json.dump(aggregated, f, indent=2)
    
    print(f"✅ Aggregated results saved to: {output_path}")
    
    # Generate comparison report if requested
    if args.comparison:
        comparison = generate_comparison_report(aggregated)
        comparison_path = Path(args.comparison)
        comparison_path.parent.mkdir(parents=True, exist_ok=True)
        
        with open(comparison_path, "w") as f:
            json.dump(comparison, f, indent=2)
        
        print(f"✅ Comparison report saved to: {comparison_path}")
    
    return 0

if __name__ == "__main__":
    exit(main())

