#!/bin/bash
# =============================================================================
# Wasm Runtime Installation Script
# 
# Installs all runtimes needed for benchmarking.
# Run on Ubuntu 22.04 LTS (or in Docker).
# =============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VERSIONS_FILE="$SCRIPT_DIR/versions.json"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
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

# =============================================================================
# Check Prerequisites
# =============================================================================

check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check curl
    if ! command -v curl &> /dev/null; then
        log_error "curl is required. Install with: sudo apt install curl"
        exit 1
    fi
    
    # Check cargo (for wasm compilation)
    if ! command -v cargo &> /dev/null; then
        log_warn "Rust/Cargo not found. Required for compiling test workloads."
        log_info "Install Rust: curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh"
    fi
    
    # Check Go (for wazero)
    if ! command -v go &> /dev/null; then
        log_warn "Go not found. Required for installing wazero."
    fi
    
    log_info "Prerequisites check complete."
}

# =============================================================================
# Install Wasmtime
# =============================================================================

install_wasmtime() {
    log_info "Installing Wasmtime..."
    
    if command -v wasmtime &> /dev/null; then
        current_version=$(wasmtime --version | head -1)
        log_info "Wasmtime already installed: $current_version"
        return 0
    fi
    
    curl https://wasmtime.dev/install.sh -sSf | bash
    
    # Add to PATH for current session
    export PATH="$HOME/.wasmtime/bin:$PATH"
    
    if command -v wasmtime &> /dev/null; then
        log_info "Wasmtime installed: $(wasmtime --version)"
    else
        log_error "Wasmtime installation failed"
        return 1
    fi
}

# =============================================================================
# Install Wasmer
# =============================================================================

install_wasmer() {
    log_info "Installing Wasmer..."
    
    if command -v wasmer &> /dev/null; then
        current_version=$(wasmer --version | head -1)
        log_info "Wasmer already installed: $current_version"
        return 0
    fi
    
    curl https://get.wasmer.io -sSfL | sh
    
    # Add to PATH for current session
    export PATH="$HOME/.wasmer/bin:$PATH"
    
    if command -v wasmer &> /dev/null; then
        log_info "Wasmer installed: $(wasmer --version)"
    else
        log_error "Wasmer installation failed"
        return 1
    fi
}

# =============================================================================
# Install WasmEdge
# =============================================================================

install_wasmedge() {
    log_info "Installing WasmEdge..."
    
    if command -v wasmedge &> /dev/null; then
        current_version=$(wasmedge --version | head -1)
        log_info "WasmEdge already installed: $current_version"
        return 0
    fi
    
    curl -sSf https://raw.githubusercontent.com/WasmEdge/WasmEdge/master/utils/install.sh | bash
    
    # Source the environment
    source "$HOME/.wasmedge/env" 2>/dev/null || true
    
    if command -v wasmedge &> /dev/null; then
        log_info "WasmEdge installed: $(wasmedge --version)"
    else
        log_error "WasmEdge installation failed"
        return 1
    fi
}

# =============================================================================
# Install wazero
# =============================================================================

install_wazero() {
    log_info "Installing wazero..."
    
    if command -v wazero &> /dev/null; then
        log_info "wazero already installed"
        return 0
    fi
    
    if ! command -v go &> /dev/null; then
        log_error "Go is required to install wazero"
        return 1
    fi
    
    go install github.com/aspect-build/wazero/cmd/wazero@latest
    
    # Add GOPATH/bin to PATH
    export PATH="$(go env GOPATH)/bin:$PATH"
    
    if command -v wazero &> /dev/null; then
        log_info "wazero installed"
    else
        log_error "wazero installation failed"
        return 1
    fi
}

# =============================================================================
# Install Wasm3
# =============================================================================

install_wasm3() {
    log_info "Installing Wasm3..."
    
    if command -v wasm3 &> /dev/null; then
        log_info "Wasm3 already installed"
        return 0
    fi
    
    # Wasm3 requires building from source or using pre-built binary
    log_warn "Wasm3 installation requires building from source."
    log_info "Clone: git clone https://github.com/aspect-build/wasm3.git"
    log_info "Build: cd wasm3 && mkdir build && cd build && cmake .. && make"
    
    return 0
}

# =============================================================================
# Install WAMR (WebAssembly Micro Runtime)
# =============================================================================

