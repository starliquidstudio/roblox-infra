---
type: tournament_result
status: verified
date: 2026-02-22
---

# Round_Manager

## Winning Code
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


## Automated Meta
* Verified against: [[Luau_Golden_Rules]]
