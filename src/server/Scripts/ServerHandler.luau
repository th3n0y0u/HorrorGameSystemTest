local EventsFolder = game.ReplicatedStorage:WaitForChild("Events")
local FastCast = require(game.ReplicatedStorage.Modules.FastCastRedux)
local ProfileService = require(game.ServerScriptService.Scripts.DataManager)
local RaycastHitBox = require(game.ReplicatedStorage.Modules.RaycastHitboxV4)
local ToReplicate = EventsFolder:WaitForChild("ToReplicate")
local ToDamage = EventsFolder:WaitForChild("ToDamage")
local ToFire = EventsFolder:WaitForChild("ToFire")
local ToReload = EventsFolder:WaitForChild("ToReload")
local ToAim = EventsFolder:WaitForChild("ToAim")
local ToRemove = EventsFolder:WaitForChild("ToRemove")
local ToHide = EventsFolder:WaitForChild("ToHide")
local ToHit = EventsFolder:WaitForChild("ToHit")
local ToReplicateArms = EventsFolder:WaitForChild("ToReplicateArms")

local loadedAimAnims = {}

ToReplicateArms.OnServerEvent:Connect(function(player, NeckC0, RightShoulderC0, LeftShoulderC0)
	if player then
		if NeckC0 and RightShoulderC0 and LeftShoulderC0 then
			player.Character.Torso.Neck.C0 = player.Character.Torso.Neck.C0:Lerp(NeckC0, 0.1)
			player.Character.Torso["Right Shoulder"].C0 = player.Character.Torso["Right Shoulder"].C0:Lerp(RightShoulderC0, 0.1)
			player.Character.Torso["Left Shoulder"].C0 = player.Character.Torso["Left Shoulder"].C0:Lerp(LeftShoulderC0, 0.1)
			
			if player.Character.Torso:FindFirstChild("MainPart") then
				player.Character.Torso.MainPart.C0 = player.Character.Torso.MainPart.C0:Lerp(player.Character.Torso["Right Shoulder"].C0 * CFrame.fromEulerAnglesXYZ(0, math.pi/-2, 0) * CFrame.new(-1, -0.5, 0), 0.5)
			end
		end
	end
end)

ToHit.OnServerEvent:Connect(function(player, hitPoint, normal)
	local impactHole = game.ReplicatedStorage.Effects.ImpactHole:Clone()

	impactHole.Parent = workspace.BulletsFolder
	impactHole.CFrame = CFrame.new(hitPoint, hitPoint + normal) * CFrame.Angles(math.rad(-90), 0, 0)
	
	impactHole.Smoke:Clear()
	wait()
	impactHole.Smoke:Emit(1)
	wait(5)
	impactHole:Destroy()
end)

