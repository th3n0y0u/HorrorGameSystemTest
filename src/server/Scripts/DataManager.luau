local ProfileService = require(script.ProfileService)
local Players = game:GetService("Players")
local Profiles = {}
local DataManager = {}
local ProfileStore = ProfileService.GetProfileStore(
	"Player",
	{
		Money = 0;
		Wins = 0;
	}
)

local function onPlayerAdded(player)
	local profile = ProfileStore:LoadProfileAsync(
		"Player_" .. player.UserId,
		"ForceLoad"
	)
	
	local Slot1 = Instance.new("StringValue")
	Slot1.Value = "Butcher's Knife"
	Slot1.Name = "Slot1"
	Slot1.Parent = player.Backpack
	
	local Slot2 = Instance.new("StringValue")
	Slot2.Value = "M1911"
	Slot2.Name = "Slot2"
	Slot2.Parent = player.Backpack
	
	local Slot3 = Instance.new("StringValue")
	Slot3.Value = "MAS-38"
	Slot3.Name = "Slot3"
	Slot3.Parent = player.Backpack
	
	local Slot1Ammo = Instance.new("IntValue")
	Slot1Ammo.Value = game.ReplicatedStorage.Weapons:FindFirstChild(Slot1.Value).Values.Ammo.Value
	Slot1Ammo.Name = "Slot1Ammo"
	Slot1Ammo.Parent = Slot1
	
	local Slot2Ammo = Instance.new("IntValue")
	Slot2Ammo.Value = game.ReplicatedStorage.Weapons:FindFirstChild(Slot2.Value).Values.Ammo.Value
	Slot2Ammo.Name = "Slot2Ammo"
	Slot2Ammo.Parent = Slot2
	
	local Slot3Ammo = Instance.new("IntValue")
	Slot3Ammo.Value = game.ReplicatedStorage.Weapons:FindFirstChild(Slot3.Value).Values.Ammo.Value
	Slot3Ammo.Name = "Slot3Ammo"
	Slot3Ammo.Parent = Slot3
	
	player.CharacterAdded:Connect(function()
		print("TEST")
		local Slot1 = Instance.new("StringValue")
		Slot1.Value = "Mauser M1916"
		Slot1.Name = "Slot1"
		Slot1.Parent = player.Backpack

		local Slot2 = Instance.new("StringValue")
		Slot2.Value = "M1911"
		Slot2.Name = "Slot2"
		Slot2.Parent = player.Backpack

		local Slot3 = Instance.new("StringValue")
		Slot3.Value = "MAS-38"
		Slot3.Name = "Slot3"
		Slot3.Parent = player.Backpack

		local Slot1Ammo = Instance.new("IntValue")
		Slot1Ammo.Value = game.ReplicatedStorage.Weapons:FindFirstChild(Slot1.Value).Values.Ammo.Value
		Slot1Ammo.Name = "Slot1Ammo"
		Slot1Ammo.Parent = Slot1

		local Slot2Ammo = Instance.new("IntValue")
		Slot2Ammo.Value = game.ReplicatedStorage.Weapons:FindFirstChild(Slot2.Value).Values.Ammo.Value
		Slot2Ammo.Name = "Slot2Ammo"
		Slot2Ammo.Parent = Slot2

		local Slot3Ammo = Instance.new("IntValue")
		Slot3Ammo.Value = game.ReplicatedStorage.Weapons:FindFirstChild(Slot3.Value).Values.Ammo.Value
		Slot3Ammo.Name = "Slot3Ammo"
		Slot3Ammo.Parent = Slot3
	end)
	
	if profile then
		profile:ListenToRelease(function()
			Profiles[player] = nil
			player:Kick()
		end)
		
		if player:IsDescendantOf(Players) then
			Profiles[player] = profile
			
			--Slot1.Value = profile.Data.Slot1
		else
			profile:Release()
		end
	else
		player:Kick()
	end
end

local function onPlayerRemoving(player)
	local profile = Profiles[player]
	if profile then
		--profile.Data.Slot1 = player.TowerSlots.Slot1.Value
		profile:Release()
	end
end

Players.PlayerRemoving:Connect(onPlayerRemoving)
Players.PlayerAdded:Connect(onPlayerAdded)

function DataManager:Get(player)
	local profile = Profiles[player]
	
	if profile then
		return profile.Data
	end
end

return DataManager
