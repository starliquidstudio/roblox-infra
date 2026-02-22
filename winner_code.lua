--!strict
local Signal = require(game.ReplicatedStorage.Common.Signal)
local Trove = require(game.ReplicatedStorage.Common.Trove)

local SecureRemote = {}
SecureRemote.__index = SecureRemote

function SecureRemote.new(remoteName: string)
    local self = setmetatable({}, SecureRemote)
    self._trove = Trove.new()
    self._event = Instance.new("RemoteEvent")
    self._event.Name = remoteName
    self._event.Parent = game.ReplicatedStorage
    self._trove:Add(self._event)
    return self
end

function SecureRemote:FireClient(player: Player, ...)
    self._event:FireClient(player, ...)
end

return SecureRemote
