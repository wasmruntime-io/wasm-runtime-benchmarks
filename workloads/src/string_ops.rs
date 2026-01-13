/// String operations benchmark - Text processing performance
/// 
/// This benchmark measures string manipulation performance including:
/// - String concatenation
/// - String replacement
/// - String searching
/// - Format operations
/// 
/// Based on common text processing patterns in web applications.

/// Perform various string operations
#[no_mangle]
pub extern "C" fn run() -> u32 {
    let mut result = String::new();
    
    // String concatenation and formatting
    for i in 0..10000 {
        result.push_str(&format!("item_{}_", i));
    }
    
    // String replacement operations
    for _ in 0..100 {
        result = result.replace("item_", "ITEM_");
        result = result.replace("ITEM_", "item_");
    }
    
    // String searching and counting
    let mut count = 0;
    for i in 0..1000 {
        if result.contains(&format!("item_{}", i)) {
            count += 1;
        }
    }
    
    // String splitting and joining
    let parts: Vec<&str> = result.split('_').collect();
    let joined = parts.join("-");
    
    // Return total length to prevent optimization
    (result.len() + joined.len() + count) as u32
}

/// Alternative entry point with configurable iterations
#[no_mangle]
pub extern "C" fn run_iterations(iterations: u32) -> u32 {
    let mut result = String::new();
    
    for i in 0..iterations {
        result.push_str(&format!("item_{}_", i));
    }
    
    for _ in 0..(iterations / 100).max(1) {
        result = result.replace("item_", "ITEM_");
        result = result.replace("ITEM_", "item_");
    }
    
    result.len() as u32
}

