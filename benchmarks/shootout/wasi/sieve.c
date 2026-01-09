#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <stdint.h>

#define LENGTH 17000

int main(int argc, char *argv[])
{
    static char flags[8192 + 1];
    unsigned long res;
    int n = LENGTH;
    if (argc > 1) {
        n = atoi(argv[1]);
    }
    long i, k;
    int count;

    res = 0;
    
    struct timespec start, end;
    clock_gettime(CLOCK_MONOTONIC, &start);
    
    while (n--)
    {
        count = 0;
        for (i = 2; i <= 8192; i++)
        {
            flags[i] = 1;
        }
        for (i = 2; i <= 8192; i++)
        {
            if (flags[i])
            {
                /* remove all multiples of prime: i */
                for (k = i + i; k <= 8192; k += i)
                {
                    flags[k] = 0;
                }
                count++;
            }
        }
        res += count;
    }
    
    clock_gettime(CLOCK_MONOTONIC, &end);
    double time_ms = ((end.tv_sec - start.tv_sec) * 1000.0) + 
                     ((end.tv_nsec - start.tv_nsec) / 1000000.0);

    printf("{\"benchmark\":\"sieve\",\"result\":%lu,\"time_ms\":%.2f}\n", res, time_ms);
    return 0;
}

