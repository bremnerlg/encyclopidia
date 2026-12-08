/**
 * Configure GPIO 5 as an output using direct register access.
 * 
 * References:
 * - GPIO_ENABLE_REG = 0x3FF44020 (ESP32 TRM p135)
 * - GPIO_OUT_REG = 0x3FF44004 (ESP32 TRM p134)
 * 
 * To configure GPIO X as output:
 * 1. Set bit X of GPIO_OUT_REG (value = 1)
 * 2. Set bit X of GPIO_ENABLE_REG (value = 1)
 */

#define GPIO_ENABLE_REG   0x3FF44020U
#define GPIO_OUT_REG      0x3FF44004U

static inline void gpio_set_bit(uint32_t reg, uint32_t bit) {
    *reg |= (1U << bit);
}

static inline void gpio_clear_bit(uint32_t *reg, uint32_t bit) {
    *reg &= ~(1U << bit);
}

/**
 * Configure a GPIO pin as an output.
 * 
 * @param pin  GPIO pin number (0-31 for standard GPIO)
 */
void gpio_config_output(uint32_t pin) {
    volatile uint32_t *out_reg = (volatile uint32_t *)GPIO_OUT_REG;
    volatile uint32_t *enable_reg = (volatile uint32_t *)GPIO_ENABLE_REG;
    
    /* Set the output value to 1 for this pin */
    gpio_set_bit(out_reg, pin);
    
    /* Enable output for this pin */
    gpio_set_bit(enable_reg, pin);
}
