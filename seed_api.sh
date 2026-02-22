#!/bin/bash
API_NAME=$1
API_DESCRIPTION=$2

if [ -z "$API_NAME" ]; then echo "Usage: ./seed_api.sh 'API_Name' 'Description'"; exit 1; fi

/mnt/c/Users/max/AppData/Local/Programs/Obsidian/obsidian.com create vault="Roblox Agent" path="API_Docs/$API_NAME.md" content="---
type: api_truth
status: active
date: $(date +%F)
---
# $API_NAME
$API_DESCRIPTION

## Implementation Standard
* Always use [[Luau_Golden_Rules]] when implementing $API_NAME."
echo "✅ $API_NAME seeded into the brain."
