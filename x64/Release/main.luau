local Players = game:GetService("Players")
local player = Players.LocalPlayer

local WALK_SPEED = 200

local function setSpeed(character)
    local humanoid = character:WaitForChild("Humanoid")
    humanoid.WalkSpeed = WALK_SPEED
end

if player.Character then
    setSpeed(player.Character)
end

player.CharacterAdded:Connect(setSpeed)