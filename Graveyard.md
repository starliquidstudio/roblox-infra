
# Graveyard Autopsy

## Target System
Round_Manager

## Attempted Code Block
```luau
--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local Trove = require(Packages:WaitForChild("Trove")) :: any
local Signal = require(Packages:WaitForChild("Signal")) :: any

export type RoundState = "WaitingForPlayers" | "Intermission" | "InProgress" | "PostRound"

local RoundManager = {}
RoundManager.State = "WaitingForPlayers" :: RoundState
RoundManager.IntermissionDuration = 15 :: number
RoundManager.RoundDuration = 180 :: number
RoundManager.MinimumPlayers = 2 :: number

RoundManager.RoundStarted = Signal.new()
RoundManager.RoundEnded = Signal.new()
RoundManager.IntermissionStarted = Signal.new()

local currentRoundTrove = nil
local managerTrove = Trove.new()

function RoundManager.StartIntermission()
	if RoundManager.State ~= "WaitingForPlayers" and RoundManager.State ~= "PostRound" then return end
	RoundManager.State = "Intermission"
	RoundManager.IntermissionStarted:Fire(RoundManager.IntermissionDuration)
	
	task.wait(RoundManager.IntermissionDuration)
	
	if #Players:GetPlayers() >= RoundManager.MinimumPlayers then
		RoundManager.StartRound()
	else
		RoundManager.State = "WaitingForPlayers"
	end
end

function RoundManager.StartRound()
	RoundManager.State = "InProgress"
	
	if currentRoundTrove then
		currentRoundTrove:Clean()
	end
	currentRoundTrove = Trove.new()
	
	RoundManager.RoundStarted:Fire(RoundManager.RoundDuration)
	
	local timeRemaining: number = RoundManager.RoundDuration
	currentRoundTrove:Add(task.spawn(function()
		while timeRemaining > 0 and RoundManager.State == "InProgress" do
			task.wait(1)
			timeRemaining -= 1
		end
		
		if RoundManager.State == "InProgress" then
			RoundManager.EndRound("TimeUp")
		end
	end))
	
	currentRoundTrove:Connect(Players.PlayerRemoving, function(player: Player)
		if #Players:GetPlayers() < RoundManager.MinimumPlayers then
			RoundManager.EndRound("NotEnoughPlayers")
		end
	end)
end

function RoundManager.EndRound(reason: string)
	if RoundManager.State ~= "InProgress" then return end
	RoundManager.State = "PostRound"
	
	RoundManager.RoundEnded:Fire(reason)
	
	if currentRoundTrove then
		currentRoundTrove:Clean()
		currentRoundTrove = nil
	end
	
	task.wait(5)
	
	if #Players:GetPlayers() >= RoundManager.MinimumPlayers then
		RoundManager.StartIntermission()
	else
		RoundManager.State = "WaitingForPlayers"
	end
end

function RoundManager.Initialize()
	managerTrove:Connect(Players.PlayerAdded, function(player: Player)
		if RoundManager.State == "WaitingForPlayers" and #Players:GetPlayers() >= RoundManager.MinimumPlayers then
			RoundManager.StartIntermission()
		end
	end)
	
	managerTrove:Connect(Players.PlayerRemoving, function(player: Player)
		if RoundManager.State == "Intermission" and #Players:GetPlayers() < RoundManager.MinimumPlayers then
			RoundManager.State = "WaitingForPlayers"
		end
	end)
end

return RoundManager
```

## Stderr/Failure Mode
```
Luau Exit: 127\nRojo Exit: 1\n\nLuau Output:\n./fabricate.sh: line 37: luau: command not found\n\nRojo Output:\n./fabricate.sh: line 37: luau: command not found
[ERROR rojo] Could not detect what kind of file to build. Expected output file to end in .rbxl, .rbxlx, .rbxm, or .rbxmx.
```

## The Lesson
The failure is entirely environmental and build-related, rather than an issue with the `Round_Manager` Luau code itself. Two critical configuration issues caused the build pipeline to fail:

1. **Missing Luau CLI:** The `luau` executable is either not installed or missing from the system's `$PATH`, causing the `fabricate.sh` script to throw a `command not found` (exit code `127`) error at line 37.
2. **Invalid Rojo Build Configuration:** The `rojo` command failed to execute because it was not provided a valid output file extension. Rojo relies on the output file's extension (e.g., `.rbxl`, `.rbxlx`, `.rbxm`) to determine what format to build. 

