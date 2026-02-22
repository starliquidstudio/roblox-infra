#!/bin/bash
IDEA=$1
VAULT="Roblox Agent"
OBS_PATH="/mnt/c/Users/max/AppData/Local/Programs/Obsidian/obsidian.com"

if [ -z "$GEMINI_API_KEY" ]; then echo "🚨 ERROR: API Key missing."; exit 1; fi

echo "🧠 ARCHITECT PHASE: Analyzing Game Concept (Reasoning: HIGH)..."

# Prompt forces the LLM to output ONLY a comma-separated list of technical systems
PROMPT="I am building a Roblox game. Concept: $IDEA. Break this down into exactly 3 to 5 core backend Luau systems needed to make this work. Output ONLY a comma-separated list of the system names using underscores (e.g., Physics_Weld_Tool,Round_Manager). No markdown, no explanations."

RESPONSE=$(curl -s -H 'Content-Type: application/json' \
     -d "{
           \"contents\":[{\"parts\":[{\"text\":\"$PROMPT\"}]}],
           \"generationConfig\": {
             \"thinkingConfig\": {\"thinkingLevel\": \"HIGH\"}
           }
         }" \
     "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.1-pro:generateContent?key=${GEMINI_API_KEY}")

# Deterministic Bash Parsing
SYSTEMS_CSV=$(echo "$RESPONSE" | grep -o '"text": "[^"]*"' | sed 's/"text": "//' | sed 's/"$//' | sed 's/\\n//g' | sed 's/\\"/"/g' | grep -v '```')

echo "📋 Systems Architected: $SYSTEMS_CSV"
IFS=',' read -ra SYSTEM_ARRAY <<< "$SYSTEMS_CSV"

# Create the Master Obsidian Node deterministically
MASTER_NAME=$(echo "$IDEA" | awk '{print $1"_"$2"_Master"}')
$OBS_PATH create vault="$VAULT" path="Tournaments/$MASTER_NAME.md" content="---\ntype: master_design\nstatus: fabricating\n---\n# Master Architecture\n\n" overwrite 2>/dev/null

# Hand off to the Fabricator
for SYSTEM in "${SYSTEM_ARRAY[@]}"; do
    SYSTEM=$(echo "$SYSTEM" | xargs) # Trim whitespace
    echo "⚙️ Handing off $SYSTEM to Fabricator..."
    ./orchestrate.sh "$SYSTEM"
    
    # Link to Master Node
    $OBS_PATH append vault="$VAULT" file="Tournaments/$MASTER_NAME.md" content="* [[$SYSTEM]]\n" 2>/dev/null
done

./brain_fixer.sh
echo "✅ ENTIRE GAME FABRICATED. Check $MASTER_NAME in Obsidian."
