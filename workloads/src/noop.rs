/// No-op benchmark - Pure cold start measurement
/// 
/// This is the minimal possible Wasm module.
/// Used to measure pure runtime initialization overhead:
/// - Module parsing
/// - Validation
/// - Instance creation
/// - Memory setup

/// Empty function - does nothing
#[no_mangle]
pub extern "C" fn run() {}

/// Alternative entry point that returns a value
/// (to ensure the call actually happens)
#[no_mangle]
pub extern "C" fn run_with_result() -> i32 {
    42
}
