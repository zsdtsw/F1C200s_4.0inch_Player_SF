#!/usr/bin/env bash
# 拉取 F1C200s_4.0inch_Player_SF 的第三方资源并编译 demo。
#
# 资源：
#   LVGL v9.5.0          -> thirdPart/src/lvgl_9.5.0
#   QuickJS 2024-01-13   -> thirdPart/src/quickjs
#
# 用法：
#   ./build.sh                      # 拉取缺失资源，然后编译
#   ./build.sh clean                # 删除 _build_ 与 _output_/ui_lvgl
#   FORCE=1 ./build.sh              # 强制重新拉取
#   PROBE_ONLY=1 ./build.sh         # 只测速，不下载
#   NO_BUILD=1 ./build.sh           # 只拉取资源，不编译
#   JOBS=4 ./build.sh               # 并行编译任务数
#   LVGL_REPO=... ./build.sh        # 指定 LVGL 源，跳过测速
#   QUICKJS_URL=... ./build.sh      # 指定 QuickJS 包地址
#   CROSS_COMPILE=... ./build.sh    # 指定工具链前缀
#
# 可用环境变量：
#   LVGL_REPO / PROBE_TIMEOUT / RETRIES / FORCE / PROBE_ONLY
#   QUICKJS_URL / QUICKJS_SHA256
#   NO_BUILD / JOBS / CROSS_COMPILE

set -euo pipefail

LVGL_TAG="v9.5.0"
LVGL_MIRRORS=(
    "https://github.com/lvgl/lvgl.git"
    "https://gitee.com/mirrors/lvgl.git"
)

QUICKJS_VERSION="2024-01-13"
QUICKJS_URL="${QUICKJS_URL:-https://bellard.org/quickjs/quickjs-${QUICKJS_VERSION}.tar.xz}"
QUICKJS_SHA256="${QUICKJS_SHA256:-3c4bf8f895bfa54beb486c8d1218112771ecfc5ac3be1036851ef41568212e03}"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
THIRDPART_DIR="$ROOT_DIR/thirdPart"
LVGL_DIR="$THIRDPART_DIR/src/lvgl_9.5.0"
QUICKJS_DIR="$THIRDPART_DIR/src/quickjs"
SF_DIR="$(cd "$ROOT_DIR/.." && pwd)"
BUILD_DIR="$SF_DIR/_build_"
IMAGE="$SF_DIR/_output_/ui_lvgl"

RETRIES="${RETRIES:-3}"
PROBE_TIMEOUT="${PROBE_TIMEOUT:-15}"
FORCE="${FORCE:-0}"
PROBE_ONLY="${PROBE_ONLY:-0}"
NO_BUILD="${NO_BUILD:-0}"
JOBS="${JOBS:-$(nproc 2>/dev/null || echo 2)}"
DEFAULT_CROSS="$ROOT_DIR/../../toolchain/gcc-linaro-7.4.1-2019.02-x86_64_arm-linux-gnueabi/bin/arm-linux-gnueabi-"

log() { printf '[build.sh] %s\n' "$*" >&2; }
die() { printf '[build.sh] 错误：%s\n' "$*" >&2; exit 1; }

clean_build() {
    local removed=0

    if [ -d "$BUILD_DIR" ]; then
        rm -rf "$BUILD_DIR"
        log "已删除：$BUILD_DIR"
        removed=1
    fi
    if [ -e "$IMAGE" ]; then
        rm -f "$IMAGE"
        log "已删除：$IMAGE"
        removed=1
    fi

    if [ "$removed" = "1" ]; then
        log "清理完成"
    else
        log "没有需要清理的产物"
    fi
}

case "${1:-build}" in
    build)
        ;;
    clean)
        clean_build
        exit 0
        ;;
    *)
        die "未知命令：$1（可用：build、clean）"
        ;;
esac

command -v git >/dev/null 2>&1 || die "未找到 git"
command -v tar >/dev/null 2>&1 || die "未找到 tar"
command -v sha256sum >/dev/null 2>&1 || die "未找到 sha256sum"
command -v curl >/dev/null 2>&1 || command -v wget >/dev/null 2>&1 || die "未找到 curl 或 wget"

if [ -n "${LVGL_REPO:-}" ]; then
    LVGL_MIRRORS=("$LVGL_REPO")
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

rank_mirrors() {
    local label="$1"
    local tag="$2"
    shift 2
    local url start end ms
    local -a ranked=()

    for url in "$@"; do
        log "测速 $label：$url"
        start=$(date +%s%N)
        if GIT_TERMINAL_PROMPT=0 timeout "$PROBE_TIMEOUT" \
            git ls-remote --exit-code --tags "$url" "refs/tags/$tag" >/dev/null 2>&1; then
            end=$(date +%s%N)
            ms=$(( (end - start) / 1000000 ))
            log "  ${ms} ms，可用"
            ranked+=("${ms}|${url}")
        else
            log "  不可用（超时或缺少 $tag）"
        fi
    done

    if [ "${#ranked[@]}" -gt 0 ]; then
        printf '%s\n' "${ranked[@]}" | sort -t'|' -n -k1,1 | cut -d'|' -f2-
    fi
}

download_file() {
    local url="$1"
    local dest="$2"

    if command -v curl >/dev/null 2>&1; then
        curl -fL --retry 3 --connect-timeout 15 -o "$dest" "$url"
    else
        wget -O "$dest" --tries=3 "$url"
    fi
}

