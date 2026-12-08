#include <stdint.h>

uint32_t fib(uint32_t n) {
    if (n == 0) return 0;
    if (n == 1) return 1;
    uint32_t a = 0;
    uint32_t b = 1;
    for (uint32_t i = 2; i <= n; i++) {
        uint32_t c = a + b;
        a = b;
        b = c;
    }
    return b;
}