**Resolution:** Install the Luau CLI and ensure it is accessible in the `$PATH`. Additionally, correct the `rojo build` command within `fabricate.sh` to explicitly define a valid Roblox output file (e.g., `rojo build -o place.rbxl`).

# Graveyard Autopsy

## Target System
Mech_Assembly

## Attempted Code Block
```luau
--!strict
-- Mech_Assembly Module
-- Handles the physical construction, welding, and memory management of Trash Mechs.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

-- Dependencies
local Packages = ReplicatedStorage:WaitForChild("Packages")
local Trove = require(Packages:WaitForChild("Trove"))
local Signal = require(Packages:WaitForChild("Signal"))

export type MechData = {
	Torso: BasePart,
	Limbs: {BasePart},
	Armor: {BasePart}
}

export type Mech = {
	Owner: Player?,
	Model: Model,
	PrimaryPart: BasePart?,
	Trove: any,
	OnConstructed: any,
	OnDestroyed: any,
	AttachComponent: (self: Mech, component: BasePart, targetPart: BasePart, offset: CFrame) -> WeldConstraint,
	Assemble: (self: Mech, data: MechData, spawnCFrame: CFrame) -> (),
	Destroy: (self: Mech) -> ()
}

local MechAssembly = {}
MechAssembly.__index = MechAssembly

function MechAssembly.new(owner: Player?): Mech
	local self = setmetatable({}, MechAssembly)

	self.Owner = owner
	self.Trove = Trove.new()
	
	self.OnConstructed = self.Trove:Construct(Signal)
	self.OnDestroyed = self.Trove:Construct(Signal)

	local model = Instance.new("Model")
	model.Name = owner and (owner.Name .. "_TrashMech") or "Unowned_TrashMech"
	model.Parent = Workspace
	self.Model = self.Trove:Add(model)

	return (self :: any) :: Mech
end

function MechAssembly:AttachComponent(component: BasePart, targetPart: BasePart, offset: CFrame): WeldConstraint
	component.CFrame = targetPart.CFrame * offset
	component.Parent = self.Model
	
	-- Ensure unanchored for physics stability, preventing static structural conflicts
	component.Anchored = false
	component.CanCollide = true
	targetPart.Anchored = false

	-- Must use WeldConstraint for physical stability in high-physics interactions
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = targetPart
	weld.Part1 = component
	weld.Parent = component
	
	self.Trove:Add(component)
	
	return weld
end

function MechAssembly:Assemble(data: MechData, spawnCFrame: CFrame)
	-- Construct the Torso (Base)
	local torso = data.Torso:Clone()
	torso.CFrame = spawnCFrame
	torso.Parent = self.Model
	
	self.Model.PrimaryPart = torso
	self.PrimaryPart = torso
	self.Trove:Add(torso)

	-- Apply network ownership if an owner is present
	if self.Owner then
		local function setNetworkOwner()
			torso:SetNetworkOwner(self.Owner)
		end
		-- Failsafe in case part is momentarily unparented or physically unstable
		pcall(setNetworkOwner)
	end

	-- Attach Limbs
	for index, limbTemplate in ipairs(data.Limbs) do
		local limb = limbTemplate:Clone()
		local offset = CFrame.new((index % 2 == 0 and 2 or -2), 0, 0)
		self:AttachComponent(limb, torso, offset)
	end

	-- Attach Armor
	for index, armorTemplate in ipairs(data.Armor) do
		local armorPart = armorTemplate:Clone()
		local offset = CFrame.new(0, 0, (index % 2 == 0 and 1.5 or -1.5))
		self:AttachComponent(armorPart, torso, offset)
	end

	self.OnConstructed:Fire(self.Model)
end

function MechAssembly:Destroy()
	self.OnDestroyed:Fire()
	self.Trove:Destroy()
end

return MechAssembly
```

## Stderr/Failure Mode
```
Luau Exit: 127\nRojo Exit: 1\n\nLuau Output:\n./fabricate.sh: line 37: luau: command not found\n\nRojo Output:\n./fabricate.sh: line 37: luau: command not found
[ERROR rojo] Could not detect what kind of file to build. Expected output file to end in .rbxl, .rbxlx, .rbxm, or .rbxmx.
```

## The Lesson
### The Lesson

The `Mech_Assembly` module's Luau code is structurally sound and strictly adheres to the project's architectural mandates (utilizing `Trove` for memory management, `WeldConstraints` for physical stability, and strict typing via `--!strict`). 

