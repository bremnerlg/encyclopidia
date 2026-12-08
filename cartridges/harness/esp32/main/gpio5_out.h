/**
 * GPIO 5 direct register access configuration header.
 */
#ifndef GPIO5_OUT_H
#define GPIO5_OUT_H

#include <stdint.h>
#include <stdbool.h>

#ifdef __cplusplus
extern "C" {
#endif

/**
 * Configure GPIO 5 as a push-pull output.
 * 
 * @return true on success, false on failure
 */
bool gpio5_output_init(void);

/**
 * Set GPIO 5 output level high.
 */
void gpio5_set_high(void);

/**
 * Set GPIO 5 output level low.
 */
void gpio5_set_low(void);

/**
 * Toggle GPIO 5 output level.
 */
void gpio5_toggle(void);

#ifdef __cplusplus
}
#endif

#endif /* GPIO5_OUT_H */
