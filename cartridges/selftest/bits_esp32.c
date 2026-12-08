#include <stdio.h>
#include <stdint.h>
static uint32_t popcount32(uint32_t x) { uint32_t n = 0; while (x) { x &= x - 1u; n++; } return n; }
int main(void)
{
    uint32_t t[] = {0u, 1u, 0xFFu, 0x80000000u, 0xFFFFFFFFu}, want[] = {0u, 1u, 8u, 1u, 32u};
    int fails = 0;
    for (unsigned i = 0; i < 5; i++) { uint32_t g = popcount32(t[i]); printf("popcount(0x%08lx)=%lu\n", (unsigned long)t[i], (unsigned long)g); fails += g != want[i]; }
    return fails;
}
