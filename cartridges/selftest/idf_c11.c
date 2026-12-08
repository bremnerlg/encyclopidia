#include "driver/gpio.h"
struct s { union { int a; float b; }; };   /* anonymous union: C11, not C99 */
void app_main(void) { struct s v = { .a = 1 }; gpio_set_level(GPIO_NUM_5, (uint32_t)v.a); }
