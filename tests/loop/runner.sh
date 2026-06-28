#!/usr/bin/env bash
# Nav Loop Engine Test Runner
# Runs all test cases or a specific suite

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/.."

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

VERBOSE=false
SUITE=""
TESTS_RUN=0
TESTS_PASSED=0
TESTS_FAILED=0

usage() {
    cat <<EOF
Nav Loop Engine Test Runner

Usage: $(basename "$0") [OPTIONS] [SUITE]

Options:
  -v, --verbose    Verbose output
  -h, --help      Show this help

Suites:
  wave-analyzer       Wave construction tests
  journal-vocab       Journal vocabulary tests
  loop-state          State persistence tests
  memory-hooks        Memory layer tests
  pipeline-integration End-to-end integration tests
  all                 Run all suites (default)

Examples:
  $(basename "$0")                    # Run all tests
  $(basename "$0") wave-analyzer      # Run wave analyzer tests
  $(basename "$0") -v all             # Verbose all tests
EOF
}

log() { echo -e "${BLUE}[TEST]${NC} $*"; }
pass() { echo -e "${GREEN}✓${NC} $*"; }
fail() { echo -e "${RED}✗${NC} $*"; }
skip() { echo -e "${YELLOW}⊘${NC} $*"; }
info() { [[ "$VERBOSE" == true ]] && echo -e "  ${BLUE}→${NC} $*" || true; }

run_suite() {
    local suite_name="$1"
    local suite_dir="$SCRIPT_DIR/cases/$suite_name"

    if [[ ! -d "$suite_dir" ]]; then
        fail "Suite not found: $suite_name"
        return 1
    fi

    echo ""
    echo -e "${BLUE}═══ $suite_name ═══${NC}"

    for test_file in "$suite_dir"/*.sh; do
        [[ -f "$test_file" ]] || continue

        local test_name
        test_name="$(basename "$test_file" .sh)"
        TESTS_RUN=$((TESTS_RUN + 1))

        echo -n "  $test_name... "

        if [[ "$VERBOSE" == true ]]; then
            echo ""
        fi

        local output
        local exit_code=0

        if output=$("$test_file" 2>&1); then
            TESTS_PASSED=$((TESTS_PASSED + 1))
            pass "$test_name"
            [[ "$VERBOSE" == true ]] && echo "$output" | sed 's/^/    /'
        else
            exit_code=$?
            TESTS_FAILED=$((TESTS_FAILED + 1))
            fail "$test_name (exit $exit_code)"
            echo "$output" | sed 's/^/    /'
        fi
    done
}

# Parse arguments
while [[ $# -gt 0 ]]; do
    case "$1" in
        -v|--verbose)
            VERBOSE=true
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            SUITE="$1"
            shift
            ;;
    esac
done

echo ""
echo -e "${BLUE}Nav Loop Engine Test Suite${NC}"
echo -e "${BLUE}========================${NC}"

if [[ -n "$SUITE" ]]; then
    run_suite "$SUITE"
else
    for suite in wave-analyzer journal-vocab loop-state memory-hooks pipeline-integration; do
        run_suite "$suite"
    done
fi

echo ""
echo -e "${BLUE}========================${NC}"
echo -e "Results: ${TESTS_RUN} tests, ${TESTS_PASSED} passed, ${TESTS_FAILED} failed"

if [[ $TESTS_FAILED -gt 0 ]]; then
    exit 1
fi
exit 0
