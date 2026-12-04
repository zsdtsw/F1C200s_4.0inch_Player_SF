/**
 * @file main.cpp
 * F1C200s 4.0" player LVGL demo.
 *
 * Display : Linux framebuffer (/dev/fb0), XRGB8888 or RGB565.
 * Input   : Linux evdev touch screen (/dev/input/event0).
 *
 * Usage:
 *   ./ui_lvgl [framebuffer] [touch device]
 *
 * The touch device is optional: when it cannot be opened the demo keeps
 * running and only the display is driven.
 */

#include <csignal>
#include <cstdint>
#include <cstdio>
#include <ctime>
#include <unistd.h>

#include "lvgl.h"

namespace {

volatile sig_atomic_t g_quit = 0;

void on_signal(int) {
    g_quit = 1;
}

uint32_t tick_get_ms() {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return static_cast<uint32_t>(ts.tv_sec) * 1000u +
           static_cast<uint32_t>(ts.tv_nsec / 1000000L);
}

lv_obj_t *g_counter_label = nullptr;
int g_counter = 0;

void on_button_click(lv_event_t *) {
    ++g_counter;
    if (g_counter_label != nullptr) {
        char text[32];
        snprintf(text, sizeof(text), "Clicks: %d", g_counter);
        lv_label_set_text(g_counter_label, text);
    }
}

lv_obj_t *make_label(lv_obj_t *parent, const char *text, uint32_t color) {
    lv_obj_t *label = lv_label_create(parent);
    lv_label_set_text(label, text);
    lv_obj_set_style_text_color(label, lv_color_hex(color), LV_PART_MAIN);
    return label;
}

void build_ui() {
    lv_obj_t *scr = lv_screen_active();
    lv_obj_set_style_bg_color(scr, lv_color_hex(0x0e1420), LV_PART_MAIN);
    lv_obj_set_style_bg_opa(scr, LV_OPA_COVER, LV_PART_MAIN);
    lv_obj_set_flex_flow(scr, LV_FLEX_FLOW_COLUMN);
    lv_obj_set_flex_align(scr, LV_FLEX_ALIGN_CENTER, LV_FLEX_ALIGN_CENTER,
                          LV_FLEX_ALIGN_CENTER);
    lv_obj_set_style_pad_row(scr, 20, LV_PART_MAIN);

    make_label(scr, "F1C200s 4.0\" Player", 0xffffff);
    make_label(scr, "LVGL 9.5.0 / fbdev + evdev", 0x8aa0b8);

    g_counter_label = make_label(scr, "Clicks: 0", 0xf0c040);

    lv_obj_t *btn = lv_button_create(scr);
    lv_obj_set_size(btn, 200, 64);
    lv_obj_set_style_radius(btn, 12, LV_PART_MAIN);
    lv_obj_set_style_bg_color(btn, lv_color_hex(0x2f81f7), LV_PART_MAIN);
    lv_obj_set_style_shadow_width(btn, 0, LV_PART_MAIN);

    lv_obj_t *btn_label = lv_label_create(btn);
    lv_label_set_text(btn_label, "TAP ME");
    lv_obj_center(btn_label);

    lv_obj_add_event_cb(btn, on_button_click, LV_EVENT_CLICKED, nullptr);
}

}  // namespace

int main(int argc, char **argv) {
    const char *fb_dev = (argc > 1) ? argv[1] : "/dev/fb0";
    const char *touch_dev = (argc > 2) ? argv[2] : "/dev/input/event0";

    signal(SIGINT, on_signal);
    signal(SIGTERM, on_signal);
    signal(SIGPIPE, SIG_IGN);

    lv_init();
    lv_tick_set_cb(tick_get_ms);

    lv_display_t *disp = lv_linux_fbdev_create();
    if (disp == nullptr) {
        fprintf(stderr, "ui_lvgl: cannot create framebuffer display\n");
        return 1;
    }
    if (lv_linux_fbdev_set_file(disp, fb_dev) != LV_RESULT_OK) {
        fprintf(stderr, "ui_lvgl: cannot open framebuffer %s\n", fb_dev);
        return 1;
    }
    lv_display_set_default(disp);

    lv_indev_t *touch = lv_evdev_create(LV_INDEV_TYPE_POINTER, touch_dev);
    if (touch == nullptr) {
        fprintf(stderr, "ui_lvgl: cannot open touch device %s, display only\n",
                touch_dev);
    }

    build_ui();
    printf("ui_lvgl: running, fb=%s touch=%s\n", fb_dev,
           touch != nullptr ? touch_dev : "none");
    fflush(stdout);

    while (g_quit == 0) {
        uint32_t idle_ms = lv_timer_handler();
        if (idle_ms == LV_NO_TIMER_READY || idle_ms > 20u) {
            idle_ms = 20u;
        }
        usleep(idle_ms * 1000u);
    }

    printf("ui_lvgl: exit\n");
    lv_deinit();
    return 0;
}
