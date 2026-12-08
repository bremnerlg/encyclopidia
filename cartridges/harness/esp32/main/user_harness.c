#include <stdint.h>

// Test function that returns a + b
int add(int a, int b) {
    return a + b;
}

int main(void) {
    int result = add(1, 2);
    if (result != 3) return 1;
    
    result = add(0, 0);
    if (result != 0) return 1;
    
    result = add(-1, -1);
    if (result != -2) return 1;
    
    return 0;
}