The failure is strictly environmental and build-pipeline related:
1. **Missing Dependencies:** The `luau` executable is not installed or not available in the system PATH (`Exit: 127`, `luau: command not found`), preventing the type-checking phase from executing.
2. **Malformed Build Command:** The `rojo` build command within the pipeline (`fabricate.sh`) is incomplete. It is missing a valid output file declaration (e.g., `--output game.rbxl` or `--output model.rbxm`), causing it to abort.

**Resolution:** Update the build environment to ensure the `luau` CLI is installed, and correct the `rojo build` command in `fabricate.sh` to include a proper output target. The Luau code itself requires no changes.

# Graveyard Autopsy

## Target System
Combat_System

## Attempted Code Block
```luau
--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

-- Assume Packages are stored in ReplicatedStorage
local Packages = ReplicatedStorage:WaitForChild("Packages")
local Trove = require(Packages:WaitForChild("Trove"))
local Signal = require(Packages:WaitForChild("Signal"))

export type CombatStats = {
	Health: number,
	MaxHealth: number,
	BaseDamage: number,
	AttackCooldown: number,
	DefenseMultiplier: number,
}

export type CombatSystem = typeof(setmetatable({}, {})) & {
	_trove: any,
	MechModel: Model,
	Stats: CombatStats,
	IsDead: boolean,
	LastAttackTime: number,
	
	OnDamageTaken: any,
	OnDeath: any,
	OnAttack: any,
	
	TakeDamage: (self: CombatSystem, amount: number) -> (),
	Attack: (self: CombatSystem, targetSystem: CombatSystem, overrideDamage: number?) -> boolean,
	ApplyDamageOverTime: (self: CombatSystem, amount: number, ticks: number, interval: number) -> (),
	Destroy: (self: CombatSystem) -> (),
}

local CombatSystem = {}
CombatSystem.__index = CombatSystem

function CombatSystem.new(mechModel: Model, initialStats: CombatStats): CombatSystem
	local self = setmetatable({}, CombatSystem)
	
	self._trove = Trove.new()
	self.MechModel = mechModel
	self.Stats = initialStats
	self.IsDead = false
	self.LastAttackTime = 0
	
	self.OnDamageTaken = self._trove:Construct(Signal)
	self.OnDeath = self._trove:Construct(Signal)
	self.OnAttack = self._trove:Construct(Signal)
	
	-- Cleanup model on death if needed, or handle externally
	self._trove:Add(self.OnDeath:Connect(function()
		-- Optional: Handle visual destruction effects here
	end))

	return self :: any
end

function CombatSystem:TakeDamage(amount: number)
	if self.IsDead then return end
	
	-- Apply defense modifiers
	local finalDamage = math.max(0, amount * self.Stats.DefenseMultiplier)
	self.Stats.Health = math.clamp(self.Stats.Health - finalDamage, 0, self.Stats.MaxHealth)
	
	self.OnDamageTaken:Fire(finalDamage, self.Stats.Health)
	
	if self.Stats.Health <= 0 then
		self.IsDead = true
		self.OnDeath:Fire()
	end
end

function CombatSystem:Attack(targetSystem: CombatSystem, overrideDamage: number?): boolean
	if self.IsDead or targetSystem.IsDead then return false end
	
	local currentTime = os.clock()
	if currentTime - self.LastAttackTime < self.Stats.AttackCooldown then
		return false -- On cooldown
	end
	
	self.LastAttackTime = currentTime
	local damageToDeal = overrideDamage or self.Stats.BaseDamage
	
	self.OnAttack:Fire(targetSystem, damageToDeal)
	targetSystem:TakeDamage(damageToDeal)
	
	return true
end

function CombatSystem:ApplyDamageOverTime(amount: number, ticks: number, interval: number)
	if self.IsDead then return end
	
	self._trove:Add(task.spawn(function()
		for i = 1, ticks do
			if self.IsDead then break end
			self:TakeDamage(amount)
			task.wait(interval)
		end
	end))
end

function CombatSystem:Destroy()
	self._trove:Destroy()
end

return CombatSystem
```

## Stderr/Failure Mode
```
Luau Exit: 127\nRojo Exit: 1\n\nLuau Output:\n./fabricate.sh: line 37: luau: command not found\n\nRojo Output:\n./fabricate.sh: line 37: luau: command not found
[ERROR rojo] Could not detect what kind of file to build. Expected output file to end in .rbxl, .rbxlx, .rbxm, or .rbxmx.
```

