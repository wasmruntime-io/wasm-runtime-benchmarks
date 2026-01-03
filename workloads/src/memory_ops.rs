/// Memory operations benchmark - Memory-bound workload
/// 
/// This benchmark measures linear memory read/write performance.
/// Uses a 1MB buffer to stress memory subsystem.

const BUFFER_SIZE: usize = 1024 * 1024; // 1 MB

/// Allocate and use a buffer to measure memory performance
#[no_mangle]
pub extern "C" fn run() -> u64 {
    // Allocate 1MB buffer
    let mut buffer = vec![0u8; BUFFER_SIZE];
    
    // Write pass - sequential writes
    for i in 0..BUFFER_SIZE {
        buffer[i] = (i & 0xFF) as u8;
    }
    
    // Read pass - compute checksum to prevent optimization
    let mut checksum: u64 = 0;
    for i in 0..BUFFER_SIZE {
        checksum = checksum.wrapping_add(buffer[i] as u64);
    }
    
    // Return checksum to prevent dead code elimination
    checksum
}

/// Alternative entry point with configurable buffer size (in KB)
#[no_mangle]
pub extern "C" fn run_kb(size_kb: i32) -> u64 {
    let size = (size_kb as usize) * 1024;
    let mut buffer = vec![0u8; size];
    
    // Write pass
    for i in 0..size {
        buffer[i] = (i & 0xFF) as u8;
    }
    
    // Read pass
    let mut checksum: u64 = 0;
    for i in 0..size {
        checksum = checksum.wrapping_add(buffer[i] as u64);
    }
    
    checksum
}