install_wamr() {
    log_info "Installing WAMR..."
    
    if command -v iwasm &> /dev/null; then
        log_info "WAMR already installed"
        return 0
    fi
    
    # WAMR requires building from source
    log_warn "WAMR installation requires building from source."
    log_info "Clone: git clone https://github.com/bytecodealliance/wasm-micro-runtime.git"
    log_info "Build: cd wasm-micro-runtime && mkdir build && cd build && cmake .. && make"
    log_info "The binary will be at: build/iwasm"
    
    return 0
}

# =============================================================================
# Install Wasmi
# =============================================================================

install_wasmi() {
    log_info "Installing Wasmi..."
    
    if command -v wasmi &> /dev/null; then
        log_info "Wasmi already installed"
        return 0
    fi
    
    # Wasmi is a Rust crate, can be installed via cargo
    if ! command -v cargo &> /dev/null; then
        log_error "cargo not found. Install Rust first."
        return 1
    fi
    
    log_info "Installing Wasmi via cargo..."
    cargo install wasmi-cli --locked
    
    if command -v wasmi &> /dev/null; then
        log_info "Wasmi installed: $(wasmi --version 2>/dev/null || echo 'installed')"
    else
        log_warn "Wasmi installation may have failed. You can also build from source:"
        log_info "Clone: git clone https://github.com/wasmi-labs/wasmi.git"
        log_info "Build: cd wasmi && cargo build --release"
    fi
    
    return 0
}

# =============================================================================
# Install wasm32-wasi target for Rust
# =============================================================================

install_rust_wasi_target() {
    log_info "Installing Rust wasm32-wasi target..."
    
    if ! command -v rustup &> /dev/null; then
        log_error "rustup not found. Install Rust first."
        return 1
    fi
    
    rustup target add wasm32-wasi
    
    log_info "wasm32-wasi target installed"
}

# =============================================================================
# Main
# =============================================================================

main() {
    echo "=============================================="
    echo "  Wasm Runtime Installation Script"
    echo "=============================================="
    echo ""
    
    check_prerequisites
    
    # Parse arguments
    INSTALL_ALL=false
    if [[ "$1" == "--all" ]]; then
        INSTALL_ALL=true
    fi
    
    if [[ "$INSTALL_ALL" == true ]]; then
        install_wasmtime
        install_wasmer
        install_wasmedge
        install_wazero
        install_wasm3
        install_wamr
        install_wasmi
        install_rust_wasi_target
    else
        echo ""
        echo "Select runtimes to install (or use --all):"
        echo "  1. Wasmtime"
        echo "  2. Wasmer"
        echo "  3. WasmEdge"
        echo "  4. wazero"
        echo "  5. Wasm3"
        echo "  6. WAMR"
        echo "  7. Wasmi"
        echo "  8. Rust wasm32-wasi target"
        echo "  0. Exit"
        echo ""
        read -p "Enter numbers separated by space (e.g., '1 2 3'): " -a choices
        
        for choice in "${choices[@]}"; do
            case $choice in
                1) install_wasmtime ;;
                2) install_wasmer ;;
                3) install_wasmedge ;;
                4) install_wazero ;;
                5) install_wasm3 ;;
                6) install_wamr ;;
                7) install_wasmi ;;
                8) install_rust_wasi_target ;;
                0) exit 0 ;;
                *) log_warn "Unknown option: $choice" ;;
            esac
        done
    fi
    
    echo ""
    echo "=============================================="
    echo "  Installation Complete!"
    echo "=============================================="
    echo ""
    echo "Installed runtimes:"
    command -v wasmtime &> /dev/null && echo "  ✓ Wasmtime: $(wasmtime --version 2>/dev/null | head -1)"
    command -v wasmer &> /dev/null && echo "  ✓ Wasmer: $(wasmer --version 2>/dev/null | head -1)"
    command -v wasmedge &> /dev/null && echo "  ✓ WasmEdge: $(wasmedge --version 2>/dev/null | head -1)"
    command -v wazero &> /dev/null && echo "  ✓ wazero: installed"
    command -v wasm3 &> /dev/null && echo "  ✓ Wasm3: installed"
    command -v iwasm &> /dev/null && echo "  ✓ WAMR: installed"
    command -v wasmi &> /dev/null && echo "  ✓ Wasmi: $(wasmi --version 2>/dev/null || echo 'installed')"
    echo ""
    echo "Next steps:"
    echo "  1. cd workloads && ./build.sh"
    echo "  2. python3 scripts/run_benchmark.py"
}

main "$@"
