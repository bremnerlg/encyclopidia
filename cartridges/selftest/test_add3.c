#include <stdio.h>
#include <stdint.h>
int32_t add3(int32_t a, int32_t b, int32_t c);
int main(void)
{
    struct { int32_t a, b, c, want; } t[] = { {1, 2, 3, 6}, {-5, 5, 0, 0}, {2147483647, 0, -1, 2147483646}, {-1, -1, -1, -3} };
    int fails = 0;
    for (unsigned i = 0; i < sizeof t / sizeof t[0]; i++) {
        int32_t got = add3(t[i].a, t[i].b, t[i].c);
        printf("add3(%ld,%ld,%ld) = %ld %s\n", (long)t[i].a, (long)t[i].b, (long)t[i].c, (long)got, got == t[i].want ? "ok" : "WRONG");
        if (got != t[i].want) fails++;
    }
    return fails;
}
