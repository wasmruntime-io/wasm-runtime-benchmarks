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
RUNTIMES_DIR="$SCRIPT_DIR"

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
        x86_64) ARCH_SUFFIX="linux-amd64" ;;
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
    
    # Remove 'v' prefix if present
    VERSION_CLEAN=${version#v}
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
    tar -xzf "$TEMP_FILE" -C "$target_dir" --strip-components=1
    
    # Verify binary exists
    if [[ ! -f "$target_dir/bin/wasmer" ]]; then
        log_error "Wasmer binary not found in archive"
        rm -rf "$TEMP_DIR" "$target_dir"
        return 1
    fi
    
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
        x86_64) ARCH_SUFFIX="x86_64" ;;
        aarch64|arm64) ARCH_SUFFIX="aarch64" ;;
        *) log_error "Unsupported architecture: $ARCH"; return 1 ;;
    esac
    
    # WasmEdge uses different version format (e.g., 0.14.1)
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
    tar -xzf "$TEMP_FILE" -C "$target_dir" --strip-components=1
    
    # Verify binary exists
    if [[ ! -f "$target_dir/bin/wasmedge" ]]; then
        log_error "WasmEdge binary not found in archive"
        rm -rf "$TEMP_DIR" "$target_dir"
        return 1
    fi
    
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
    
    if [[ -d "$target_dir" && -f "$target_dir/iwasm" ]]; then
        log_info "WAMR ${version} already downloaded at $target_dir"
        return 0
    fi
    
    log_step "Downloading WAMR ${version}..."
    
    # Detect architecture
    ARCH=$(uname -m)
    case $ARCH in
        x86_64) ARCH_SUFFIX="x86_64" ;;
        aarch64|arm64) ARCH_SUFFIX="aarch64" ;;
        *) log_error "Unsupported architecture: $ARCH"; return 1 ;;
    esac
    
    OS=$(uname -s | tr '[:upper:]' '[:lower:]')
    VERSION_CLEAN=${version#WAMR-}
    # WAMR releases use format like WAMR-1.2.2
    URL="${GITHUB_PROXY}https://github.com/bytecodealliance/wasm-micro-runtime/releases/download/${version}/wamr-${VERSION_CLEAN}-${OS}-${ARCH_SUFFIX}.tar.gz"
    
    TEMP_DIR=$(mktemp -d)
    TEMP_FILE="$TEMP_DIR/wamr.tar.gz"
    
    log_info "  URL: $URL"
    
    if ! curl -L -f -o "$TEMP_FILE" "$URL"; then
        log_error "Failed to download WAMR ${version}"
        rm -rf "$TEMP_DIR"
        return 1
    fi
    
    mkdir -p "$target_dir"
    tar -xzf "$TEMP_FILE" -C "$target_dir" --strip-components=1
    
    # WAMR binary is typically in bin/ subdirectory or root
    if [[ -f "$target_dir/bin/iwasm" ]]; then
        # Binary is in bin/
        chmod +x "$target_dir/bin/iwasm"
    elif [[ -f "$target_dir/iwasm" ]]; then
        # Binary is in root
        chmod +x "$target_dir/iwasm"
    else
        log_error "WAMR binary (iwasm) not found in archive"
        rm -rf "$TEMP_DIR" "$target_dir"
        return 1
    fi
    
    rm -rf "$TEMP_DIR"
    
    log_info "✓ WAMR ${version} downloaded to $target_dir"
    return 0
}

# =============================================================================
# Download Wasmi
# =============================================================================

download_wasmi() {
    local version=$1
    local target_dir="$RUNTIMES_DIR/wasmi-${version}"
    
    if [[ -d "$target_dir" && -f "$target_dir/wasmi" ]]; then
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
    
    if ! curl -L -f -o "$TEMP_FILE" "$URL"; then
        log_error "Failed to download Wasmi ${version}"
        rm -rf "$TEMP_DIR"
        return 1
    fi
    
    mkdir -p "$target_dir"
    tar -xzf "$TEMP_FILE" -C "$target_dir" --strip-components=1
    
    # Verify binary exists
    if [[ ! -f "$target_dir/wasmi" ]]; then
        log_error "Wasmi binary not found in archive"
        rm -rf "$TEMP_DIR" "$target_dir"
        return 1
    fi
    
    chmod +x "$target_dir/wasmi"
    rm -rf "$TEMP_DIR"
    
    log_info "✓ Wasmi ${version} downloaded to $target_dir"
    return 0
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

