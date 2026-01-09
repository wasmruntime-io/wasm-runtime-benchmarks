#include <assert.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <stdint.h>

#define STR_SIZE 10000
#define ITERATIONS 10

int main(int argc, char *argv[])
{
    size_t str_size = STR_SIZE;
    if (argc > 1) {
        str_size = (size_t)atoi(argv[1]);
    }
    int iterations = ITERATIONS;
    if (argc > 2) {
        iterations = atoi(argv[2]);
    }
    
    char* str = calloc(str_size, (size_t)1U);
    if (str == NULL) {
        return 1;
    }

    struct timespec start, end;
    clock_gettime(CLOCK_MONOTONIC, &start);
    
    int i;
    size_t j;
    for (i = 0; i < iterations; i++) {
        for (j = (size_t)0U; j < str_size - (size_t)1U; j++) {
            memmove(&str[j], str, str_size - j);
        }
        for (j = (size_t)0U; j < str_size - (size_t)1U; j++) {
            memmove(str, &str[j], str_size - j);
        }
    }
    
    clock_gettime(CLOCK_MONOTONIC, &end);
    double time_ms = ((end.tv_sec - start.tv_sec) * 1000.0) + 
                     ((end.tv_nsec - start.tv_nsec) / 1000000.0);

    char ret = str[0];
    printf("{\"benchmark\":\"memmove\",\"result\":%d,\"time_ms\":%.2f}\n", (int)ret, time_ms);
    free(str);
    return 0;
}

