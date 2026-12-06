#!/usr/bin/env bash
# Check wasm size budgets per contract - exits non-zero if any wasm exceeds its limit

set -euo pipefail

WASM_DIR="target/wasm32v1-none/release"

# Per-contract byte limits. The pool carries quote functions, exact-out swap and deadline
# logic, so it has a higher budget than the smaller supporting contracts.
declare -A LIMITS
LIMITS["permitswap_pool.wasm"]=24576       # 24 KB
LIMITS["permitswap_lp_token.wasm"]=12288   # 12 KB
LIMITS["permitswap_factory.wasm"]=12288    # 12 KB
LIMITS["permitswap_sac_auth_hook.wasm"]=12288  # 12 KB
DEFAULT_LIMIT=12288

echo "Checking wasm size budgets..."
echo ""

OVERSIZED=0

for wasm in "$WASM_DIR"/*.wasm; do
    if [[ ! -f "$wasm" ]]; then
        continue
    fi

    SIZE=$(stat -c%s "$wasm" 2>/dev/null || stat -f%z "$wasm" 2>/dev/null)
    NAME=$(basename "$wasm")
    LIMIT="${LIMITS[$NAME]:-$DEFAULT_LIMIT}"

    if [[ $SIZE -gt $LIMIT ]]; then
        echo "❌ $NAME: ${SIZE} bytes (limit ${LIMIT}, over by $((SIZE - LIMIT)))"
        OVERSIZED=1
    else
        echo "✅ $NAME: ${SIZE} bytes (limit ${LIMIT})"
    fi
done

echo ""
if [[ $OVERSIZED -eq 1 ]]; then
    echo "ERROR: One or more wasm files exceed their size budget."
    exit 1
else
    echo "All wasm files are within budget."
    exit 0
fi
