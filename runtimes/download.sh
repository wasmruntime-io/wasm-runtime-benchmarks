#!/bin/bash
# =============================================================================
# Wasm Runtime Download Script
# 
# Downloads specific versions of Wasm runtimes for version isolation.
# This enables comparing different runtime versions side-by-side.
# =============================================================================

set -e


SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VERSIONS_FILE="$SCRIPT_DIR/versions.json"
RUNTIMES_DIR="$SCRIPT_DIR/runtimes"

# GitHub proxy for faster downloads
GITHUB_PROXY="https://ghproxy.net/"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_step() {
    echo -e "${BLUE}[STEP]${NC} $1"
}

# =============================================================================
# Check Prerequisites
# =============================================================================

check_prerequisites() {
    log_info "Checking prerequisites..."
    
    if ! command -v curl &> /dev/null; then
        log_error "curl is required. Install with: sudo apt install curl"
        exit 1
    fi
    
    if ! command -v tar &> /dev/null; then
        log_error "tar is required. Install with: sudo apt install tar"
        exit 1
    fi
    
    if ! command -v jq &> /dev/null; then
        log_warn "jq not found. Will parse JSON manually."
    fi
    
    log_info "Prerequisites check complete."
}

# =============================================================================
# Parse versions.json
# =============================================================================

get_version() {
    local runtime=$1
    if command -v jq &> /dev/null; then
        jq -r ".$runtime" "$VERSIONS_FILE" 2>/dev/null || echo ""
    else
        # Fallback: simple grep
        grep -o "\"$runtime\": \"[^\"]*\"" "$VERSIONS_FILE" | cut -d'"' -f4 || echo ""
    fi
}

# =============================================================================
# Download Wasmtime
# =============================================================================

download_wasmtime() {
    local version=$1
    local target_dir="$RUNTIMES_DIR/wasmtime-${version}"
    
    if [[ -d "$target_dir" && -f "$target_dir/wasmtime" ]]; then
        log_info "Wasmtime ${version} already downloaded at $target_dir"
        return 0
    fi
    
    log_step "Downloading Wasmtime ${version}..."
    
    # Detect architecture
    ARCH=$(uname -m)
    case $ARCH in
        x86_64) ARCH_SUFFIX="x86_64-linux" ;;
        aarch64|arm64) ARCH_SUFFIX="aarch64-linux" ;;
        *) log_error "Unsupported architecture: $ARCH"; return 1 ;;
    esac
    
    # Keep version with 'v' prefix for filename
    URL="${GITHUB_PROXY}https://github.com/bytecodealliance/wasmtime/releases/download/${version}/wasmtime-${version}-${ARCH_SUFFIX}.tar.xz"
    
    TEMP_DIR=$(mktemp -d)
    TEMP_FILE="$TEMP_DIR/wasmtime.tar.xz"
    
    log_info "  URL: $URL"
    
    if ! curl -L -f -o "$TEMP_FILE" "$URL"; then
        log_error "Failed to download Wasmtime ${version}"
        rm -rf "$TEMP_DIR"
        return 1
    fi
    
    mkdir -p "$target_dir"
    tar -xf "$TEMP_FILE" -C "$target_dir" --strip-components=1
    
    # Verify binary exists
    if [[ ! -f "$target_dir/wasmtime" ]]; then
        log_error "Wasmtime binary not found in archive"
        rm -rf "$TEMP_DIR" "$target_dir"
        return 1
    fi
    
    chmod +x "$target_dir/wasmtime"
    rm -rf "$TEMP_DIR"
    
    log_info "✓ Wasmtime ${version} downloaded to $target_dir"
    return 0
}

# =============================================================================
# Download Wasmer
# =============================================================================

