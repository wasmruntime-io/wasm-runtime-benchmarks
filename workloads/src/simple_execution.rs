/// Simple execution benchmark - Lightweight steady-state performance
/// 
/// This benchmark measures steady-state execution performance with
/// a lightweight computational workload. Target execution time: ~10ms
/// 
/// Used to represent typical "execution" performance for dashboard display.
/// This is a simple loop-based computation that exercises the runtime
/// without being too heavy (like fibonacci) or too light (like noop).

/// Simple computational loop
/// Performs arithmetic operations in a loop to measure steady-state performance
#[no_mangle]
pub extern "C" fn run() -> u64 {
    let mut sum: u64 = 0;
    
    // Loop with arithmetic operations
    // This creates a predictable workload that takes ~10ms on modern hardware
    for i in 0..1_000_000 {
        // Mix of operations to prevent over-optimization
        sum = sum.wrapping_add(i);
        sum = sum.wrapping_mul(3);
        sum = sum.wrapping_sub(i / 2);
    }
    
    // Return value to prevent dead code elimination
    sum
}

/// Alternative entry point with configurable iterations
#[no_mangle]
pub extern "C" fn run_iterations(iterations: u32) -> u64 {
    let mut sum: u64 = 0;
    
    for i in 0..iterations {
        sum = sum.wrapping_add(i as u64);
        sum = sum.wrapping_mul(3);
        sum = sum.wrapping_sub((i / 2) as u64);
    }
    
    sum
}

