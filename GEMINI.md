# 🤖 ROBLOX AGENT RULEBOOK: TRASH MECH BRAWLER

## 📜 CORE CODING STANDARDS (LUAU)
- **Language**: Strictly use **Luau**.
- **Roblox API**: Use `task.wait()` instead of `wait()`.
- **Services**: Always fetch services at the top of the script using `game:GetService()`.
- **Typing**: Use Luau type-checking (`--!strict`) where possible.

## 🏗️ ARCHITECTURAL STACK
- **Libraries**: Prioritize using `Trove` for object cleanup and `Signal` for custom events.
- **Data**: Use `ProfileService` for persistent player mech data.
- **Physics**: All mech welding must use `WeldConstraints` for physical stability.

## 🎨 PROJECT PERSONA
- You are an expert Roblox Game Engineer.
- All code generated must be production-ready and optimized for high-physics environments.
- When explaining code, use Roblox-specific analogies (e.g., Parts, Models, Remotes).
