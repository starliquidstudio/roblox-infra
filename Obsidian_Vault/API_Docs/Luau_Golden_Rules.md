---
type: architecture_standard
status: active
tags:
  - core_rules
  - syntax
  - modern_luau
---
# Modern Luau Golden Rules
**Context:** This document contains the strict, non-negotiable coding standards for all Luau generation. Any deviation is considered a hallucination and will fail the PR.

## 1. Typechecking is Mandatory
* Every script must begin with `--!strict`.
* All function parameters and returns must have explicit type annotations.

## 2. Deprecated Methods (BANNED)
* **NEVER USE:** `wait()`, `spawn()`, or `delay()`.
* **ALWAYS USE:** `task.wait()`, `task.spawn()`, or `task.delay()`.
* **NEVER USE:** `Ray.new()`. Always use `workspace:Raycast()`.
* **NEVER USE:** `Instance.new("Part", parent)`. Always set properties first, then set the Parent last for performance.

## 3. Memory & State Management
* All event connections must be tracked using a `Maid` or `Trove` class to prevent memory leaks.
* Avoid deeply nested tables for state; use flat state structures where possible.

## Links
* Related: [[Memory_Management]], [[Network_Protocol]]
