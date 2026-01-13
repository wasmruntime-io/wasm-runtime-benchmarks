/// Base64 encoding/decoding benchmark
/// 
/// This benchmark measures Base64 encoding and decoding performance.
/// Based on wasm-score/shootout/base64.c, but implemented in Rust
/// with pure memory operations (no file I/O).
/// 
/// Base64 is commonly used in web APIs, data serialization, and
/// cryptographic operations.

const BASE64_CHARS: &[u8] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";

/// Base64 encode a buffer
fn base64_encode(input: &[u8]) -> Vec<u8> {
    let mut output = Vec::new();
    let mut i = 0;
    
    while i < input.len() {
        let b1 = input[i];
        let b2 = if i + 1 < input.len() { input[i + 1] } else { 0 };
        let b3 = if i + 2 < input.len() { input[i + 2] } else { 0 };
        
        let bitmap = ((b1 as u32) << 16) | ((b2 as u32) << 8) | (b3 as u32);
        
        output.push(BASE64_CHARS[((bitmap >> 18) & 63) as usize]);
        output.push(BASE64_CHARS[((bitmap >> 12) & 63) as usize]);
        
        if i + 1 < input.len() {
            output.push(BASE64_CHARS[((bitmap >> 6) & 63) as usize]);
        } else {
            output.push(b'=');
        }
        
        if i + 2 < input.len() {
            output.push(BASE64_CHARS[(bitmap & 63) as usize]);
        } else {
            output.push(b'=');
        }
        
        i += 3;
    }
    
    output
}

/// Base64 decode a buffer (simplified, assumes valid input)
fn base64_decode(input: &[u8]) -> Vec<u8> {
    let mut output = Vec::new();
    let mut i = 0;
    
    while i < input.len() {
        if input[i] == b'=' {
            break;
        }
        
        let c1 = base64_char_to_value(input[i]);
        let c2 = if i + 1 < input.len() && input[i + 1] != b'=' {
            base64_char_to_value(input[i + 1])
        } else {
            0
        };
        let c3 = if i + 2 < input.len() && input[i + 2] != b'=' {
            base64_char_to_value(input[i + 2])
        } else {
            0
        };
        let c4 = if i + 3 < input.len() && input[i + 3] != b'=' {
            base64_char_to_value(input[i + 3])
        } else {
            0
        };
        
        let bitmap = ((c1 as u32) << 18) | ((c2 as u32) << 12) | ((c3 as u32) << 6) | (c4 as u32);
        
        output.push(((bitmap >> 16) & 0xFF) as u8);
        if input[i + 2] != b'=' {
            output.push(((bitmap >> 8) & 0xFF) as u8);
        }
        if input[i + 3] != b'=' {
            output.push((bitmap & 0xFF) as u8);
        }
        
        i += 4;
    }
    
    output
}

fn base64_char_to_value(c: u8) -> u8 {
    match c {
        b'A'..=b'Z' => c - b'A',
        b'a'..=b'z' => c - b'a' + 26,
        b'0'..=b'9' => c - b'0' + 52,
        b'+' => 62,
        b'/' => 63,
        _ => 0,
    }
}

/// Perform Base64 encode/decode operations
#[no_mangle]
pub extern "C" fn run() -> u64 {
    // Create test data (64KB)
    let data_size = 64 * 1024;
    let mut data = vec![0u8; data_size];
    for i in 0..data_size {
        data[i] = (i & 0xFF) as u8;
    }
    
    // Perform multiple encode/decode cycles
    let mut checksum: u64 = 0;
    for _ in 0..100 {
        let encoded = base64_encode(&data);
        let decoded = base64_decode(&encoded);
        
        // Verify and compute checksum
        for &byte in &decoded[..data.len().min(decoded.len())] {
            checksum = checksum.wrapping_add(byte as u64);
        }
    }
    
    checksum
}

/// Alternative entry point with configurable data size (in KB)
#[no_mangle]
pub extern "C" fn run_kb(size_kb: u32) -> u64 {
    let data_size = (size_kb as usize) * 1024;
    let mut data = vec![0u8; data_size];
    for i in 0..data_size {
        data[i] = (i & 0xFF) as u8;
    }
    
    let encoded = base64_encode(&data);
    let decoded = base64_decode(&encoded);
    
    let mut checksum: u64 = 0;
    for &byte in &decoded[..data.len().min(decoded.len())] {
        checksum = checksum.wrapping_add(byte as u64);
    }
    
    checksum
}

