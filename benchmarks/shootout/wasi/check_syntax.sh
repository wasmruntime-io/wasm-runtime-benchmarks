#!/bin/bash
# Syntax check for C files (doesn't require WASI SDK)

cd "$(dirname "$0")"

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo "Checking C file syntax..."
echo ""

# Check if any C compiler is available for syntax checking
if command -v gcc &> /dev/null; then
    CC="gcc"
    FLAGS="-fsyntax-only -Wall"
elif command -v clang &> /dev/null; then
    CC="clang"
    FLAGS="-fsyntax-only -Wall"
else
    echo -e "${YELLOW}No C compiler found for syntax checking${NC}"
    echo "Checking for Sightglass dependencies manually..."
    
    # Manual check for common issues
    for c_file in *.c; do
        if [ ! -f "$c_file" ]; then
            continue
        fi
        
        echo -n "Checking $c_file... "
        
        # Check for removed Sightglass code
        if grep -q "sightglass.h" "$c_file"; then
            echo -e "${RED}✗${NC} Still contains sightglass.h"
        elif grep -q "bench_start\|bench_end\|BLACK_BOX" "$c_file"; then
            echo -e "${RED}✗${NC} Still contains Sightglass functions"
        elif ! grep -q "time.h\|wasi/api.h" "$c_file"; then
            echo -e "${YELLOW}⚠${NC} No timing includes found"
        elif ! grep -q "clock_gettime\|__wasi_clock_time_get" "$c_file"; then
            echo -e "${YELLOW}⚠${NC} No timing code found"
        elif ! grep -q "benchmark.*result.*time_ms" "$c_file"; then
            echo -e "${YELLOW}⚠${NC} No JSON output found"
        else
            echo -e "${GREEN}✓${NC} Looks good"
        fi
    done
    exit 0
fi

# Syntax check with compiler
SUCCESS=0
FAILED=0

for c_file in *.c; do
    if [ ! -f "$c_file" ]; then
        continue
    fi
    
    name=$(basename "$c_file" .c)
    echo -n "Checking $name... "
    
    if $CC $FLAGS "$c_file" 2>&1 | grep -v "warning:" | grep -q "error"; then
        echo -e "${RED}✗${NC} Syntax errors found"
        $CC $FLAGS "$c_file" 2>&1 | grep "error" | head -3
        FAILED=$((FAILED + 1))
    else
        echo -e "${GREEN}✓${NC} Syntax OK"
        SUCCESS=$((SUCCESS + 1))
    fi
done

echo ""
echo "=========================================="
echo "Syntax Check Results"
echo "=========================================="
echo -e "${GREEN}Success: $SUCCESS${NC}"
echo -e "${RED}Failed: $FAILED${NC}"
echo ""
echo "Note: This only checks syntax, not WASI compatibility."
echo "For full compilation, install WASI SDK and run ./quick_test.sh"

