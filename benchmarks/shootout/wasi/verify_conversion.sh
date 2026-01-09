#!/bin/bash
# Verify that C files have been properly converted from Sightglass to WASI
# This doesn't require a compiler - just checks the code

cd "$(dirname "$0")"

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo "=========================================="
echo "  Verifying Sightglass to WASI Conversion"
echo "=========================================="
echo ""

TOTAL=0
PASSED=0
FAILED=0

check_file() {
    local file=$1
    local name=$(basename "$file" .c)
    local issues=0
    
    echo -e "${BLUE}Checking: $name.c${NC}"
    
    # Check 1: No sightglass.h
    if grep -q "#include.*sightglass.h" "$file"; then
        echo -e "  ${RED}✗${NC} Still includes sightglass.h"
        issues=$((issues + 1))
    else
        echo -e "  ${GREEN}✓${NC} No sightglass.h"
    fi
    
    # Check 2: No bench_start/bench_end
    if grep -q "bench_start\|bench_end" "$file"; then
        echo -e "  ${RED}✗${NC} Still contains bench_start/bench_end"
        issues=$((issues + 1))
    else
        echo -e "  ${GREEN}✓${NC} No bench_start/bench_end"
    fi
    
    # Check 3: No BLACK_BOX
    if grep -q "BLACK_BOX" "$file"; then
        echo -e "  ${RED}✗${NC} Still contains BLACK_BOX"
        issues=$((issues + 1))
    else
        echo -e "  ${GREEN}✓${NC} No BLACK_BOX"
    fi
    
    # Check 4: Has timing includes
    if grep -q "#include.*time.h\|#include.*wasi/api.h" "$file"; then
        echo -e "  ${GREEN}✓${NC} Has timing includes"
    else
        echo -e "  ${YELLOW}⚠${NC} No timing includes found"
    fi
    
    # Check 5: Has timing code
    if grep -q "clock_gettime\|__wasi_clock_time_get\|time_ms" "$file"; then
        echo -e "  ${GREEN}✓${NC} Has timing code"
    else
        echo -e "  ${YELLOW}⚠${NC} No timing code found"
    fi
    
    # Check 6: Has JSON output
    if grep -q "benchmark.*result.*time_ms\|{\"benchmark\"" "$file"; then
        echo -e "  ${GREEN}✓${NC} Has JSON output"
    else
        echo -e "  ${YELLOW}⚠${NC} No JSON output found"
    fi
    
    # Check 7: Has main function
    if grep -q "int main\|void main" "$file"; then
        echo -e "  ${GREEN}✓${NC} Has main function"
    else
        echo -e "  ${RED}✗${NC} No main function"
        issues=$((issues + 1))
    fi
    
    echo ""
    
    if [ $issues -eq 0 ]; then
        PASSED=$((PASSED + 1))
    else
        FAILED=$((FAILED + 1))
    fi
    TOTAL=$((TOTAL + 1))
}

# Check all C files
for c_file in *.c; do
    if [ -f "$c_file" ] && [ "$c_file" != "fib2_wasi.c" ]; then
        check_file "$c_file"
    fi
done

echo "=========================================="
echo "  Verification Summary"
echo "=========================================="
echo -e "${GREEN}Passed: $PASSED${NC}"
echo -e "${RED}Failed: $FAILED${NC}"
echo -e "Total: $TOTAL"
echo ""

if [ $FAILED -eq 0 ]; then
    echo -e "${GREEN}✓ All files properly converted!${NC}"
    echo ""
    echo "Next steps:"
    echo "  1. Install WASI SDK to compile: see INSTALL_COMPILER.md"
    echo "  2. Or use syntax check: ./check_syntax.sh"
    exit 0
else
    echo -e "${RED}✗ Some files need fixes${NC}"
    exit 1
fi

