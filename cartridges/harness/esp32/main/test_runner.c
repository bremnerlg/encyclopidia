#include "func.S"

int main(void) {
    int failures = 0;
    
    // Test add function
    if (add(0, 0) != 0) { failures++; printf("add(0,0) failed\n"); }
    if (add(1, 2) != 3) { failures++; printf("add(1,2) failed\n"); }
    if (add(100, 200) != 300) { failures++; printf("add(100,200) failed\n"); }
    
    // Test mul function
    if (mul(0, 0) != 0) { failures++; printf("mul(0,0) failed\n"); }
    if (mul(3, 4) != 12) { failures++; printf("mul(3,4) failed\n"); }
    if (mul(10, 10) != 100) { failures++; printf("mul(10,10) failed\n"); }
    
    // Test test function
    if (test(0, 0) != 0) { failures++; printf("test(0,0) failed\n"); }
    if (test(1, 2) != 15) { failures++; printf("test(1,2) failed\n"); }
    if (test(100, 200) != 60000) { failures++; printf("test(100,200) failed\n"); }
    
    // Test overflow (wraparound for unsigned)
    if (add(UINT32_MAX, 1) != 0) { failures++; printf("add(UINT32_MAX,1) failed\n"); }
    if (mul(UINT32_MAX, UINT32_MAX) != 0) { failures++; printf("mul(UINT32_MAX,UINT32_MAX) failed\n"); }
    
    return failures;
}