ToDamage.OnServerEvent:Connect(function(player, enemy, typeOfWeapon)
	local weapon = player.Character:FindFirstChildWhichIsA("Model")
	local character = player.Character or player.CharacterAdded:Wait()
	
	if weapon and player then
		if typeOfWeapon == "Gun" then
			local origin = weapon.WeaponParts.Barrel.Position
			local direction = (origin - enemy.HumanoidRootPart.Position)
			
			local castParams = RaycastParams.new()
			castParams.FilterType = Enum.RaycastFilterType.Blacklist
			castParams.CollisionGroup = "Raycasts"
			castParams.FilterDescendantsInstances = {player.Character:GetDescendants()}
			
			local result = workspace:Raycast(origin, direction, castParams)
			
			if not result then
				if weapon and weapon.Values.Ammo.Value > 0 then
					if enemy then
						enemy:FindFirstChild("Humanoid"):TakeDamage(weapon.Values.Damage.Value)
					end
				end
			end
		elseif typeOfWeapon == "Melee" then
			local debounce = false
			local canHit = true
			
			local Hitbox = RaycastHitBox.new(weapon.Blade)
			Hitbox.Visualizer = false
			
			local loadSwingAnim = character.Humanoid:LoadAnimation(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(weapon.Name.."_Server_Animations").Swing)
			loadSwingAnim:Play()
			wait(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(weapon.Name.."_Server_Animations").Swing.HitBoxTime.Value)
			Hitbox:HitStart()
			Hitbox.OnHit:Connect(function(hit, humanoid)
				if canHit == true then
					canHit = false
					if hit and hit.Parent:FindFirstChild("Humanoid") then
						if hit.Parent ~= player.Character then
							if hit.Parent.Humanoid.Health - weapon.Values.Damage.Value > 0 then
								hit.Parent:FindFirstChild("Humanoid"):TakeDamage(weapon.Values.Damage.Value)
							end
						end
					end
					canHit = true
				end
			end)
			
			loadSwingAnim.Stopped:Wait()
			Hitbox:HitStop()
		elseif typeOfWeapon == "Takedown" then
			local CFrame1 = enemy.Parent.HumanoidRootPart.CFrame.LookVector
			local CFrame2 = character.HumanoidRootPart.CFrame.LookVector
			local Angle = math.deg(math.acos(CFrame1:Dot(CFrame2)))
			local loadPlayerTakedownAnim
			local loadEnemyTakedownAnim 
			enemy.Parent.HumanoidRootPart.Anchored = true
			character.HumanoidRootPart.Anchored = true
			
			local newVector = character.HumanoidRootPart.CFrame * CFrame.new(0, 0, -5)
			enemy.Parent.HumanoidRootPart.CFrame = enemy.Parent.HumanoidRootPart.CFrame.Rotation + Vector3.new(newVector.Position.X, newVector.Position.Y, newVector.Position.Z)
			ToDamage:FireClient(player, enemy.Parent)


			if Angle <= 180 and Angle >= 135 then
				loadPlayerTakedownAnim = character.Humanoid:LoadAnimation(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(weapon.Name.."_Server_Animations").FrontPlayerTakedownAnim)
				loadEnemyTakedownAnim = enemy.Parent.Humanoid:LoadAnimation(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(weapon.Name.."_Server_Animations").FrontEnemyTakedownAnim)
			elseif Angle <= 135 and Angle >= 45 then
				if character.HumanoidRootPart.Orientation.Y > 0 then
					loadPlayerTakedownAnim = character.Humanoid:LoadAnimation(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(weapon.Name.."_Server_Animations").LeftPlayerTakedownAnim)
					loadEnemyTakedownAnim = enemy.Parent.Humanoid:LoadAnimation(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(weapon.Name.."_Server_Animations").LeftEnemyTakedownAnim)
				elseif character.Humanoid.Orientation.Y < 0 then
					loadPlayerTakedownAnim = character.Humanoid:LoadAnimation(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(weapon.Name.."_Server_Animations").RightPlayerTakedownAnim)
					loadEnemyTakedownAnim = enemy.Parent.Humanoid:LoadAnimation(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(weapon.Name.."_Server_Animations").RightEnemyTakedownAnim)
				end
			elseif Angle <= 45 then
				loadPlayerTakedownAnim = character.Humanoid:LoadAnimation(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(weapon.Name.."_Server_Animations").BackPlayerTakedownAnim)
				loadEnemyTakedownAnim = enemy.Parent.Humanoid:LoadAnimation(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(weapon.Name.."_Server_Animations").BackEnemyTakedownAnim)
			end

			repeat wait() until loadPlayerTakedownAnim.Length > 0 and loadEnemyTakedownAnim.Length > 0

			game.ReplicatedStorage.Events.ToTakedown:FireAllClients(enemy.Parent, "Disable", character.HumanoidRootPart.CFrame * CFrame.new(0, 0, -5))
			loadPlayerTakedownAnim:Play()
			loadEnemyTakedownAnim:Play()
			wait(loadPlayerTakedownAnim.Length)
			enemy.Parent.HumanoidRootPart.Anchored = false
			character.HumanoidRootPart.Anchored = false
			enemy.Parent:FindFirstChild("Humanoid"):TakeDamage(weapon.Values.Damage.Value)
			loadPlayerTakedownAnim.Stopped:Wait()
			loadEnemyTakedownAnim.Stopped:Wait()
			game.ReplicatedStorage.Events.ToTakedown:FireAllClients(enemy.Parent, "Enable", nil)
		end
	end
end)

