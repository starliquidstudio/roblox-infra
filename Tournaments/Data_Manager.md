---
type: tournament_result
status: verified
date: 2026-02-22
---

# Data_Manager

## Winning Code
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


## Automated Meta
* Verified against: [[Luau_Golden_Rules]]
