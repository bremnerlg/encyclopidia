#include <stdint.h>
static uint8_t add(uint8_t a, uint8_t b) { return (uint8_t)(a + b); }
int main(void) { return add(1, 2) == 3 ? 0 : 1; }