ToReplicate.OnServerEvent:Connect(function(player, weapon)
	if weapon and player then
		if (player.Backpack.Slot1.Value == weapon) or (player.Backpack.Slot2.Value == weapon) or (player.Backpack.Slot3.Value == weapon) then
			local newWeapon = game.ReplicatedStorage.Weapons:FindFirstChild(weapon):Clone()
			local character = player.Character or player.CharacterAdded:Wait()
			local loadEquipAnim = character.Humanoid:LoadAnimation(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(weapon.."_Server_Animations").Equip)
			
			if newWeapon and character:FindFirstChildWhichIsA("Model") == nil then
				for i, v in ipairs(newWeapon:GetDescendants()) do
					if v.Parent:IsA("Folder") or v.Parent == newWeapon then
						if v:IsA("BasePart") and v ~= newWeapon.WeaponParts.MainPart then
							local NewMotor6D = Instance.new("Motor6D")
							NewMotor6D.Name = v.Name
							NewMotor6D.Part0 = newWeapon.WeaponParts.MainPart
							NewMotor6D.Part1 = v
							NewMotor6D.C0 = NewMotor6D.Part0.CFrame:Inverse() * NewMotor6D.Part1.CFrame
							NewMotor6D.Parent = newWeapon.WeaponParts.MainPart
						end
					end
				end
				
				local newMotor6D = Instance.new("Motor6D")
				newMotor6D.Part0 = character.Torso
				newMotor6D.Part1 = newWeapon.WeaponParts.MainPart
				newMotor6D.Parent = character.Torso
				newMotor6D.Name = "MainPart"
				newWeapon.Parent = character

				for i, v in pairs(newWeapon:GetDescendants()) do
					if v:IsA("BasePart") and v.Transparency == 0 then
						v.CastShadow = true
					end
				end
				
				if newWeapon.Name == player.Backpack.Slot1.Value then
					newWeapon.Values.Ammo.Value = player.Backpack.Slot1:WaitForChild("Slot1Ammo").Value
				elseif newWeapon.Name == player.Backpack.Slot2.Value then
					newWeapon.Values.Ammo.Value = player.Backpack.Slot2:WaitForChild("Slot2Ammo").Value 
				elseif newWeapon.Name == player.Backpack.Slot3.Value then
					newWeapon.Values.Ammo.Value = player.Backpack.Slot3:WaitForChild("Slot3Ammo").Value
				end

				character.Animate.Idle.AnimationId = game.ReplicatedStorage.WeaponAnimations:FindFirstChild(weapon.."_Server_Animations").Idle.AnimationId
				character.Animate.Walk.AnimationId = game.ReplicatedStorage.WeaponAnimations:FindFirstChild(weapon.."_Server_Animations").Walk.AnimationId
				
				loadEquipAnim:Play()
				loadEquipAnim.Stopped:Wait()
			end
		end
	end
end)

ToRemove.OnServerEvent:Connect(function(client)
	local character = client.Character or client.CharacterAdded:Wait()
	local weapon = character:FindFirstChildWhichIsA("Model")
	local loadUnequipAnim = character.Humanoid:LoadAnimation(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(weapon.Name.."_Server_Animations").Unequip)
	
	if weapon and character then
		if weapon.Name == client.Backpack.Slot1.Value then
			client.Backpack.Slot1.Slot1Ammo.Value = weapon.Values.Ammo.Value
		elseif weapon.Name == client.Backpack.Slot2.Value then
			client.Backpack.Slot2.Slot2Ammo.Value = weapon.Values.Ammo.Value
		elseif weapon.Name == client.Backpack.Slot3.Value then
			client.Backpack.Slot3.Slot3Ammo.Value = weapon.Values.Ammo.Value
		end
	
		repeat wait() until loadUnequipAnim.Length > 0
		loadUnequipAnim:Play()
		wait(loadUnequipAnim.Length * 0.99)
		loadUnequipAnim:AdjustSpeed(0)
		weapon:Destroy()
		character.Torso.MainPart:Destroy()
		
		character.Animate.Idle.AnimationId = game.ReplicatedStorage.WeaponAnimations:FindFirstChild("Empty_Animations").Idle.AnimationId
	end
end)

ToFire.OnServerEvent:Connect(function(client, origin, endposition)
	local weapon = client.Character:FindFirstChildWhichIsA("Model")
	
	if weapon and weapon.Values.Ammo.Value > 0 then
		local character = client.Character or client.CharacterAdded:Wait()
		local newShell = game.ReplicatedStorage:FindFirstChild(weapon.BulletCasing:FindFirstChildWhichIsA("StringValue").Name):Clone()
		
		local function ejectShell()
			wait(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(weapon.Name.."_Server_Animations").Fire.EjectRoundTime.Value)
			newShell.CanCollide = true
			newShell.Name = "BulletCasing"..math.random(1, 999999)
			newShell.Position = weapon.BulletCasing.Position
			newShell.Parent = workspace.ObjectsFolder
			newShell:SetNetworkOwner(nil)
			newShell.Velocity = (weapon.WeaponParts.Barrel.CFrame.rightVector) * 7.5 + Vector3.new(0, math.random(10, 30), math.random(-5, 5))
			newShell.RotVelocity = Vector3.new(0, math.random(50, 360), 0)
			ToHide:FireAllClients(client, newShell.Name)
		end
		
		weapon.Values.Ammo.Value -= 1
		ToFire:FireAllClients(client, character:FindFirstChildWhichIsA("Model").WeaponParts.Barrel.Position, endposition)
		
		local playSound = coroutine.wrap(function()
			local newSound = weapon.Sounds.Fire:Clone()
			newSound.Parent = weapon.WeaponParts.Barrel
			newSound:Play()
			wait(newSound.TimeLength + 2)
			newSound.Parent = nil
			newSound:Destroy()
		end)
		
		
		playSound()
		local loadFireAnim = character.Humanoid:LoadAnimation(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(weapon.Name.."_Server_Animations").Fire)
		loadFireAnim:Play()
		
		if weapon.Values.IsBoltAction.Value == false then
			ejectShell()
		end
		
		loadFireAnim.Stopped:Wait()
		
		if weapon.Values.IsBoltAction.Value == true then
			local loadLoadAnim = character.Humanoid:LoadAnimation(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(weapon.Name.."_Server_Animations").Load)
			loadLoadAnim:Play()
			ejectShell()
			loadLoadAnim.Stopped:Wait()
		end
		
		wait(5)
		newShell:Destroy()
	end
end)