download_wasmer() {
    local version=$1
    local target_dir="$RUNTIMES_DIR/wasmer-${version}"
    
    if [[ -d "$target_dir" && -f "$target_dir/bin/wasmer" ]]; then
        log_info "Wasmer ${version} already downloaded at $target_dir"
        return 0
    fi
    
    log_step "Downloading Wasmer ${version}..."
    
    # Detect architecture
    ARCH=$(uname -m)
    case $ARCH in
        x86_64) ARCH_SUFFIX="linux-amd64" ;;
        aarch64|arm64) ARCH_SUFFIX="linux-aarch64" ;;
        *) log_error "Unsupported architecture: $ARCH"; return 1 ;;
    esac
    
    # Wasmer uses wasmer-linux-amd64.tar.gz format
    URL="${GITHUB_PROXY}https://github.com/wasmerio/wasmer/releases/download/${version}/wasmer-${ARCH_SUFFIX}.tar.gz"
    
    TEMP_DIR=$(mktemp -d)
    TEMP_FILE="$TEMP_DIR/wasmer.tar.gz"
    
    log_info "  URL: $URL"
    
    if ! curl -L -f -o "$TEMP_FILE" "$URL"; then
        log_error "Failed to download Wasmer ${version}"
        rm -rf "$TEMP_DIR"
        return 1
    fi
    
    mkdir -p "$target_dir"
    EXTRACT_DIR="$TEMP_DIR/wasmer_extract"
    mkdir -p "$EXTRACT_DIR"
    tar -xzf "$TEMP_FILE" -C "$EXTRACT_DIR"
    
    # Find wasmer binary (could be in bin/ or root)
    WASMER_BIN=$(find "$EXTRACT_DIR" -name wasmer -type f | head -1)
    if [[ -z "$WASMER_BIN" ]]; then
        log_error "Wasmer binary not found in archive"
        rm -rf "$TEMP_DIR" "$target_dir"
        return 1
    fi
    
    # Copy to target directory structure
    mkdir -p "$target_dir/bin"
    cp "$WASMER_BIN" "$target_dir/bin/wasmer"
    chmod +x "$target_dir/bin/wasmer"
    rm -rf "$TEMP_DIR"
    
    log_info "✓ Wasmer ${version} downloaded to $target_dir"
    return 0
}

# =============================================================================
# Download WasmEdge
# =============================================================================

download_wasmedge() {
    local version=$1
    local target_dir="$RUNTIMES_DIR/wasmedge-${version}"
    
    if [[ -d "$target_dir" && -f "$target_dir/bin/wasmedge" ]]; then
        log_info "WasmEdge ${version} already downloaded at $target_dir"
        return 0
    fi
    
    log_step "Downloading WasmEdge ${version}..."
    
    # Detect architecture
    ARCH=$(uname -m)
    case $ARCH in
        x86_64) ARCH_SUFFIX="manylinux2014_x86_64" ;;
        aarch64|arm64) ARCH_SUFFIX="manylinux2014_aarch64" ;;
        *) log_error "Unsupported architecture: $ARCH"; return 1 ;;
    esac
    
    # WasmEdge uses different version format (e.g., 0.14.1) - no 'v' prefix in tag
    VERSION_CLEAN=${version#v}
    URL="${GITHUB_PROXY}https://github.com/WasmEdge/WasmEdge/releases/download/${version}/WasmEdge-${VERSION_CLEAN}-${ARCH_SUFFIX}.tar.gz"
    
    TEMP_DIR=$(mktemp -d)
    TEMP_FILE="$TEMP_DIR/wasmedge.tar.gz"
    
    log_info "  URL: $URL"
    
    if ! curl -L -f -o "$TEMP_FILE" "$URL"; then
        log_error "Failed to download WasmEdge ${version}"
        rm -rf "$TEMP_DIR"
        return 1
    fi
    
    mkdir -p "$target_dir"
    EXTRACT_DIR="$TEMP_DIR/wasmedge_extract"
    mkdir -p "$EXTRACT_DIR"
    tar -xzf "$TEMP_FILE" -C "$EXTRACT_DIR"
    
    # Find wasmedge binary (could be in WasmEdge-*/bin/ or elsewhere)
    WASMEDGE_BIN=$(find "$EXTRACT_DIR" -name wasmedge -type f | head -1)
    if [[ -z "$WASMEDGE_BIN" ]]; then
        log_error "WasmEdge binary not found in archive"
        rm -rf "$TEMP_DIR" "$target_dir"
        return 1
    fi
    
    # Copy to target directory structure
    mkdir -p "$target_dir/bin"
    cp "$WASMEDGE_BIN" "$target_dir/bin/wasmedge"
    chmod +x "$target_dir/bin/wasmedge"
    rm -rf "$TEMP_DIR"
    
    log_info "✓ WasmEdge ${version} downloaded to $target_dir"
    return 0
}

# =============================================================================
# Download wazero
# =============================================================================

