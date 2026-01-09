#include <assert.h>
#include <ctype.h>
#include <stdlib.h>
#include <stdio.h>
#include <string.h>
#include <time.h>
#include <stdint.h>

#define STR_SIZE 50000
#define ITERATIONS 1000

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
    
    char* str = malloc(str_size);
    if (str == NULL) {
        return 1;
    }
    size_t ret = (size_t)0U;
    size_t j;
    int i;

    if (str_size < 2U) {
        free(str);
        return 1;
    }
    memset(str, 'x', str_size);
    str[str_size - 1U] = 0;

    struct timespec start, end;
    clock_gettime(CLOCK_MONOTONIC, &start);
    
    for (i = 0; i < iterations; i++)
    {
        for (j = 0U; j < str_size; j++)
        {
            ret += isalpha((int)(unsigned char)str[j]);
            ret += isalnum((int)(unsigned char)str[j]);
            ret += isdigit((int)(unsigned char)str[j]);
            ret += isspace((int)(unsigned char)str[j]);
            ret += isprint((int)(unsigned char)str[j]);
            if (isupper((int)(unsigned char)str[j]))
            {
                str[j] = (char)tolower((int)(unsigned char)str[j]);
            }
            else if (islower((int)(unsigned char)str[j]))
            {
                str[j] = (char)toupper((int)(unsigned char)str[j]);
            }
        }
    }
    
    clock_gettime(CLOCK_MONOTONIC, &end);
    double time_ms = ((end.tv_sec - start.tv_sec) * 1000.0) + 
                     ((end.tv_nsec - start.tv_nsec) / 1000000.0);

    printf("{\"benchmark\":\"ctype\",\"result\":%zu,\"time_ms\":%.2f}\n", ret, time_ms);
    free(str);
    return 0;
}

