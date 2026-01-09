#include <math.h>
#include <stdlib.h>
#include <stdio.h>
#include <time.h>
#include <stdint.h>

#define LENGTH 10000
#define ITERATIONS 1000

#define IM 139968
#define IA 3877
#define IC 29573

static double
gen_random(double max)
{
    static long last = 42;
    return max * (last = (last * IA + IC) % IM) / IM;
}

static void
my_heapsort(int n, double* ra)
{
    int    i, j;
    int    ir = n;
    int    l = (n >> 1) + 1;
    double rra;

    for (;;) {
        if (l > 1) {
            rra = ra[--l];
        }
        else {
            rra = ra[ir];
            ra[ir] = ra[1];
            if (--ir == 1) {
                ra[1] = rra;
                return;
            }
        }

        i = l;
        j = l << 1;
        while (j <= ir) {
            if (j < ir && ra[j] < ra[j + 1]) {
                ++j;
            }
            if (rra < ra[j]) {
                ra[i] = ra[j];
                j += (i = j);
            }
            else {
                j = ir + 1;
            }
        }
        ra[i] = rra;
    }
}

int main(int argc, char *argv[])
{
    int n = LENGTH;
    if (argc > 1) {
        n = atoi(argv[1]);
    }
    int iterations = ITERATIONS;
    if (argc > 2) {
        iterations = atoi(argv[2]);
    }
    
    double* ary = calloc(n + 1, sizeof(double));
    if (ary == NULL) {
        return 1;
    }
    double res = 0.0;

    struct timespec start, end;
    clock_gettime(CLOCK_MONOTONIC, &start);
    
    int i, j;
    for (i = 0; i < iterations; i++) {
        for (j = 1; j <= n; j++) {
            ary[j] = gen_random(1.0);
        }
        my_heapsort(n, ary);
        res = ary[n];
    }
    
    clock_gettime(CLOCK_MONOTONIC, &end);
    double time_ms = ((end.tv_sec - start.tv_sec) * 1000.0) + 
                     ((end.tv_nsec - start.tv_nsec) / 1000000.0);

    printf("{\"benchmark\":\"heapsort\",\"result\":%.6f,\"time_ms\":%.2f}\n", res, time_ms);
    free(ary);
    return 0;
}

