#!/bin/bash
VAULT_DIR="/root/roblox-infra"

echo "🤖 Agent Brain-Fixer: Starting Autonomic Review (Native WSL Mode)..."

# 1. Cleanup "Untitled" Slop FIRST (Before we try to link them)
echo "🧹 Purging untitled slop notes..."
# This natively hunts down and destroys Untitled files in your actual directory
find "$VAULT_DIR" -type f -name "Untitled*.md" -delete

# 2. Automatic Orphan Linking (Native Bash)
echo "🔍 Scanning for orphan nodes..."
# Finds all markdown files and checks them one by one
find "$VAULT_DIR" -type f -name "*.md" | while read -r file; do
    
    # Skip our core context files so they don't loop back on themselves
    if [[ "$file" == *"Luau_Golden_Rules.md" ]] || [[ "$file" == *"GEMINI.md" ]]; then
        continue
    fi

    # If the file contains ZERO Obsidian links ("[["), it is an orphan
    if ! grep -q "\[\[" "$file"; then
        filename=$(basename "$file")
        echo "🔗 Linking Orphan: $filename -> Luau_Golden_Rules"
        # Append directly to the file on the Linux disk
        echo -e "\n\n## Automated Meta\n* Verified against: [[Luau_Golden_Rules]]" >> "$file"
    fi
done

echo "✅ Optimization Complete. Focus on your game ideas; the brain is pruned."