download_wazero() {
    local version=$1
    local target_dir="$RUNTIMES_DIR/wazero-${version}"
    
    if [[ -d "$target_dir" && -f "$target_dir/wazero" ]]; then
        log_info "wazero ${version} already downloaded at $target_dir"
        return 0
    fi
    
    log_step "Downloading wazero ${version}..."
    
    # Detect architecture
    ARCH=$(uname -m)
    case $ARCH in
        x86_64) ARCH_SUFFIX="amd64" ;;
        aarch64|arm64) ARCH_SUFFIX="arm64" ;;
        *) log_error "Unsupported architecture: $ARCH"; return 1 ;;
    esac
    
    OS=$(uname -s | tr '[:upper:]' '[:lower:]')
    VERSION_CLEAN=${version#v}
    URL="${GITHUB_PROXY}https://github.com/aspect-build/wazero/releases/download/${version}/wazero_${VERSION_CLEAN}_${OS}_${ARCH_SUFFIX}.tar.gz"
    
    TEMP_DIR=$(mktemp -d)
    TEMP_FILE="$TEMP_DIR/wazero.tar.gz"
    
    log_info "  URL: $URL"
    
    if ! curl -L -f -o "$TEMP_FILE" "$URL"; then
        log_error "Failed to download wazero ${version}"
        rm -rf "$TEMP_DIR"
        return 1
    fi
    
    mkdir -p "$target_dir"
    tar -xzf "$TEMP_FILE" -C "$target_dir"
    
    # Verify binary exists
    if [[ ! -f "$target_dir/wazero" ]]; then
        log_error "wazero binary not found in archive"
        rm -rf "$TEMP_DIR" "$target_dir"
        return 1
    fi
    
    chmod +x "$target_dir/wazero"
    rm -rf "$TEMP_DIR"
    
    log_info "✓ wazero ${version} downloaded to $target_dir"
    return 0
}

# =============================================================================
# Download Wasm3
# =============================================================================

download_wasm3() {
    local version=$1
    local target_dir="$RUNTIMES_DIR/wasm3-${version}"
    
    if [[ -d "$target_dir" && -f "$target_dir/wasm3" ]]; then
        log_info "Wasm3 ${version} already downloaded at $target_dir"
        return 0
    fi
    
    log_step "Downloading Wasm3 ${version}..."
    
    # Detect architecture
    ARCH=$(uname -m)
    case $ARCH in
        x86_64) ARCH_SUFFIX="x86_64" ;;
        aarch64|arm64) ARCH_SUFFIX="arm64" ;;
        *) log_error "Unsupported architecture: $ARCH"; return 1 ;;
    esac
    
    OS=$(uname -s | tr '[:upper:]' '[:lower:]')
    VERSION_CLEAN=${version#v}
    URL="${GITHUB_PROXY}https://github.com/wasm3/wasm3/releases/download/${version}/wasm3-${OS}-${ARCH_SUFFIX}.tar.gz"
    
    TEMP_DIR=$(mktemp -d)
    TEMP_FILE="$TEMP_DIR/wasm3.tar.gz"
    
    log_info "  URL: $URL"
    
    if ! curl -L -f -o "$TEMP_FILE" "$URL"; then
        log_error "Failed to download Wasm3 ${version}"
        rm -rf "$TEMP_DIR"
        return 1
    fi
    
    mkdir -p "$target_dir"
    tar -xzf "$TEMP_FILE" -C "$target_dir" --strip-components=1
    
    # Verify binary exists
    if [[ ! -f "$target_dir/wasm3" ]]; then
        log_error "Wasm3 binary not found in archive"
        rm -rf "$TEMP_DIR" "$target_dir"
        return 1
    fi
    
    chmod +x "$target_dir/wasm3"
    rm -rf "$TEMP_DIR"
    
    log_info "✓ Wasm3 ${version} downloaded to $target_dir"
    return 0
}

# =============================================================================
# Download WAMR (WebAssembly Micro Runtime)
# =============================================================================

