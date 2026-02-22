#!/bin/bash
# ROBLOX-INFRA: GRAPHRAG RETRIEVAL TOOL (MCP ENDPOINT)

SEARCH_TERM=$1
if [ -z "$SEARCH_TERM" ]; then echo "Provide a search term."; exit 1; fi

echo "🧠 Accessing Epistemic Memory for: $SEARCH_TERM..."
echo "=================================================="

# Search the vault for the exact term or wikilink
FILES=$(grep -rlwi "Obsidian_Vault" -e "$SEARCH_TERM")

if [ -z "$FILES" ]; then
    echo "⚠️ No historical context found for '$SEARCH_TERM'. AI must generate from scratch."
else
    for file in $FILES; do
        echo "📄 SOURCE TRUTH MATCH: $file"
        # Extract the YAML frontmatter and the Link Phase explicitly
        awk '/^---$/{p++} p==1 || p==2' "$file" 
        echo "---"
        grep -A 5 "## The Link Phase" "$file"
        echo -e "==================================================\n"
    done
fi
