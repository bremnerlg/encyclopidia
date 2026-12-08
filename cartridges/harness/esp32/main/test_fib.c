#include "ref.c"
#include <stdint.h>

int main() {
    // Test edge cases
    if (fib(0) != 0) {
        return 1;
    }
    if (fib(1) != 1) {
        return 1;
    }
    
    // Test small values
    for (uint32_t i = 2; i <= 20; i++) {
        uint32_t expected = 0;
        uint32_t a = 0, b = 1;
        for (uint32_t j = 2; j <= i; j++) {
            uint32_t c = a + b;
            a = b;
            b = c;
        }
        uint32_t actual = fib(i);
        if (actual != expected) {
            return 1;
        }
    }
    
    // Test larger values
    if (fib(100) != 0) {
        return 1;
    }
    
    return 0;
}