download_wamr() {
    local version=$1
    local target_dir="$RUNTIMES_DIR/wamr-${version}"
    
    if [[ -f "$target_dir/iwasm" ]]; then
        log_info "WAMR ${version} already compiled at $target_dir"
        return 0
    fi
    
    log_step "Compiling WAMR ${version} from source..."
    
    # Check for cmake
    if ! command -v cmake &> /dev/null; then
        log_error "cmake not found. Please install: sudo apt install cmake build-essential"
        return 1
    fi
    
    VERSION_CLEAN=${version#WAMR-}
    TAG="$version"
    
    TEMP_DIR=$(mktemp -d)
    cd "$TEMP_DIR"
    
    # Download source code
    log_info "Downloading WAMR ${version} source code..."
    URL="${GITHUB_PROXY}https://github.com/bytecodealliance/wasm-micro-runtime/archive/refs/tags/${TAG}.tar.gz"
    TEMP_FILE="wamr_src.tar.gz"
    
    log_info "  URL: $URL"
    
    if ! curl -L -f -o "$TEMP_FILE" "$URL"; then
        log_error "Failed to download WAMR ${version} source code"
        cd - > /dev/null
        rm -rf "$TEMP_DIR"
        return 1
    fi
    
    # Extract source (ignore tar warnings about symlinks)
    log_info "Extracting source code..."
    rm -rf "wasm-micro-runtime-${TAG}"
    
    if ! tar -xf "$TEMP_FILE" 2>/dev/null; then
        log_warn "Extraction warnings (usually symlink issues), continuing..."
    fi
    
    # Verify source directory structure
    SRC_DIR="wasm-micro-runtime-${TAG}/product-mini/platforms/linux"
    
    if [ ! -d "$SRC_DIR" ]; then
        log_error "Source directory structure incomplete. Extraction may have failed."
        log_error "Possible causes: filesystem doesn't support long paths or special characters."
        log_error "Suggestion: try running from /tmp directory."
        cd - > /dev/null
        rm -rf "$TEMP_DIR"
        return 1
    fi
    
    cd "$SRC_DIR"
    
    # Create build directory
    mkdir -p build
    cd build
    
    log_info "Configuring CMake..."
    
    cmake .. \
        -DWAMR_BUILD_INTERP=1 \
        -DWAMR_BUILD_FAST_INTERP=1 \
        -DWAMR_BUILD_AOT=1 \
        -DWAMR_BUILD_SIMD=1 \
        -DCMAKE_BUILD_TYPE=Release
    
    if [ $? -ne 0 ]; then
        log_error "CMake configuration failed"
        cd - > /dev/null
        rm -rf "$TEMP_DIR"
        return 1
    fi
    
    log_info "Compiling (this may take a while)..."
    make -j $(nproc)
    
    if [ $? -ne 0 ]; then
        log_error "Compilation failed"
        cd - > /dev/null
        rm -rf "$TEMP_DIR"
        return 1
    fi
    
    # Install binary
    if [ -f "iwasm" ]; then
        mkdir -p "$target_dir"
        mv "iwasm" "$target_dir/iwasm"
        chmod +x "$target_dir/iwasm"
        
        # Clean up
        cd - > /dev/null
        rm -rf "$TEMP_DIR"
        
        log_info "✓ WAMR ${version} compiled successfully to $target_dir"
        return 0
    else
        log_error "Compilation failed: iwasm binary not found"
        cd - > /dev/null
        rm -rf "$TEMP_DIR"
        return 1
    fi
}


# ================= 1. 下载 WASI-SDK (新增) =================
do_wasi_sdk() {
    # 使用稳定版本 24
    local major_ver="24"
    local full_ver="24.0"
    local out_dir="$DIR/wasi-sdk-${major_ver}"

    # 检查 clang 是否存在，作为判断依据
    if [ -f "$out_dir/bin/clang" ]; then 
        echo "⏩ WASI-SDK $major_ver 已存在，跳过。"
        return
    fi

    log_info "正在下载 WASI-SDK ${major_ver} (约 150MB)..."

    # URL 规则: wasi-sdk-24.0-x86_64-linux.tar.gz
    local filename="wasi-sdk-${full_ver}-x86_64-linux.tar.gz"
    local url="${GH_PROXY}https://github.com/WebAssembly/wasi-sdk/releases/download/wasi-sdk-${major_ver}/${filename}"

    log_info "URL: $url"

    if curl -fL -o "temp_wasi_sdk.tar.gz" "$url"; then
        log_info "下载完成，正在解压..."
        # 解压
        if tar -xf "temp_wasi_sdk.tar.gz"; then
            # 解压出来的文件夹名字通常是 wasi-sdk-24.0-x86_64-linux
            # 我们把它重命名为标准目录 runtimes/wasi-sdk-24
            if [ -d "wasi-sdk-${full_ver}-x86_64-linux" ]; then
                rm -rf "$out_dir" # 清理旧的
                mv "wasi-sdk-${full_ver}-x86_64-linux" "$out_dir"
                rm "temp_wasi_sdk.tar.gz"
                log_info "✅ WASI-SDK 安装成功！位置: $out_dir"
            else
                log_err "解压成功但未找到预期文件夹。"
            fi
        else
            log_err "解压失败，文件可能损坏。"
        fi
    else
        log_err "WASI-SDK 下载失败 (404)。"
        rm -f "temp_wasi_sdk.tar.gz"
    fi
}

# ================= 2. 修复 Wazero (WERO) =================
do_wazero() {
    local tag="v1.9.0"
    local ver_num="1.9.0"
    local out="$DIR/wazero-${tag}"

    if [ -f "$out" ]; then echo "⏩ Wazero 已存在，跳过。"; return; fi

    log_info "正在下载 Wazero ${tag}..."

    # 自动处理 x86_64 -> amd64 映射
    local arch=$(uname -m)
    if [ "$arch" == "x86_64" ]; then arch="amd64"; elif [ "$arch" == "aarch64" ]; then arch="arm64"; fi

    local filename="wazero_${ver_num}_linux_${arch}.tar.gz"
    local url="${GH_PROXY}https://github.com/tetratelabs/wazero/releases/download/${tag}/${filename}"

    if curl -fL -o "temp_wazero.tar.gz" "$url"; then
        tar -xf "temp_wazero.tar.gz"
        if [ -f "wazero" ]; then
            mv wazero "$out"
            chmod +x "$out"
            rm "temp_wazero.tar.gz"
            log_info "✅ Wazero 下载成功！"
        else
            log_err "解压后没找到 wazero 文件"
        fi
    else
        log_err "Wazero 下载失败。"
        rm -f "temp_wazero.tar.gz"
    fi
}

# =============================================================================
# Download Wasmi
# =============================================================================

download_wasmi() {
    local version=$1
    local target_dir="$RUNTIMES_DIR/wasmi-${version}"
    local out="$target_dir/wasmi"
    
    if [[ -f "$out" ]]; then
        log_info "Wasmi ${version} already downloaded at $target_dir"
        return 0
    fi
    
    log_step "Downloading Wasmi ${version}..."
    
    # Detect architecture
    ARCH=$(uname -m)
    case $ARCH in
        x86_64) ARCH_SUFFIX="x86_64" ;;
        aarch64|arm64) ARCH_SUFFIX="aarch64" ;;
        *) log_error "Unsupported architecture: $ARCH"; return 1 ;;
    esac
    
    OS=$(uname -s | tr '[:upper:]' '[:lower:]')
    VERSION_CLEAN=${version#v}
    # Wasmi releases use format like v0.33.0
    URL="${GITHUB_PROXY}https://github.com/wasmi-labs/wasmi/releases/download/${version}/wasmi-${OS}-${ARCH_SUFFIX}.tar.gz"
    
    TEMP_DIR=$(mktemp -d)
    TEMP_FILE="$TEMP_DIR/wasmi.tar.gz"
    
    log_info "  URL: $URL"
    
    mkdir -p "$target_dir"
    
    # 先尝试下载预编译二进制
    if curl -L -f -o "$TEMP_FILE" "$URL"; then
        cd "$TEMP_DIR"
        tar -xzf "$TEMP_FILE"
        
        # 查找 wasmi 二进制文件
        local wasmi_path=""
        if [ -f "wasmi" ]; then
            wasmi_path="wasmi"
        elif [ -f "bin/wasmi" ]; then
            wasmi_path="bin/wasmi"
        else
            # 兜底查找
            wasmi_path=$(find . -name wasmi -type f | head -n 1)
        fi
        
        if [ -n "$wasmi_path" ] && [ -f "$wasmi_path" ]; then
            chmod +x "$wasmi_path"
            mv "$wasmi_path" "$out"
            cd - > /dev/null
            rm -rf "$TEMP_DIR"
            log_info "✓ Wasmi ${version} downloaded to $target_dir"
            return 0
        fi
        cd - > /dev/null
    fi
    
    # 如果下载失败或找不到二进制，回退到 cargo install（参考 a.sh）
    log_info "⚠️  预编译二进制下载失败，尝试使用 cargo install..."
    
    if command -v cargo &> /dev/null; then
        log_info "检测到 Cargo，正在尝试编译安装 wasmi_cli..."
        local build_dir="$TEMP_DIR/wasmi_build"
        if cargo install wasmi_cli --root "$build_dir"; then
            if [ -f "$build_dir/bin/wasmi_cli" ]; then
                mv "$build_dir/bin/wasmi_cli" "$out"
                chmod +x "$out"
                rm -rf "$TEMP_DIR"
                log_info "✅ Wasmi 编译安装成功！"
                return 0
            fi
        else
            log_error "Cargo 编译失败。"
        fi
    else
        log_error "未检测到 Rust (cargo)。无法自动安装 wasmi。"
        log_error "请手动安装: curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh"
        log_error "然后运行: cargo install wasmi_cli"
    fi
    
    rm -rf "$TEMP_DIR" "$target_dir"
    return 1
}

