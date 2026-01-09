#include <stdio.h>
#include <time.h>
#include <stdint.h>
#include <stdlib.h>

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

    struct timespec start, end;
    clock_gettime(CLOCK_MONOTONIC, &start);
    
    int res = fib2(n);
    
    clock_gettime(CLOCK_MONOTONIC, &end);
    double time_ms = ((end.tv_sec - start.tv_sec) * 1000.0) + 
                     ((end.tv_nsec - start.tv_nsec) / 1000000.0);

    printf("{\"benchmark\":\"fib2\",\"result\":%d,\"time_ms\":%.2f}\n", res, time_ms);
    return 0;
}

