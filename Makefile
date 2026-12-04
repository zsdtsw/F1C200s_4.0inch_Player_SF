# F1C200s_4.0inch_Player_SF 构建
#
# 用法：
#   make                      编译，产物写 ../_output_/ui_lvgl
#   make -j4                  并行编译
#   make clean                删除 ../_build_
#   CROSS_COMPILE=<prefix>    指定交叉编译工具链前缀
#   ARM_ARCH="-march=... "    指定目标架构参数
#
# 中间文件全部放在 SF_project/_build_，产物只放 SF_project/_output_。

PROJECT_DIR := $(patsubst %/,%,$(dir $(abspath $(lastword $(MAKEFILE_LIST)))))
SF_DIR      := $(abspath $(PROJECT_DIR)/..)

BUILD_DIR   := $(SF_DIR)/_build_
OBJ_DIR     := $(BUILD_DIR)/obj
OUT_DIR     := $(SF_DIR)/_output_
TARGET      := $(OUT_DIR)/ui_lvgl

LVGL_DIR    := $(PROJECT_DIR)/thirdPart/src/lvgl_9.5.0
CFG_DIR     := $(PROJECT_DIR)/thirdPart/cfg

TOOLCHAIN_BIN ?= $(abspath $(PROJECT_DIR)/../../toolchain/gcc-linaro-7.4.1-2019.02-x86_64_arm-linux-gnueabi/bin)
CROSS_COMPILE ?= $(TOOLCHAIN_BIN)/arm-linux-gnueabi-

CC  := $(CROSS_COMPILE)gcc
CXX := $(CROSS_COMPILE)g++

# 默认使用工具链自身的架构设定。需要 ARMv5 目标时改成：
#   ARM_ARCH="-march=armv5te -mtune=arm926ej-s -mfloat-abi=soft"
ARM_ARCH ?=
OPT      ?= -O2 -g

COMMON_FLAGS := $(ARM_ARCH) $(OPT) -Wall \
                -I$(CFG_DIR) \
                -I$(LVGL_DIR) \
                -DLV_CONF_INCLUDE_SIMPLE

CFLAGS   := $(COMMON_FLAGS) -std=gnu99
CXXFLAGS := $(COMMON_FLAGS) -std=c++11 -fno-exceptions -fno-rtti

# main.cpp 不依赖 C++ 运行库，因此链接用 C 驱动，避免引入 libstdc++。
LDFLAGS  := $(ARM_ARCH)
LDLIBS   := -lm -lpthread

LVGL_SRCS := $(shell find $(LVGL_DIR)/src -name '*.c' 2>/dev/null | sort)
APP_SRCS  := $(PROJECT_DIR)/main.cpp

ifeq ($(strip $(LVGL_SRCS)),)
$(error 未找到 LVGL 源码，请先执行 ./build.sh 拉取第三方资源)
endif

LVGL_OBJS := $(patsubst $(LVGL_DIR)/%.c,$(OBJ_DIR)/lvgl/%.o,$(LVGL_SRCS))
APP_OBJS  := $(OBJ_DIR)/app/main.o
OBJS      := $(LVGL_OBJS) $(APP_OBJS)
DEPS      := $(OBJS:.o=.d)

all: $(TARGET)

$(TARGET): $(OBJS) | $(OUT_DIR)
	$(CC) $(LDFLAGS) -o $@ $(OBJS) $(LDLIBS)

$(OBJ_DIR)/lvgl/%.o: $(LVGL_DIR)/%.c
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) -MMD -MP -c $< -o $@

$(OBJ_DIR)/app/main.o: $(PROJECT_DIR)/main.cpp
	@mkdir -p $(dir $@)
	$(CXX) $(CXXFLAGS) -MMD -MP -c $< -o $@

$(OUT_DIR):
	mkdir -p $@

clean:
	rm -rf $(BUILD_DIR)

.PHONY: all clean

-include $(DEPS)
