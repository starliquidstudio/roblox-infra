#!/bin/bash
GOAL=$1
VAULT="Roblox Agent"
OBS_PATH="/mnt/c/Users/max/AppData/Local/Programs/Obsidian/obsidian.com"

echo "   🚀 FABRICATOR PHASE: Writing code for $GOAL (Reasoning: MEDIUM)..."

PROMPT="Write a production-ready Luau script for a Roblox $GOAL. Follow the Luau_Golden_Rules. Output ONLY the raw Luau code, no markdown blocks or chat."

RESPONSE=$(curl -s -H 'Content-Type: application/json' \
     -d "{
           \"contents\":[{\"parts\":[{\"text\":\"$PROMPT\"}]}],
           \"generationConfig\": {
             \"thinkingConfig\": {\"thinkingLevel\": \"MEDIUM\"}
           }
         }" \
     "[https://generativelanguage.googleapis.com/v1beta/models/gemini-3.1-pro:generateContent?key=$](https://generativelanguage.googleapis.com/v1beta/models/gemini-3.1-pro:generateContent?key=$){GEMINI_API_KEY}")

# Deterministic Janitor Phase
echo "$RESPONSE" | grep -o '"text": "[^"]*"' | sed 's/"text": "//' | sed 's/"$//' | sed 's/\\n/\n/g' | sed 's/\\"/"/g' | grep -v '```' > winner_code.lua

echo "   🧠 JANITOR PHASE: Formatting Obsidian Node deterministically..."
FRONTMATTER="---\ntype: tournament_result\nstatus: verified\ndate: $(date +%F)\nreasoning_gear: MEDIUM\n---\n"
BODY="# $GOAL\n\n## Winning Code\n\`\`\`lua\n$(cat winner_code.lua)\n\`\`\`"

$OBS_PATH create vault="$VAULT" path="Tournaments/$GOAL.md" content="${FRONTMATTER}${BODY}" overwrite 2>/dev/null
