---
type: tournament_result
status: verified
date: 2026-02-22
---

# Mech_Assembly

## Winning Code
```luau
--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Trove = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Trove"))
local Signal = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Signal"))

export type MechAssembly = {
	Model: Model,
	CorePart: BasePart,
	_trove: any,
	OnPartAttached: any,
	OnAssemblyComplete: any,
	OnDestroyed: any,
	AttachPart: (self: MechAssembly, partTemplate: BasePart, attachmentName: string) -> boolean,
	BuildFromList: (self: MechAssembly, partsList: {BasePart}) -> (),
	Destroy: (self: MechAssembly) -> ()
}

local MechAssembly = {}
MechAssembly.__index = MechAssembly

function MechAssembly.new(owner: Player, coreTemplate: Model): MechAssembly
	local trove = Trove.new()
	
	local model = coreTemplate:Clone()
	model.Name = owner.Name .. "_TrashMech"
	model.Parent = Workspace
	
	trove:Add(model)
	
	local corePart = model:FindFirstChild("Core") :: BasePart
	if not corePart then
		error("Mech template is missing a primary 'Core' BasePart")
	end

	local self = setmetatable({
		Model = model,
		CorePart = corePart,
		_trove = trove,
		OnPartAttached = trove:Construct(Signal),
		OnAssemblyComplete = trove:Construct(Signal),
		OnDestroyed = trove:Construct(Signal),
	}, MechAssembly)
	
	return self
end

function MechAssembly:AttachPart(partTemplate: BasePart, attachmentPointName: string): boolean
	local targetAttachment = self.CorePart:FindFirstChild(attachmentPointName) :: Attachment
	if not targetAttachment then
		warn(`Assembly Failure: Core attachment point '{attachmentPointName}' not found.`)
		return false
	end

	local partAttachment = partTemplate:FindFirstChild("MountPoint") :: Attachment
	if not partAttachment then
		warn(`Assembly Failure: Scrap part '{partTemplate.Name}' is missing a 'MountPoint' Attachment.`)
		return false
	end

	local newPart = partTemplate:Clone()
	newPart.Massless = true
	newPart.CanCollide = false
	self._trove:Add(newPart)
	
	local coreCFrame = self.CorePart.CFrame * targetAttachment.CFrame
	local partOffset = partAttachment.CFrame:Inverse()
	newPart.CFrame = coreCFrame * partOffset
	
	newPart.Parent = self.Model

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = self.CorePart
	weld.Part1 = newPart
	weld.Parent = newPart
	self._trove:Add(weld)

	self.OnPartAttached:Fire(newPart)
	
	return true
end

function MechAssembly:BuildFromList(partsList: {BasePart})
	for index, partTemplate in ipairs(partsList) do
		local success = self:AttachPart(partTemplate, "MountPoint_" .. tostring(index))
		if success then
			task.wait(0.05)
		end
	end
	
	self.OnAssemblyComplete:Fire()
end

function MechAssembly:Destroy()
	self.OnDestroyed:Fire()
	self._trove:Destroy()
end

return MechAssembly
```


## Automated Meta
* Verified against: [[Luau_Golden_Rules]]