ToReload.OnServerEvent:Connect(function(player)
	local weapon = player.Character:FindFirstChildWhichIsA("Model")
	
	if weapon.Values.Ammo.Value < weapon.Values.MaxAmmo.Value then
		local character = player.Character or player.CharacterAdded:Wait()
		
		if weapon.Values.IsBoltAction.Value == true then
			local isPlayingAnimation = false
			local loadAmmo = weapon.Values.MaxAmmo.Value - weapon.Values.Ammo.Value
			local loadedStartupAnim = character.Humanoid:LoadAnimation(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(weapon.Name.."_Server_Animations").Startup)
			local loadedEndAnim = character.Humanoid:LoadAnimation(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(weapon.Name.."_Server_Animations").EndLoad)
			local loadedclipAnim = character.Humanoid:LoadAnimation(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(weapon.Name.."_Server_Animations").ClipReload)
			local loadedroundAnim = character.Humanoid:LoadAnimation(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(weapon.Name.."_Server_Animations").LoadRound)
			local loadedhandAnim = character.Humanoid:LoadAnimation(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(weapon.Name.."_Server_Animations").SingleHand)
			loadedStartupAnim:Play()
			loadedStartupAnim.Stopped:Wait()

			while wait() do
				if isPlayingAnimation == false then

					if loadAmmo >= 5 then
						isPlayingAnimation = true
						loadedclipAnim:Play()
						loadedclipAnim.Stopped:Wait()
						loadAmmo -= 5
						isPlayingAnimation = false
					elseif loadAmmo < 5 and loadAmmo > 0 then
						isPlayingAnimation = true
						loadedhandAnim:Play()
						loadedhandAnim.Stopped:Wait()
						repeat wait()
							loadedroundAnim:Play()
							loadedroundAnim.Stopped:Wait()
							loadAmmo -= 1
						until loadAmmo <= 0 
						isPlayingAnimation = false
					elseif loadAmmo <= 0 then
						break
					end
				end
			end
			
			loadedEndAnim:Play()
			loadedEndAnim.Stopped:Wait()
		else
			if weapon.Values.Ammo.Value > 0 then
				local loadReloadAnim = character.Humanoid:LoadAnimation(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(weapon.Name.."_Server_Animations").TacticalReload)
				loadReloadAnim:Play()
				loadReloadAnim.Stopped:Wait()
			else
				local loadReloadAnim = character.Humanoid:LoadAnimation(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(weapon.Name.."_Server_Animations").Reload)
				loadReloadAnim:Play()
				loadReloadAnim.Stopped:Wait()
			end
		end
		
		weapon.Values.Ammo.Value = weapon.Values.MaxAmmo.Value
	end
end)

ToAim.OnServerEvent:Connect(function(player, aim)
	local weapon = player.Character:FindFirstChildWhichIsA("Model")
	
	if weapon then
		local character = player.Character or player.CharacterAdded:Wait()
		
		if game.ReplicatedStorage.WeaponAnimations:FindFirstChild(weapon.Name.."_Server_Animations"):FindFirstChild("AimIn") then
			if aim == true then
				if loadedAimAnims[player.Name] == nil then
					local loadAimInAnim = character.Humanoid:LoadAnimation(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(weapon.Name.."_Server_Animations").AimIn)
					loadedAimAnims[player.Name] = loadAimInAnim
					loadAimInAnim:Play()
					character.Humanoid:ChangeState(Enum.HumanoidStateType.Landed)
					character.Humanoid.WalkSpeed = 12
				end
			elseif aim == false then
				if loadedAimAnims[player.Name] then
					loadedAimAnims[player.Name]:Stop()
					loadedAimAnims[player.Name] = nil
					character.Humanoid:ChangeState(Enum.HumanoidStateType.Landed)
					character.Humanoid.WalkSpeed = 16
				end
			end
		end
	end
end)

game.Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(character)
		repeat wait() until character:FindFirstChild("Animate")
		character.Animate.Idle.AnimationId = game.ReplicatedStorage.WeaponAnimations:FindFirstChild("Empty_Animations").Idle.AnimationId
		character.Animate.Walk.AnimationId = game.ReplicatedStorage.WeaponAnimations:FindFirstChild("Empty_Animations").Walk.AnimationId
		
		for i, v in pairs(player.Character:GetChildren()) do
			if v:IsA("Part") then
				v.CollisionGroup = "Players"
			end
		end
	end)
end)