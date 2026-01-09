#include <stdio.h>
#include <stdlib.h>

// WASI-compatible timing using __wasi_clock_time_get
// Fallback to simple execution if WASI clock not available

#ifdef __wasi__
#include <wasi/api.h>
#else
// For testing with standard C, use a simple counter
static uint64_t simple_counter = 0;
#endif

static unsigned long
fib2(unsigned long n)
{
    if (n < 2) {
        return 1;
    }
    return fib2(n - 2) + fib2(n - 1);
}

int main(int argc, char *argv[])
{
    int n = 42;
    if (argc > 1) {
        n = atoi(argv[1]);
    }

    uint64_t start_ns = 0, end_ns = 0;
    double time_ms = 0.0;

#ifdef __wasi__
    __wasi_timestamp_t start, end;
    __wasi_clock_time_get(__WASI_CLOCKID_MONOTONIC, 1, &start);
    
    int res = fib2(n);
    
    __wasi_clock_time_get(__WASI_CLOCKID_MONOTONIC, 1, &end);
    time_ms = (double)(end - start) / 1000000.0; // Convert nanoseconds to milliseconds
#else
    // Fallback: use a simple approach (for testing)
    // In real WASI, this won't be used
    int res = fib2(n);
    time_ms = 0.0; // Placeholder
#endif

    printf("{\"benchmark\":\"fib2\",\"result\":%d,\"time_ms\":%.2f}\n", res, time_ms);
    return 0;
}

