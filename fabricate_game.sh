#!/bin/bash
# THE GRAND FABRICATOR: Multi-System Agentic Loop

GAME_NAME=$1
shift
PHASES=("$@")

echo "🏭 Spinning up Agentic Fabrication for: $GAME_NAME"
echo "=================================================="

# 1. Create a Master Node for the Game
OBS_PATH="/mnt/c/Users/max/AppData/Local/Programs/Obsidian/obsidian.com"
$OBS_PATH create vault="Roblox Agent" path="Tournaments/${GAME_NAME}_Master.md" content="---
type: master_project
status: fabricating
---
# $GAME_NAME
## Fabricated Systems
" overwrite 2>/dev/null

# 2. Loop through every phase and run the Orchestrator
for SYSTEM in "${PHASES[@]}"; do
    echo "🚀 Initiating fabrication for: $SYSTEM"
    ./orchestrate.sh "$SYSTEM"
    
    # Link the new system to the Master Document
    $OBS_PATH append vault="Roblox Agent" file="Tournaments/${GAME_NAME}_Master.md" content="* [[$SYSTEM]]\n" 2>/dev/null
done

# 3. Final Neural Cleanup
./brain_fixer.sh

echo "=================================================="
echo "✅ Fabrication Complete. The code for $GAME_NAME is waiting in your Vault."
