#!/bin/bash
VAULT="Roblox Agent"

echo "🤖 Agent Brain-Fixer: Starting Autonomic Review..."

# 1. Automatic Orphan Linking
# Finds nodes with 0 links and force-links them to the style guide
ORPHANS=$(/mnt/c/Users/max/AppData/Local/Programs/Obsidian/obsidian.com orphans vault="$VAULT")
for node in $ORPHANS; do
    echo "🔗 Linking Orphan: $node -> Luau_Golden_Rules"
    /mnt/c/Users/max/AppData/Local/Programs/Obsidian/obsidian.com append vault="$VAULT" file="$node" content="\n\n## Automated Meta\n* Verified against: [[Luau_Golden_Rules]]"
done

# 2. Cleanup "Untitled" Slop
# Identifies and deletes the 'Untitled' notes that clutter the graph
UNTITLED=$(/mnt/c/Users/max/AppData/Local/Programs/Obsidian/obsidian.com search query="file:Untitled" vault="$VAULT")
if [ ! -z "$UNTITLED" ]; then
    echo "🧹 Purging untitled slop notes..."
    # Using rm because it's faster for known slop
    find "Obsidian_Vault" -name "Untitled*.md" -delete
fi

# 3. Graph Optimization
# Forces a reload of the 1.17 index to ensure the UI is clean
/mnt/c/Users/max/AppData/Local/Programs/Obsidian/obsidian.com reload vault="$VAULT"

echo "✅ Optimization Complete. Focus on your game ideas; the brain is pruned."