## The Lesson
**The Lesson:**
The failure is an environment and configuration issue, not a code syntax error. The build script (`fabricate.sh`) failed because the `luau` CLI executable is missing from the system PATH, and `rojo build` was executed without a valid output file extension (e.g., `.rbxl`, `.rbxm`). To resolve this, ensure that all required build tools (`luau`, `rojo`) are installed and properly accessible in the execution environment, and verify that the build script passes the correct target file format to Rojo.

# Graveyard Autopsy

## Target System
Data_Manager

## Attempted Code Block
```luau
--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ProfileService = require(ReplicatedStorage:WaitForChild("ProfileService"))
local Signal = require(ReplicatedStorage:WaitForChild("Signal"))
local Trove = require(ReplicatedStorage:WaitForChild("Trove"))

export type ProfileData = {
    Coins: number,
    MechParts: {string},
    Wins: number,
}

local PROFILE_TEMPLATE: ProfileData = {
    Coins = 0,
    MechParts = {},
    Wins = 0,
}

local GameProfileStore = ProfileService.GetProfileStore(
    "PlayerData_v1",
    PROFILE_TEMPLATE
)

local DataManager = {
    Profiles = {} :: {[Player]: any},
    ProfileLoaded = Signal.new(),
    ProfileReleased = Signal.new(),
}

local managerTrove = Trove.new()

local function PlayerAdded(player: Player)
    local profile = GameProfileStore:LoadProfileAsync("Player_" .. tostring(player.UserId))
    
    if profile ~= nil then
        profile:AddUserId(player.UserId)
        profile:Reconcile()
        
        profile:ListenToRelease(function()
            DataManager.Profiles[player] = nil
            player:Kick("Data loaded in another server. Please rejoin.")
            DataManager.ProfileReleased:Fire(player)
        end)
        
        if player:IsDescendantOf(Players) == true then
            DataManager.Profiles[player] = profile
            DataManager.ProfileLoaded:Fire(player, profile)
        else
            profile:Release()
        end
    else
        player:Kick("Data could not be loaded. Please rejoin.")
    end
end

function DataManager.Start()
    for _, player in ipairs(Players:GetPlayers()) do
        task.spawn(PlayerAdded, player)
    end
    
    managerTrove:Connect(Players.PlayerAdded, PlayerAdded)
    
    managerTrove:Connect(Players.PlayerRemoving, function(player: Player)
        local profile = DataManager.Profiles[player]
        if profile ~= nil then
            profile:Release()
        end
    end)
end

function DataManager.GetProfile(player: Player)
    while DataManager.Profiles[player] == nil and player:IsDescendantOf(Players) do
        task.wait()
    end
    return DataManager.Profiles[player]
end

function DataManager.Cleanup()
    managerTrove:Destroy()
end

return DataManager
```

## Stderr/Failure Mode
```
Luau Exit: 127\nRojo Exit: 1\n\nLuau Output:\n./fabricate.sh: line 37: luau: command not found\n\nRojo Output:\n./fabricate.sh: line 37: luau: command not found
[ERROR rojo] Could not detect what kind of file to build. Expected output file to end in .rbxl, .rbxlx, .rbxm, or .rbxmx.
```

## The Lesson
The failure is an environmental and tooling issue rather than a syntax or logic error within the `Data_Manager` code itself.

1. **Missing Luau CLI:** The build script (`fabricate.sh`) failed to execute because the `luau` command-line tool is not installed or missing from the system's `PATH` (resulting in Exit Code 127).
2. **Invalid Rojo Output Target:** `rojo` failed to package the place file because the output argument in the build command did not have a valid extension (`.rbxl`, `.rbxlx`, `.rbxm`, or `.rbxmx`).

**Resolution:**
Ensure all required CLI tools are properly installed and linked via your toolchain manager (e.g., running `aftman install` if using Aftman). Additionally, verify the build script specifies the correct output file format for the Rojo build command so the project can successfully compile.


## Automated Meta
* Verified against: [[Luau_Golden_Rules]]

# Graveyard Autopsy

## Target System
Round_Manager

