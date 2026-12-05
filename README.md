# F1C200s_4.0inch_Player_SF

基于 F1C200s 的软件工程。

## 第三方资源

| 组件 | 版本 | 目录 |
|---|---|---|
| LVGL | v9.5.0 | `thirdPart/src/lvgl_9.5.0` |
| QuickJS | 2024-01-13 | `thirdPart/src/quickjs` |

LVGL 配置文件：`thirdPart/cfg/lv_conf.h`。

## 拉取资源并编译

```bash
./build.sh
```

脚本会：

- 测速选择 LVGL 源（GitHub / Gitee），按由快到慢的顺序尝试
- 下载 QuickJS 官方包并校验 SHA-256
- 删除源码中的 `.git`
- 资源已存在时跳过拉取，直接进入编译

常用选项：

```bash
./build.sh clean                # 删除 _build_ 与 _output_/ui_lvgl
FORCE=1 ./build.sh              # 强制重新拉取
PROBE_ONLY=1 ./build.sh         # 只测速，不下载
NO_BUILD=1 ./build.sh           # 只拉取资源，不编译
JOBS=4 ./build.sh               # 并行编译任务数，默认取 nproc
PROBE_TIMEOUT=10 ./build.sh     # 单个源测速超时，默认 15 秒
LVGL_REPO=... ./build.sh        # 指定 LVGL 源
QUICKJS_URL=... ./build.sh      # 指定 QuickJS 包地址
```

## 构建产物

| 项目 | 路径 |
|---|---|
| 中间文件 | `SF_project/_build_/` |
| 可执行文件 | `SF_project/_output_/ui_lvgl` |

也可以直接调用 `make`：

```bash
make -j4        # 编译，产物写 ../_output_/ui_lvgl
```

清理统一用 `./build.sh clean`，它会删除 `SF_project/_build_` 和 `SF_project/_output_/ui_lvgl`，
不提供 `make clean`。

默认工具链为 `toolchain/gcc-linaro-7.4.1-2019.02-x86_64_arm-linux-gnueabi/bin/arm-linux-gnueabi-`，
可用 `CROSS_COMPILE=<前缀>` 覆盖。该工具链按 ARMv7-A / Thumb-2 构建，产物用于编译验证；
若要在 ARM926EJ-S 上运行，需要用 ARMv5 工具链（`ARM_ARCH="-march=armv5te -mtune=arm926ej-s -mfloat-abi=soft"`
配合对应的 sysroot）。

## 运行

```bash
./ui_lvgl [framebuffer] [touch device]
# 默认 /dev/fb0 和 /dev/input/event0
```

触摸设备打不开时程序继续运行，只驱动显示。

`thirdPart/src/lvgl_9.5.0` 和 `thirdPart/src/quickjs` 由脚本生成，不纳入版本管理。

## 支持

本工程是本人利用业余时间摸索完成的，前后投入了不少时间和精力，也花了一些钱。如果它对你有所帮助，欢迎点个 Star；有余力的话，也可以扫码赞赏支持，让我有条件和动力继续维护下去。

当然，什么都不做也完全没有影响。工程完全开放，不搞任何隐藏付费，祝你使用愉快。

<div align="center">

| 微信 | 支付宝 |
|:---:|:---:|
| &nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;<img src="asset_for_README/pay_to_shemesh-weixin.jpg" width="220" alt="微信收款码">&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp; | &nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;<img src="asset_for_README/pay_to_shemesh-zhifubao.jpg" width="220" alt="支付宝收款码">&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp; |

</div>

