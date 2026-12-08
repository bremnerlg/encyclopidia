/* asm-run harness: runs the user's test main() and prints an exit marker on the UART. */
#include <stdio.h>
#include "freertos/FreeRTOS.h"
#include "freertos/task.h"
int user_main(void);
void app_main(void)
{
    printf("\n@@START@@\n");
    fflush(stdout);
    int rc = user_main();
    fflush(stdout);
    printf("\n@@EXIT %d@@\n", rc);
    fflush(stdout);
    for (;;) vTaskDelay(portMAX_DELAY);
}
