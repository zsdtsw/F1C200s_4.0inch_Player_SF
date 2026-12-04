# F1C200s_4.0inch_Player_SF

基于 F1C200s 的软件工程。

## 第三方资源

| 组件 | 版本 | 目录 |
|---|---|---|
| LVGL | v9.5.0 | `thirdPart/src/lvgl_9.5.0` |
| QuickJS | 2024-01-13 | `thirdPart/src/quickjs` |

LVGL 配置文件：`thirdPart/cfg/lv_conf.h`。

## 拉取资源

```bash
./build.sh
```

当前版本负责拉取第三方源码，编译流程后续补充。脚本会：

- 测速选择 LVGL 源（GitHub / Gitee），按由快到慢的顺序尝试
- 下载 QuickJS 官方包并校验 SHA-256
- 删除源码中的 `.git`

常用选项：

```bash
FORCE=1 ./build.sh              # 强制重新拉取
PROBE_ONLY=1 ./build.sh         # 只测速，不下载
PROBE_TIMEOUT=10 ./build.sh     # 单个源测速超时，默认 15 秒
LVGL_REPO=... ./build.sh        # 指定 LVGL 源
QUICKJS_URL=... ./build.sh      # 指定 QuickJS 包地址
```

`thirdPart/src/lvgl_9.5.0` 和 `thirdPart/src/quickjs` 由脚本生成，不纳入版本管理。
