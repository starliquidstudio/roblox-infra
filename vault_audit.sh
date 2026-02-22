#!/bin/bash
# ROBLOX-INFRA: NATIVE 1.17 VAULT SANITIZER

echo "🔍 Starting Native Vault Audit (Roblox Agent)..."
echo "=================================================="

# 1. Identify Orphans (Notes with no incoming/outgoing links)
ORPHANS=$(obsidian orphans vault="Roblox Agent")

if [ -z "$ORPHANS" ]; then
    echo "✅ No isolated nodes found. The neural web is strong."
else
    echo "⚠️ Isolated Nodes Found (Orphans):"
    echo "$ORPHANS"
    echo "--------------------------------------------------"
    echo "Suggestion: Use 'orchestrate.sh' to link these to your Core_Libraries."
fi

# 2. Check for 404/Empty Source Code
STALE_LIBS=$(obsidian search query="\"404: Not Found\"" vault="Roblox Agent")

if [ ! -z "$STALE_LIBS" ]; then
    echo "🚨 Stale Data Detected in:"
    echo "$STALE_LIBS"
fi

echo "=================================================="
echo "Audit Complete."
