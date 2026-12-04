/**
 * @file lv_conf.h
 * LVGL 9.5.0 configuration for the F1C200s 4.0" player (fbdev + evdev).
 */

#ifndef LV_CONF_H
#define LV_CONF_H

/* 32 = XRGB8888, matches /dev/fb0 on this board. Use 16 for RGB565. */
#ifndef LV_COLOR_DEPTH
#define LV_COLOR_DEPTH 32
#endif

/* Use the C library allocator and string functions. */
#define LV_USE_STDLIB_MALLOC   LV_STDLIB_CLIB
#define LV_USE_STDLIB_STRING   LV_STDLIB_CLIB
#define LV_USE_STDLIB_SPRINTF  LV_STDLIB_CLIB

/* Keep the serial console quiet. */
#define LV_USE_LOG 0

/* Linux framebuffer display. */
#define LV_USE_LINUX_FBDEV           1
#define LV_LINUX_FBDEV_RENDER_MODE   LV_DISPLAY_RENDER_MODE_PARTIAL
#define LV_LINUX_FBDEV_BUFFER_COUNT  1
#define LV_LINUX_FBDEV_BUFFER_SIZE   64
#define LV_LINUX_FBDEV_MMAP          1

/* Layer buffer: 480 x 480 x 4 / 20 = 46080 B minimum. */
#define LV_DRAW_LAYER_SIMPLE_BUF_SIZE (64 * 1024)

/* Touch input via Linux evdev. */
#define LV_USE_EVDEV 1

/* The demo does not build LVGL's benchmark/widgets demos. */
#define LV_USE_DEMO_BENCHMARK 0
#define LV_USE_DEMO_WIDGETS   0

#endif /* LV_CONF_H */