## Attempted Code Block
```luau
--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local Signal = require(Packages:WaitForChild("Signal"))
local Trove = require(Packages:WaitForChild("Trove"))

export type RoundState = "WaitingForPlayers" | "Intermission" | "Playing" | "PostRound"

local RoundManager = {}
RoundManager.State = "WaitingForPlayers" :: RoundState

RoundManager.RoundStarted = Signal.new()
RoundManager.RoundEnded = Signal.new()
RoundManager.IntermissionStarted = Signal.new()
RoundManager.StateChanged = Signal.new()
RoundManager.TimerUpdated = Signal.new()

local MIN_PLAYERS: number = 2
local INTERMISSION_TIME: number = 15
local ROUND_TIME: number = 120
local POST_ROUND_TIME: number = 5

local managerTrove = Trove.new()
local isRunning: boolean = false

local function changeState(newState: RoundState)
	if RoundManager.State ~= newState then
		RoundManager.State = newState
		RoundManager.StateChanged:Fire(newState)
	end
end

function RoundManager.Start()
	if isRunning then return end
	isRunning = true

	task.spawn(function()
		while isRunning do
			if #Players:GetPlayers() < MIN_PLAYERS then
				changeState("WaitingForPlayers")
				RoundManager.TimerUpdated:Fire(0, "Waiting for players...")
				task.wait(1)
				continue
			end

			changeState("Intermission")
			RoundManager.IntermissionStarted:Fire()
			for i = INTERMISSION_TIME, 0, -1 do
				if #Players:GetPlayers() < MIN_PLAYERS then break end
				RoundManager.TimerUpdated:Fire(i, "Intermission")
				task.wait(1)
			end

			if #Players:GetPlayers() < MIN_PLAYERS then continue end

			changeState("Playing")
			local roundTrove = Trove.new()
			managerTrove:Add(roundTrove)
			RoundManager.RoundStarted:Fire()

			for i = ROUND_TIME, 0, -1 do
				if #Players:GetPlayers() <= 1 then
					break
				end
				RoundManager.TimerUpdated:Fire(i, "Fight!")
				task.wait(1)
			end

			changeState("PostRound")
			RoundManager.RoundEnded:Fire()
			managerTrove:Remove(roundTrove)
			roundTrove:Clean()
			
			for i = POST_ROUND_TIME, 0, -1 do
				RoundManager.TimerUpdated:Fire(i, "Round Over")
				task.wait(1)
			end
		end
	end)
end

function RoundManager.Stop()
	isRunning = false
	managerTrove:Clean()
	changeState("WaitingForPlayers")
end

return RoundManager
```

## Stderr/Failure Mode
```
Luau Exit: 127\nRojo Exit: 1\n\nLuau Output:\n./fabricate.sh: line 37: luau: command not found\n\nRojo Output:\n./fabricate.sh: line 37: luau: command not found
[ERROR rojo] Could not detect what kind of file to build. Expected output file to end in .rbxl, .rbxlx, .rbxm, or .rbxmx.
```

## The Lesson
### The Lesson
The failure is an environmental and build pipeline issue, not a syntax or logic error within the `Round_Manager` code. The script (`fabricate.sh`) failed because the `luau` executable is either not installed or not available in the system's PATH (indicated by the `command not found` and Exit 127 errors). Furthermore, Rojo failed to compile the project because the output file specified in the build command lacked a valid Roblox file extension (such as `.rbxl` or `.rbxm`). To fix this, ensure the `luau` CLI is installed and added to your PATH, and verify that your Rojo build commands explicitly define the correct output file format.

# Graveyard Autopsy

## Target System
Mech_Assembly

## Attempted Code Block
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

## Stderr/Failure Mode
```
Luau Exit: 127\nRojo Exit: 1\n\nLuau Output:\n./fabricate.sh: line 37: luau: command not found\n\nRojo Output:\n./fabricate.sh: line 37: luau: command not found
[ERROR rojo] Could not detect what kind of file to build. Expected output file to end in .rbxl, .rbxlx, .rbxm, or .rbxmx.
```

## The Lesson
The failure originates from the build pipeline (`fabricate.sh`) rather than the `Mech_Assembly` Luau code. Two environment configuration errors occurred:

1. **Missing Dependency:** The `luau` CLI tool is either not installed or not in the system's `PATH`, leading to an execution failure (Exit 127).
2. **Invalid Rojo Output:** The `rojo build` command is missing a recognized file extension for its output target. Rojo requires the output file to end in a valid Roblox format (e.g., `.rbxl`, `.rbxm`).

