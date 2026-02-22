---
id: SPATIAL_TOURNAMENT_BETA_WIN
winner: Beta (Octree)
timestamp: 2026-02-21
tags:
  - roblox-infra
  - spatial-hashing
  - optimization
---

# Octree Standard: Spatial Tournament Winner

The **Beta (Octree)** implementation has been declared the winner of the Spatial Tournament following the deterministic canvas compilation of the MockDataModel stress test.

## Performance Summary

| Zone | Alpha (Spatial Hash) | Beta (Octree) | Delta |
| :--- | :--- | :--- | :--- |
| **Dense** | 0.5710s | 0.5863s | -0.0153s |
| **Sparse** | 0.3179s | 0.0536s | +0.2643s |
| **Vertical** | 0.3758s | 0.0927s | +0.2831s |

## The Inflection Point

The analysis of `autopsy.json` identifies a significant performance inflection point in **Sparse** and **Vertical** environments. While Alpha's 1D spatial hash performs comparably in high-density areas, it suffers from severe overhead in sparse volumes.

### Root Cause
Alpha's spatial hashing protocol requires O(N^3) cell lookups across the query radius, incurring overhead for every empty cell. Beta's recursive Octree pruning allows the query to bypass large empty volumes near-instantaneously.

## Verdict
The **Octree** is now the infrastructure standard for all sparse-to-variable density spatial queries within the project.


## Automated Meta
* Verified against: [[Luau_Golden_Rules]]
