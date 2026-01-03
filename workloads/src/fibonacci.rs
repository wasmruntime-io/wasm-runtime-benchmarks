/// Fibonacci benchmark - CPU-intensive recursive workload
/// 
/// This is the canonical CPU benchmark for Wasm runtimes.
/// Fibonacci(40) takes ~1-2 seconds on modern hardware,
/// providing enough data for statistical analysis.

/// Recursive Fibonacci implementation
/// Intentionally not optimized - we want to measure function call overhead
#[no_mangle]
pub extern "C" fn fibonacci(n: i32) -> i64 {
    if n <= 1 {
        return n as i64;
    }
    fibonacci(n - 1) + fibonacci(n - 2)
}

/// Main entry point called by the runtime
#[no_mangle]
pub extern "C" fn run() -> i64 {
    fibonacci(40)
}

/// Alternative entry point with configurable N
#[no_mangle]
pub extern "C" fn run_n(n: i32) -> i64 {
    fibonacci(n)
}