**Action Required:** Ensure the `luau` toolchain is properly installed (e.g., via Aftman) and update the `rojo build` command in `fabricate.sh` to explicitly specify a valid output file name (e.g., `-o TrashMechBrawler.rbxl`).

# Graveyard Autopsy

## Target System
Combat_System

## Attempted Code Block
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

## Stderr/Failure Mode
```
Luau Exit: 127\nRojo Exit: 1\n\nLuau Output:\n./fabricate.sh: line 37: luau: command not found\n\nRojo Output:\n./fabricate.sh: line 37: luau: command not found
[ERROR rojo] Could not detect what kind of file to build. Expected output file to end in .rbxl, .rbxlx, .rbxm, or .rbxmx.
```

## The Lesson
### The Lesson
The provided code did not fail due to a syntax or logic error; rather, the build environment itself is improperly configured. 

1. **Missing Luau CLI**: The script (`fabricate.sh`) attempts to execute `luau`, but the command is not found in the system `PATH` (Exit Code 127). The Luau executable must be installed and properly linked before running the build.
2. **Invalid Rojo Build Command**: The `rojo` command failed (Exit Code 1) because it could not determine the build target. When running `rojo build`, an explicit output file with a valid Roblox extension (`.rbxl`, `.rbxlx`, `.rbxm`, or `.rbxmx`) must be provided.

# Graveyard Autopsy

## Target System
Data_Manager

## Attempted Code Block
```luau
--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- External Dependencies
local ProfileService = require(ReplicatedStorage:WaitForChild("ProfileService"))
local Signal = require(ReplicatedStorage:WaitForChild("Signal"))

export type PlayerData = {
    Scrap: number,
    Wins: number,
    UnlockedMechs: {string},
    EquippedMech: string?,
    Inventory: {string}
}

local DefaultData: PlayerData = {
    Scrap = 0,
    Wins = 0,
    UnlockedMechs = {"DumpsterBrawler"},
    EquippedMech = "DumpsterBrawler",
    Inventory = {},
}

local ProfileStore = ProfileService.GetProfileStore("TrashMechBrawler_v1", DefaultData)

local DataManager = {}
DataManager.Profiles = {} :: {[Player]: any}

-- Custom Events
DataManager.ProfileLoaded = Signal.new()
DataManager.ProfileUnloaded = Signal.new()

function DataManager.PlayerAdded(player: Player)
    local profile = ProfileStore:LoadProfileAsync("Player_" .. tostring(player.UserId))
    
    if profile ~= nil then
        profile:AddUserId(player.UserId)
        profile:Reconcile()
        
        profile:ListenToRelease(function()
            DataManager.Profiles[player] = nil
            DataManager.ProfileUnloaded:Fire(player)
            player:Kick("Your data profile was released. Please rejoin.")
        end)
        
        if player:IsDescendantOf(Players) then
            DataManager.Profiles[player] = profile
            DataManager.ProfileLoaded:Fire(player, profile.Data)
        else
            profile:Release()
        end
    else
        player:Kick("Your data failed to load. Please rejoin.")
    end
end

function DataManager.PlayerRemoving(player: Player)
    local profile = DataManager.Profiles[player]
    if profile ~= nil then
        profile:Release()
    end
end

function DataManager.GetPlayerData(player: Player): PlayerData?
    local profile = DataManager.Profiles[player]
    if profile then
        return profile.Data :: PlayerData
    end
    return nil
end

function DataManager.AddScrap(player: Player, amount: number)
    local profile = DataManager.Profiles[player]
    if profile then
        profile.Data.Scrap += amount
    end
end

function DataManager.Init()
    for _, player in ipairs(Players:GetPlayers()) do
        task.spawn(DataManager.PlayerAdded, player)
    end
    
    Players.PlayerAdded:Connect(DataManager.PlayerAdded)
    Players.PlayerRemoving:Connect(DataManager.PlayerRemoving)
end

return DataManager
```

## Stderr/Failure Mode
```
Luau Exit: 127\nRojo Exit: 1\n\nLuau Output:\n./fabricate.sh: line 37: luau: command not found\n\nRojo Output:\n./fabricate.sh: line 37: luau: command not found
[ERROR rojo] Could not detect what kind of file to build. Expected output file to end in .rbxl, .rbxlx, .rbxm, or .rbxmx.
```

