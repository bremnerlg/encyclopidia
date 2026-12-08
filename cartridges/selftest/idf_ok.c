#include <stdint.h>
#include "freertos/FreeRTOS.h"
#include "freertos/task.h"
#include "driver/gpio.h"
#include "driver/i2c_master.h"
#include "esp_log.h"
#include "esp_timer.h"
#include "soc/gpio_reg.h"
static const char *TAG = "t";
void app_main(void) {
    gpio_config_t io = { .pin_bit_mask = (1ULL << 5), .mode = GPIO_MODE_OUTPUT };
    ESP_ERROR_CHECK(gpio_config(&io));
    REG_WRITE(GPIO_OUT_W1TS_REG, (1u << 5));
    ESP_LOGI(TAG, "t=%lld", (long long)esp_timer_get_time());
    vTaskDelay(pdMS_TO_TICKS(100));
}
