#!/bin/bash
set -e

# ================= 配置 =================
VERSION="2.4.4"
TAG="WAMR-${VERSION}"
DIR="runtimes"
TARGET_BIN="$DIR/iwasm-${TAG}"
GH_PROXY="https://mirror.ghproxy.com/"

mkdir -p "$DIR"

log_info() { echo -e "\033[32m[INFO]\033[0m $1"; }
log_err()  { echo -e "\033[31m[ERROR]\033[0m $1"; }
log_warn() { echo -e "\033[33m[WARN]\033[0m $1"; }

# ================= 检查编译环境 =================
if ! command -v cmake &> /dev/null; then
    log_err "未找到 cmake。请运行: sudo apt install cmake build-essential"
    exit 1
fi

# ================= 编译逻辑 =================
log_info "正在下载 WAMR ${TAG} 源码..."

URL="${GH_PROXY}https://github.com/bytecodealliance/wasm-micro-runtime/archive/refs/tags/${TAG}.tar.gz"

# 如果还没下载好，再下载
if [ ! -f "wamr_src.tar.gz" ]; then
    curl -fL -o "wamr_src.tar.gz" "$URL"
fi

# 2. 解压 (关键修改：允许报错)
log_info "正在解压..."
rm -rf "wasm-micro-runtime-${TAG}"

# === 修改点：使用 || true 忽略 tar 的软链接错误 ===
if ! tar -xf "wamr_src.tar.gz" 2>/dev/null; then
    log_warn "解压过程中出现警告（通常是软链接失败），尝试忽略并继续..."
fi

# 3. 验证关键目录是否存在
SRC_DIR="wasm-micro-runtime-${TAG}/product-mini/platforms/linux"

if [ ! -d "$SRC_DIR" ]; then
    log_err "源码目录结构不完整，解压严重失败。"
    log_err "原因可能是文件系统不支持长路径或特殊字符。"
    log_err "建议：将本脚本移动到 /tmp 目录下运行试试。"
    exit 1
fi

cd "$SRC_DIR"

# 4. 创建构建目录
mkdir -p build
cd build

log_info "正在配置 CMake..."

cmake .. \
    -DWAMR_BUILD_INTERP=1 \
    -DWAMR_BUILD_FAST_INTERP=1 \
    -DWAMR_BUILD_AOT=1 \
    -DWAMR_BUILD_SIMD=1 \
    -DCMAKE_BUILD_TYPE=Release

log_info "正在编译 (make)..."
make -j $(nproc)

# 5. 安装
if [ -f "iwasm" ]; then
    cd ../../../../../
    mv "${SRC_DIR}/build/iwasm" "$TARGET_BIN"
    chmod +x "$TARGET_BIN"
    rm -rf "wasm-micro-runtime-${TAG}" "wamr_src.tar.gz"

    log_info "✅ WAMR 编译成功！"
    log_info "位置: $TARGET_BIN"
else
    log_err "编译失败，未生成 iwasm 文件。"
    exit 1
fi