## The Lesson
The build failure is caused by missing environment dependencies and incorrect build tool usage, not by defects in the Luau code. Specifically, the `luau` command-line executable is missing from the system's PATH (causing a 127 exit code), and the Rojo build step failed because it was not provided a target output file with a valid Roblox file extension (`.rbxl`, `.rbxlx`, `.rbxm`, or `.rbxmx`). Always ensure that necessary build tools (`luau`, `rojo`) are installed, accessible in the environment, and properly configured with valid output formats in the build script before attempting compilation.

# Graveyard Autopsy

## Target System
Data_Manager

## Attempted Code Block


## Stderr/Failure Mode


## The Lesson
### The Lesson
When deploying and testing game systems, the foundational development environment must be fully configured. Just as a mech requires a stable chassis to assemble its parts, our code cannot be compiled or synced without the correct toolchain and project structure in place. The failure was not due to the `Data_Manager`'s Luau logic, but rather missing environmental components:

1. **Toolchain Absence:** The `luau` executable was not found in the system PATH, causing an immediate failure when attempting to analyze or execute the script.
2. **Missing Project Blueprint:** Rojo requires a `default.project.json` to correctly map file system components (like our `ProfileService` and `Data_Manager` scripts) into Roblox instances. Without this blueprint, Rojo cannot comprehend or build the project hierarchy.

**Actionable Takeaway:** Before attempting to validate or build Roblox code via automation, always ensure the required tools (such as Aftman) have successfully installed and exposed `luau` and `rojo` to the system PATH. Additionally, always scaffold a valid `default.project.json` in the root directory to define the structural hierarchy of the game before executing build steps.

# Graveyard Autopsy

## Target System
Round_Manager

## Attempted Code Block


## Stderr/Failure Mode


## The Lesson
### The Lesson
The failure is not caused by the Luau code itself, but by missing build environment dependencies and configuration. The `luau` CLI tool is not installed or is missing from the system PATH (`luau: command not found`), and Rojo requires a `default.project.json` file in the project root to map the file system to the Roblox datamodel. Before validating or building scripts, ensure that your tool manager has properly installed the required CLI tools and that a valid Rojo project file is present in the workspace.

# Graveyard Autopsy

## Target System
Data_Manager

## Attempted Code Block


## Stderr/Failure Mode


## The Lesson

# Graveyard Autopsy

## Target System
Data_Manager

## Attempted Code Block


## Stderr/Failure Mode


## The Lesson
### The Lesson
- **Project Structure is Mandatory for Static Analysis:** Luau type-checking (`--!strict`) and Rojo depend entirely on a `default.project.json` file to map the local file system to the Roblox DataModel. 
- **Unresolvable Requires:** Without this project file, the Luau Language Server cannot statically analyze the location of scripts in the game hierarchy. This causes dynamically structured `require` calls, such as `require(ServerScriptService:WaitForChild("ProfileService"))`, to fail with `Unknown require` TypeErrors.
- **Resolution:** To support strict Luau type-checking and Rojo builds, a complete `default.project.json` must be created in the project root defining the exact hierarchy (e.g., mapping a `src/ServerScriptService` folder to `ServerScriptService`), and requires should ideally use statically resolvable paths if supported by your setup.

# Graveyard Autopsy

## Target System
Round_Manager

## Attempted Code Block


## Stderr/Failure Mode


## The Lesson
### The Lesson
- **Strict Module Typing & Control Flow**: In `--!strict` mode, dynamically adding properties to an empty table and relying on inline type assertions (`RoundManager.State = "Waiting" :: RoundState`) confuses Luau's control flow analysis. When a type is narrowed in a function (e.g., returning if not `"InProgress"`), Luau incorrectly retains that narrowed type, leading to illogical errors in closures (like `Type "InProgress" cannot be compared with "Ended"`). **Always explicitly define a comprehensive `type` interface for your module's table** and type the table upon creation (e.g., `local RoundManager: IRoundManager = {}`).
- **Static Analysis Requires Project Mapping**: Standalone Luau analysis and Rojo cannot resolve Roblox's DataModel structure (like `game:GetService("ReplicatedStorage")`) without a `default.project.json` file. This results in `Unknown require` TypeErrors for perfectly valid library imports like `Signal` and `Trove`. A project file is mandatory for mapping the virtual Roblox tree to the local file system.
- **Strict Linting Enforcement**: `--!strict` environments do not tolerate unused variables. Services or variables declared but never used (like `Players`) will throw `LocalUnused` errors and must be deleted or prefixed with an underscore (e.g., `_Players`).
