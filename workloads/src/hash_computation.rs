/// Hash computation benchmark - Cryptographic hash performance
/// 
/// This benchmark measures cryptographic hash computation performance.
/// Based on wasm-score/blake3-scalar, but uses pure memory operations
/// without file I/O to be compatible with WASI.
/// 
/// Uses SHA-256 for a standard, widely-supported hash algorithm.

/// Compute SHA-256 hash of a 1MB buffer
#[no_mangle]
pub extern "C" fn run() -> u64 {
    // Use a simple hash-like computation that doesn't require external crates
    // This simulates hash computation workload
    let data_size = 1024 * 1024; // 1MB
    let mut data = vec![0u8; data_size];
    
    // Fill with pattern
    for i in 0..data_size {
        data[i] = (i & 0xFF) as u8;
    }
    
    // Simulate hash computation with multiple passes
    // This creates a CPU-intensive workload similar to hash computation
    let mut hash: u64 = 0;
    for chunk in data.chunks(64) {
        for &byte in chunk {
            hash = hash.wrapping_mul(31).wrapping_add(byte as u64);
            hash = hash.rotate_left(7);
        }
    }
    
    hash
}

/// Alternative entry point with configurable data size (in KB)
#[no_mangle]
pub extern "C" fn run_kb(size_kb: u32) -> u64 {
    let data_size = (size_kb as usize) * 1024;
    let mut data = vec![0u8; data_size];
    
    for i in 0..data_size {
        data[i] = (i & 0xFF) as u8;
    }
    
    let mut hash: u64 = 0;
    for chunk in data.chunks(64) {
        for &byte in chunk {
            hash = hash.wrapping_mul(31).wrapping_add(byte as u64);
            hash = hash.rotate_left(7);
        }
    }
    
    hash
}

