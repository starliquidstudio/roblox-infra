---
type: tournament_result
status: verified
date: 2026-02-22
---

# Combat_System

## Winning Code
```luau
--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local Trove = require(Packages:WaitForChild("Trove"))
local Signal = require(Packages:WaitForChild("Signal"))

export type HitData = {
    Target: Model,
    Damage: number,
    HitPoint: Vector3
}

export type CombatSystem = {
    _Trove: any,
    OnHitDealt: any,
    OnMechDestroyed: any,
    PerformMeleeAttack: (self: CombatSystem, originPart: BasePart, range: number, damage: number, ignoreList: {Instance}) -> (),
    _ApplyDamage: (self: CombatSystem, targetModel: Model, damage: number, hitPoint: Vector3) -> (),
    Destroy: (self: CombatSystem) -> ()
}

local CombatSystem = {}
CombatSystem.__index = CombatSystem

function CombatSystem.new(): CombatSystem
    local self = setmetatable({}, CombatSystem)
    
    self._Trove = Trove.new()
    self.OnHitDealt = self._Trove:Construct(Signal)
    self.OnMechDestroyed = self._Trove:Construct(Signal)
    
    return self :: any
end

function CombatSystem:PerformMeleeAttack(originPart: BasePart, range: number, damage: number, ignoreList: {Instance}): ()
    local overlapParams = OverlapParams.new()
    overlapParams.FilterType = Enum.RaycastFilterType.Exclude
    overlapParams.FilterDescendantsInstances = ignoreList
    
    local hitParts = Workspace:GetPartBoundsInRadius(originPart.Position, range, overlapParams)
    local processedModels = {}
    
    for _, part in ipairs(hitParts) do
        local model = part:FindFirstAncestorOfClass("Model")
        if model and not processedModels[model] then
            processedModels[model] = true
            self:_ApplyDamage(model, damage, part.Position)
        end
    end
end

function CombatSystem:_ApplyDamage(targetModel: Model, damage: number, hitPoint: Vector3): ()
    local humanoid = targetModel:FindFirstChildOfClass("Humanoid")
    if humanoid and humanoid.Health > 0 then
        humanoid:TakeDamage(damage)
        
        local hitData: HitData = {
            Target = targetModel,
            Damage = damage,
            HitPoint = hitPoint
        }
        
        self.OnHitDealt:Fire(hitData)
        
        if humanoid.Health <= 0 then
            self.OnMechDestroyed:Fire(targetModel)
        end
    end
end

function CombatSystem:Destroy(): ()
    self._Trove:Destroy()
end

return CombatSystem
```


## Automated Meta
* Verified against: [[Luau_Golden_Rules]]