# =============================================================================
# Main
# =============================================================================

main() {
    echo "=============================================="
    echo "  Wasm Runtime Download Script"
    echo "=============================================="
    echo ""
    
    check_prerequisites
    
    if [[ ! -f "$VERSIONS_FILE" ]]; then
        log_error "versions.json not found: $VERSIONS_FILE"
        exit 1
    fi
    
    # Parse arguments
    if [[ "$1" == "--all" ]]; then
        # Download all runtimes from versions.json
        log_info "Downloading all runtimes from versions.json..."
        
        WASMTIME_VERSION=$(get_version "wasmtime")
        WASMER_VERSION=$(get_version "wasmer")
        WASMEDGE_VERSION=$(get_version "wasmedge")
        WAZERO_VERSION=$(get_version "wazero")
        WASM3_VERSION=$(get_version "wasm3")
        WAMR_VERSION=$(get_version "wamr")
        WASMI_VERSION=$(get_version "wasmi")
        
        [[ -n "$WASMTIME_VERSION" ]] && download_wasmtime "$WASMTIME_VERSION"
        [[ -n "$WASMER_VERSION" ]] && download_wasmer "$WASMER_VERSION"
        [[ -n "$WASMEDGE_VERSION" ]] && download_wasmedge "$WASMEDGE_VERSION"
        [[ -n "$WAZERO_VERSION" ]] && download_wazero "$WAZERO_VERSION"
        [[ -n "$WASM3_VERSION" ]] && download_wasm3 "$WASM3_VERSION"
        [[ -n "$WAMR_VERSION" ]] && download_wamr "$WAMR_VERSION"
        [[ -n "$WASMI_VERSION" ]] && download_wasmi "$WASMI_VERSION"
        
    elif [[ -n "$1" && -n "$2" ]]; then
        # Download specific runtime and version
        RUNTIME=$1
        VERSION=$2
        
        case $RUNTIME in
            wasmtime) download_wasmtime "$VERSION" ;;
            wasmer) download_wasmer "$VERSION" ;;
            wasmedge) download_wasmedge "$VERSION" ;;
            wazero) download_wazero "$VERSION" ;;
            wasm3) download_wasm3 "$VERSION" ;;
            wamr) download_wamr "$VERSION" ;;
            wasmi) download_wasmi "$VERSION" ;;
            *) log_error "Unknown runtime: $RUNTIME"; exit 1 ;;
        esac
    else
        echo "Usage:"
        echo "  $0 --all                                    # Download all from versions.json"
        echo "  $0 <runtime> <version>                      # Download specific runtime"
        echo ""
        echo "Examples:"
        echo "  $0 --all"
        echo "  $0 wasmtime v21.0.1"
        echo "  $0 wasmer v5.0.0"
        exit 1
    fi
    
    echo ""
    echo "=============================================="
    echo "  Download Complete!"
    echo "=============================================="
    echo ""
    echo "Downloaded runtimes:"
    ls -d "$RUNTIMES_DIR"/*-v* 2>/dev/null | while read dir; do
        echo "  ✓ $(basename "$dir")"
    done || echo "  (none)"
    echo ""
    echo "Next steps:"
    echo "  1. Update run_benchmark.py to use runtimes from these directories"
    echo "  2. Or use symlinks: ln -s runtimes/wasmtime-v21.0.1/wasmtime ~/.local/bin/wasmtime-v21"
}

main "$@"