check_url() {
    local url="$1"

    if command -v curl >/dev/null 2>&1; then
        curl -fsSI --connect-timeout 10 "$url" >/dev/null 2>&1
    else
        wget --spider -q --tries=1 "$url" >/dev/null 2>&1
    fi
}

verify_lvgl() {
    [ -f "$LVGL_DIR/lvgl.h" ] || return 1
    [ -f "$LVGL_DIR/lv_version.h" ] || return 1
    grep -q '^#define LVGL_VERSION_MAJOR 9$' "$LVGL_DIR/lv_version.h" || return 1
    grep -q '^#define LVGL_VERSION_MINOR 5$' "$LVGL_DIR/lv_version.h" || return 1
    grep -q '^#define LVGL_VERSION_PATCH 0$' "$LVGL_DIR/lv_version.h" || return 1
}

fetch_lvgl() {
    local repo attempt
    local -a sorted=()

    if [ "$FORCE" != "1" ] && verify_lvgl; then
        log "LVGL 已存在，跳过"
        return 0
    fi

    mapfile -t sorted < <(rank_mirrors "LVGL" "$LVGL_TAG" "${LVGL_MIRRORS[@]}")
    if [ "${#sorted[@]}" -eq 0 ]; then
        log "LVGL 测速无可用源，按候选顺序尝试"
        sorted=("${LVGL_MIRRORS[@]}")
    fi

    for repo in "${sorted[@]}"; do
        for attempt in $(seq 1 "$RETRIES"); do
            rm -rf "$LVGL_DIR"
            mkdir -p "$(dirname "$LVGL_DIR")"
            log "拉取 LVGL：$repo ($LVGL_TAG)，第 $attempt/$RETRIES 次"
            if GIT_TERMINAL_PROMPT=0 git clone --depth 1 --single-branch --branch "$LVGL_TAG" "$repo" "$LVGL_DIR"; then
                find "$LVGL_DIR" -name .git -prune -exec rm -rf {} +
                if verify_lvgl; then
                    log "LVGL $LVGL_TAG 就绪"
                    return 0
                fi
                log "LVGL 版本校验失败，切换下一个源"
                rm -rf "$LVGL_DIR"
                break
            fi
            rm -rf "$LVGL_DIR"
            if [ "$attempt" -lt "$RETRIES" ]; then
                sleep 5
            fi
        done
    done

    die "LVGL 拉取失败"
}

fetch_quickjs() {
    local tarball="$TMP_DIR/quickjs.tar.xz"
    local extract_dir="$TMP_DIR/quickjs-extract"

    if [ "$FORCE" != "1" ] && [ -f "$QUICKJS_DIR/quickjs.h" ] && [ -f "$QUICKJS_DIR/VERSION" ]; then
        if [ "$(cat "$QUICKJS_DIR/VERSION")" = "$QUICKJS_VERSION" ]; then
            log "QuickJS 已存在，跳过"
            return 0
        fi
    fi

    log "下载 QuickJS $QUICKJS_VERSION"
    download_file "$QUICKJS_URL" "$tarball"
    echo "$QUICKJS_SHA256  $tarball" | sha256sum -c - >/dev/null || die "QuickJS 校验失败"

    mkdir -p "$extract_dir"
    tar -xf "$tarball" -C "$extract_dir"
    [ -f "$extract_dir/quickjs-$QUICKJS_VERSION/quickjs.h" ] || die "QuickJS 包结构不符合预期"

    rm -rf "$QUICKJS_DIR"
    mkdir -p "$QUICKJS_DIR"
    cp -a "$extract_dir/quickjs-$QUICKJS_VERSION/." "$QUICKJS_DIR/"
    [ "$(cat "$QUICKJS_DIR/VERSION")" = "$QUICKJS_VERSION" ] || die "QuickJS 版本校验失败"

    log "QuickJS $QUICKJS_VERSION 就绪"
}

if [ "$PROBE_ONLY" = "1" ]; then
    mapfile -t LVGL_SORTED < <(rank_mirrors "LVGL" "$LVGL_TAG" "${LVGL_MIRRORS[@]}")
    if [ "${#LVGL_SORTED[@]}" -gt 0 ]; then
        log "LVGL 选用：${LVGL_SORTED[0]}"
    else
        log "LVGL 没有可用源"
    fi

    log "QuickJS 源：$QUICKJS_URL"
    if check_url "$QUICKJS_URL"; then
        log "QuickJS 源可用"
    else
        die "QuickJS 源不可用"
    fi

    log "测速完成（PROBE_ONLY），未下载"
    exit 0
fi

finish() {
    log "第三方资源就绪"
}

build_app() {
    local cross="${CROSS_COMPILE:-$DEFAULT_CROSS}"

    if [ "$NO_BUILD" = "1" ]; then
        log "NO_BUILD=1，跳过编译"
        return 0
    fi

    command -v make >/dev/null 2>&1 || die "未找到 make"
    [ -x "${cross}gcc" ] || die "未找到交叉编译器：${cross}gcc"

    log "编译：make -j$JOBS，工具链 ${cross}"
    make -C "$ROOT_DIR" -j"$JOBS" CROSS_COMPILE="$cross" || die "编译失败"

    [ -s "$IMAGE" ] || die "产物不存在：$IMAGE"
    log "产物就绪：$IMAGE"
}

mkdir -p "$THIRDPART_DIR/cfg" "$THIRDPART_DIR/src"
fetch_lvgl
fetch_quickjs
finish
build_app
