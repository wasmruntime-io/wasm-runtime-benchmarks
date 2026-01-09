#include <assert.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <time.h>
#include <stdint.h>

int ackermann(int M, int N)
{
    if (M == 0)
    {
        return N + 1;
    }
    if (N == 0)
    {
        return ackermann(M - 1, 1);
    }
    return ackermann(M - 1, ackermann(M, (N - 1)));
}

int read_int_from_file(char* path) {
    char buf[32] = { 0 };

    int fd = open(path, O_RDONLY);
    if (fd == -1) {
        return 0;
    }

    size_t m = 0, n = 0;
    do {
        m = read(fd, (void*) &buf[n], sizeof(buf) - n - 1);
        if (m < 0) {
            close(fd);
            return 0;
        }
        n += m;
    } while (m > 0);
    close(fd);

    buf[n] = '\0';
    return atoi(buf);
}

int main(int argc, char *argv[])
{
    int M, N;
    
    // Try to read from file first, then from args, then defaults
    M = read_int_from_file("./shootout-ackermann.m.input");
    if (M == 0 && argc > 1) {
        M = atoi(argv[1]);
    }
    if (M == 0) {
        M = 3;
    }
    
    N = read_int_from_file("./shootout-ackermann.n.input");
    if (N == 0 && argc > 2) {
        N = atoi(argv[2]);
    }
    if (N == 0) {
        N = 7;
    }

    struct timespec start, end;
    clock_gettime(CLOCK_MONOTONIC, &start);
    
    int result = ackermann(M, N);
    
    clock_gettime(CLOCK_MONOTONIC, &end);
    double time_ms = ((end.tv_sec - start.tv_sec) * 1000.0) + 
                     ((end.tv_nsec - start.tv_nsec) / 1000000.0);

    printf("{\"benchmark\":\"ackermann\",\"result\":%d,\"time_ms\":%.2f}\n", result, time_ms);
    return 0;
}

