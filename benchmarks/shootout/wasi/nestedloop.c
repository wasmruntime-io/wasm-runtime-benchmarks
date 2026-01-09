#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <stdint.h>

#define LENGTH 30

int main(int argc, char *argv[])
{
    int n = LENGTH;
    if (argc > 1) {
        n = atoi(argv[1]);
    }
    int a, b, c, d, e, f, x = 0;

    struct timespec start, end;
    clock_gettime(CLOCK_MONOTONIC, &start);
    
    for (a = 0; a < n; a++) {
        for (b = 0; b < n; b++) {
            for (c = 0; c < n; c++) {
                for (d = 0; d < n; d++) {
                    for (e = 0; e < n; e++) {
                        for (f = 0; f < n; f++) {
                            x++;
                        }
                    }
                }
            }
        }
    }
    
    clock_gettime(CLOCK_MONOTONIC, &end);
    double time_ms = ((end.tv_sec - start.tv_sec) * 1000.0) + 
                     ((end.tv_nsec - start.tv_nsec) / 1000000.0);

    printf("{\"benchmark\":\"nestedloop\",\"result\":%d,\"time_ms\":%.2f}\n", x, time_ms);
    return 0;
}

