local player = game.Players.LocalPlayer
local Mouse = player:GetMouse()
local character = player.Character or player.CharacterAdded:Wait()
local Torso = character:WaitForChild("Torso")
local rightShoulder = Torso:WaitForChild("Right Shoulder")
local leftShoulder = Torso:WaitForChild("Left Shoulder")
local EventsFolder = game.ReplicatedStorage:WaitForChild("Events")
local Camera = game.Workspace.CurrentCamera

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Main = require(game.ReplicatedStorage.Modules.MainModule)
local Spring = require(game.ReplicatedStorage.Modules.SpringModule)
local ToFire = EventsFolder:WaitForChild("ToFire")
local ToReplicate = EventsFolder:WaitForChild("ToReplicate")
local ToReload = EventsFolder:WaitForChild("ToReload")
local ToAim = EventsFolder:WaitForChild("ToAim")
local ToRemove = EventsFolder:WaitForChild("ToRemove")
local ToHide = EventsFolder:WaitForChild("ToHide")
local ToDamage = EventsFolder:WaitForChild("ToDamage")
local ToStopAnims = EventsFolder:WaitForChild("ToStopAnims")
local ToTakedown = EventsFolder:WaitForChild("ToTakedown")
local ToReplicateArms = EventsFolder:WaitForChild("ToReplicateArms")
local ToCancelTakedown = EventsFolder:WaitForChild("ToCancelTakedown")
local MainGUI = player.PlayerGui:WaitForChild("MainGUI")
local FormerNeckC0 = character.Torso.Neck.C0
local FormerLeftShoulderC0 = character.Torso["Left Shoulder"].C0
local FormerRightShoulderC0 = character.Torso["Right Shoulder"].C0
local RecoilSpring = Spring.new()
local BobbingSpring = Spring.new()
local SwaySpring = Spring.new()
local canFire = true
local isPlayingHoldingMouse = false
local isReloading = false
local isTakedown = false
local isAiming = false
local isDead = false
local Gun
local ViewModel
local FireRate
local AmmoAmount
local MaxAmmoAmount
local SpringFunction

local function setUp()
	Main.weldWeapon(Gun)
	ViewModel.Parent = game.Workspace.Camera
end

local function loadViewModel()
	SpringFunction = game:GetService("RunService").RenderStepped:Connect(function(dt)
		if isDead == false then
			if AmmoAmount and MaxAmmoAmount and Gun.Values.IsGun.Value == true then
				MainGUI.WeaponStuffs.Ammo.Text = AmmoAmount.Value.."/"..MaxAmmoAmount.Value
			else
				MainGUI.WeaponStuffs.Ammo.Text = "---/---"
			end
			
			if player.Character.Humanoid.MoveDirection:Dot(workspace.CurrentCamera.CFrame.RightVector) > 0.75 then
				Main.lean("Right", ViewModel, Gun)
			elseif player.Character.Humanoid.MoveDirection:Dot(workspace.CurrentCamera.CFrame.RightVector) < -0.75 then
				Main.lean("Left", ViewModel, Gun)
			elseif player.Character.Humanoid.MoveDirection:Dot(workspace.CurrentCamera.CFrame.LookVector) > 0.75 then
				if isAiming == false then
					Main.lean("Forward", ViewModel, Gun)
				end
			elseif player.Character.Humanoid.MoveDirection:Dot(workspace.CurrentCamera.CFrame.LookVector) < -0.75 then
				if isAiming == false then
					Main.lean("Backward", ViewModel, Gun)
				end
			else
				Main.lean(nil, ViewModel, Gun)
			end
			
			local cameraDirection = character:WaitForChild("HumanoidRootPart").CFrame:ToObjectSpace(Camera.CFrame).lookVector
			
			local setUpArms = coroutine.wrap(function()
				if Torso:FindFirstChild("Neck") and Torso:FindFirstChild("MainPart") then
					local mouse = (Mouse.Hit.Position - character.Head.Position).Unit
					local rightX, rightY, rightZ = character.Torso["Right Shoulder"].C0:ToEulerAnglesYXZ()
					local leftX, leftY, leftZ = character.Torso["Left Shoulder"].C0:ToEulerAnglesYXZ()
					
					local NeckC0 = CFrame.new(0, 1, 0) * CFrame.Angles(math.pi - math.acos(mouse:Dot(Vector3.new(0, 1, 0))), math.pi, 0)
					local RightShoulderC0 = (character.Torso["Right Shoulder"].C0 * CFrame.Angles(0, 0, -rightZ)) * CFrame.Angles(0, 0, math.asin((Mouse.Hit.Position - Mouse.Origin.Position).Unit.Y))
					local LeftShoulderC0 = (character.Torso["Left Shoulder"].C0 * CFrame.Angles(0, 0, -leftZ)) * CFrame.Angles(0, 0, math.asin((-Mouse.Hit.Position + Mouse.Origin.Position).Unit.Y))
					
					if isReloading == false then
						ToReplicateArms:FireServer(NeckC0, RightShoulderC0, LeftShoulderC0)
					else
						ToReplicateArms:FireServer(FormerNeckC0, FormerRightShoulderC0, FormerLeftShoulderC0)
					end
				end
			end)
			
			if canFire == true then
				RecoilSpring:shove(Vector3.new(0, 0, 0))
			end
			
			setUpArms()
			Main.update(ViewModel, Gun, dt, RecoilSpring, BobbingSpring, SwaySpring)
		end
	end)

	Main.equip(ViewModel, Gun, game.ReplicatedStorage.WeaponAnimations:FindFirstChild(Gun.Name.."_Animations").Idle, game.ReplicatedStorage.WeaponAnimations:FindFirstChild(Gun.Name.."_Animations").Equip)
	ToReplicate:FireServer(Gun.Name)
	
	MainGUI.Weapons.Image1.ImageColor3 = Color3.new(1, 1, 1)
	MainGUI.Weapons.GunImage1.ImageColor3 = Color3.new(1, 1, 1)
	MainGUI.Weapons.Image2.ImageColor3 = Color3.new(1, 1, 1)
	MainGUI.Weapons.GunImage2.ImageColor3 = Color3.new(1, 1, 1)
	MainGUI.Weapons.Image3.ImageColor3 = Color3.new(1, 1, 1)
	MainGUI.Weapons.GunImage3.ImageColor3 = Color3.new(1, 1, 1)
	
	if player.Backpack.Slot1.Value == Gun.Name then
		MainGUI.Weapons.Image1.ImageColor3 = Color3.new(0.266667, 0.266667, 0.266667)
		MainGUI.Weapons.GunImage1.ImageColor3 = Color3.new(0.266667, 0.266667, 0.266667)
	elseif player.Backpack.Slot2.Value == Gun.Name then
		MainGUI.Weapons.Image2.ImageColor3 = Color3.new(0.266667, 0.266667, 0.266667)
		MainGUI.Weapons.GunImage2.ImageColor3 = Color3.new(0.266667, 0.266667, 0.266667)
	elseif player.Backpack.Slot3.Value == Gun.Name then
		MainGUI.Weapons.Image3.ImageColor3 = Color3.new(0.266667, 0.266667, 0.266667)
		MainGUI.Weapons.GunImage3.ImageColor3 = Color3.new(0.266667, 0.266667, 0.266667)
	end
end

local function shoot(dt)
	if Gun then
		for i, v in pairs(game.Workspace:GetChildren()) do
			if v:IsA("Sound") then
				if not v.IsPlaying then
					v:Destroy()
				end
			end
		end
		
		if isPlayingHoldingMouse then
			if Gun.Values.IsGun.Value == true then
				if canFire and AmmoAmount.Value > 0 then
					local recoilValues
					canFire = false
					AmmoAmount.Value -= 1
					
					if Gun.Values.RecoilValues.isRandom == true then
						recoilValues = Vector3.new(
							math.random(-Gun.Values.RecoilValues.RecoilX.Value, Gun.Values.RecoilValues.RecoilX.Value),
							math.random(-Gun.Values.RecoilValues.RecoilY.Value, Gun.Values.RecoilValues.RecoilY.Value),
							math.random(-Gun.Values.RecoilValues.RecoilZ.Value, Gun.Values.RecoilValues.RecoilZ.Value)
						)
						
						RecoilSpring:shove(recoilValues)
						
					else
						recoilValues = Vector3.new(Gun.Values.RecoilValues.RecoilX.Value, Gun.Values.RecoilValues.RecoilY.Value, Gun.Values.RecoilValues.RecoilZ.Value)
						RecoilSpring:shove(recoilValues)
					end
					
					for i, v in pairs(Gun.WeaponParts.Barrel:GetChildren()) do
						if v:IsA("ParticleEmitter") then
							v:Clear()
							v:Emit(3)
						end
					end
					
					local additionrecoil = coroutine.wrap(function()
						for i, v in pairs(Gun.Values.RecoilValues:GetChildren()) do
							if v:IsA("Folder") then
								RecoilSpring:shove(Vector3.new(
									v.RecoilX.Value, 
									math.random(-v.RecoilY.Value, v.RecoilY.Value),
									v.RecoilZ.Value
									)
								)
							end
						end
					end)
					
					additionrecoil()
					
					local castParams = RaycastParams.new()
					castParams.FilterType = Enum.RaycastFilterType.Blacklist
					castParams.FilterDescendantsInstances = {ViewModel:GetDescendants(), character:GetDescendants(), Gun:GetDescendants()}
					
					local Mouse = Main.getMouse(500, castParams)
					
					Main.cast(Gun.WeaponParts.Barrel.Position, Mouse, 500, true)
					ToFire:FireServer(Gun.WeaponParts.Barrel.Position, Mouse)
					
					if Gun.Values:FindFirstChild("IsBoltAction").Value == true then
						
						wait(.2)
						isAiming = false
						Main.aim(false, ViewModel, Gun)
						ToAim:FireServer(false)
						wait(.01)
						RecoilSpring:shove(-recoilValues / 2)
						
						local LoadSound = Gun.Sounds.Load:Clone()
						LoadSound.Parent = game.Workspace
						LoadSound:Play()
						
						local loadFireAnim = ViewModel.AnimationController:LoadAnimation(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(Gun.Name.."_Animations").Fire)
						loadFireAnim:Play()

						loadFireAnim.Stopped:Wait()
						LoadSound.Parent = nil
						LoadSound:Destroy()
						canFire = true
					else
						local newShell = game.ReplicatedStorage.BulletCasing2:Clone()
						local loadFireAnim = ViewModel.AnimationController:LoadAnimation(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(Gun.Name.."_Animations").Fire)
						
						loadFireAnim:Play()
						wait(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(Gun.Name.."_Animations").Fire.EjectRoundTime.Value)
						
						newShell.Transparency = 0
						newShell.CanCollide = true
						newShell.Name = "BulletCasing"..math.random(1, 999999)
						newShell.Position = Gun.BulletCasing.Position
						newShell.Parent = workspace.ObjectsFolder
						newShell.Velocity = (Gun.WeaponParts.Barrel.CFrame.rightVector) * (-7.5) + Vector3.new(0, math.random(10, 30), math.random(-5, 5))
						newShell.RotVelocity = Vector3.new(0, math.random(50, 360), 0)
						
						wait(0.01)
						RecoilSpring:shove(-recoilValues / 2)
						wait(FireRate.Value)
						canFire = true
						wait(5)
						newShell:Destroy()
					end
				end
			else
				if canFire and isTakedown == false then
					canFire = false 
					Main.throw(ViewModel, Gun, game.ReplicatedStorage.WeaponAnimations:FindFirstChild(Gun.Name.."_Animations").Swing)
					canFire = false
					wait(1)
					canFire = true
				end
			end
		end
	end
end

ToCancelTakedown.OnClientEvent:Connect(function(targettedChar)
	if targettedChar then
		local isCancelled = false
		local count = 0
		MainGUI.Alert.Visible = true
		
		UserInputService.InputBegan:Connect(function(input, gameProcessed)
			if input.KeyCode == Enum.KeyCode.E then
				if count < 25 then
					count += 1
					local newBorder = script.Border:Clone()
					
					newBorder.Parent = MainGUI.Alert.Key
					
					newBorder:TweenSizeAndPosition(UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Sine, 0.05)
					wait(0.05)
					newBorder:Destroy()
				else
					isCancelled = true
				end
			end
		end)
		
		repeat wait(.05)
			local randomX = math.random(-10, 10)
			local randomY = math.random(-10, 10)
			
			if randomX ~= 0 and randomY ~= 0 then
				MainGUI.Alert.Rotation = math.random(-15, 15)
				MainGUI.Alert:TweenPosition(UDim2.new(0.417 + (1 / (randomX * 100)), 0, 0.556 + (1 / (randomY * 100)), 0), Enum.EasingDirection.Out, Enum.EasingStyle.Sine, 0.05)
			end
		until isCancelled == true
		
		ToCancelTakedown:FireServer(targettedChar)
		MainGUI.Alert.Visible = false
	else
		MainGUI.Alert.Visible = false
	end
end)

ToTakedown.OnClientEvent:Connect(function(object, onoff, position)
	if onoff == "Disable" then
		object.Torso["Left Hip"].Enabled = true
		object.Torso["Right Hip"].Enabled = true
		object.Torso["Fake Left Hip"].Enabled = false
		object.Torso["Fake Right Hip"].Enabled = false
		object.HumanoidRootPart.CFrame = position
		game.Players:GetPlayerFromCharacter(object).PlayerScripts.Animate.Disabled = true
	elseif onoff == "Enable" then
		object.Torso["Left Hip"].Enabled = false
		object.Torso["Right Hip"].Enabled = false
		object.Torso["Fake Left Hip"].Enabled = true
		object.Torso["Fake Right Hip"].Enabled = true
		game.Players:GetPlayerFromCharacter(object).PlayerScripts.Animate.Disabled = false
	end
end)

ToFire.OnClientEvent:Connect(function(client, origin, endposition)
	if client ~= game.Players.LocalPlayer then
		local weapon = client.Character:FindFirstChildWhichIsA("Model")
		local character = player.Character or player.CharacterAdded:Wait()
		
		local loadIdleAnim = character.Humanoid:LoadAnimation(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(weapon.Name.."_Server_Animations").Idle)
		loadIdleAnim:Play()
		
		Main.cast(origin, endposition, 500, false)
	end
end)

ToHide.OnClientEvent:Connect(function(client, shell)
	if client ~= game.Players.LocalPlayer then
		repeat wait() until workspace.ObjectsFolder[shell]
		if workspace.ObjectsFolder[shell] then
			workspace.ObjectsFolder:FindFirstChild(shell).Transparency = 0
		end
	end
end)

ToStopAnims.OnClientEvent:Connect(function(char)
	if char then
		local animTracks = char.Humanoid.Animator:GetPlayingAnimationTracks()

		for i, track in ipairs(animTracks) do
			track:Stop()
		end
	end
end)

ToDamage.OnClientEvent:Connect(function(enemy)
	isTakedown = true
	Camera.CameraType = Enum.CameraType.Scriptable
	enemy.HumanoidRootPart.Anchored = true
	
	local newVector = character.HumanoidRootPart.CFrame * CFrame.new(0, 0, -5)
	enemy.HumanoidRootPart.CFrame = enemy.HumanoidRootPart.CFrame.Rotation + Vector3.new(newVector.Position.X, newVector.Position.Y, newVector.Position.Z)

	local newTween = TweenService:Create(Camera, TweenInfo.new(.25, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {CFrame = CFrame.lookAt(Camera.CFrame.Position, Vector3.new(enemy.Head.Position.X, enemy.Head.Position.Y, enemy.Head.Position.Z))})
	newTween:Play()
	
	local animTracks = enemy.Humanoid:GetPlayingAnimationTracks()

	for i, track in ipairs(animTracks) do
		track:Stop()
	end
	
	local loadPlayerTakedownAnim = ViewModel.AnimationController:LoadAnimation(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(Gun.Name.."_Animations").PlayerTakedownAnim)
	local loadEnemyTakedownAnim = enemy.Humanoid:LoadAnimation(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(Gun.Name.."_Animations").EnemyTakedownAnim)
	
	local playTakedown = coroutine.wrap(function()
		local TakedownSound = Gun.Sounds.Takedown:Clone()
		TakedownSound.Parent = game.Workspace
		TakedownSound:Play()
	end)
	
	playTakedown()
	loadPlayerTakedownAnim:Play()
	loadEnemyTakedownAnim:Play()
	wait(loadPlayerTakedownAnim.Length)
	enemy.HumanoidRootPart.Anchored = false
	Camera.CameraType = Enum.CameraType.Custom
	isTakedown = false
	loadPlayerTakedownAnim.Stopped:Wait()
	loadEnemyTakedownAnim.Stopped:Wait()
end)

game:GetService("UserInputService").InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		if isReloading == false then
			isPlayingHoldingMouse = true
		end
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
		if isReloading == false and canFire == true then
			if Gun then
				if Gun.Values.IsGun.Value == true then
					local AimInSound = Gun.Sounds.AimIn:Clone()
					AimInSound.Parent = game.Workspace
					AimInSound:Play()

					isAiming = true
					Main.aim(true, ViewModel, Gun)
					ToAim:FireServer(true)
					wait(AimInSound.TimeLength)
					AimInSound.Parent = nil
					AimInSound:Destroy()
				end
			end
		end
	elseif input.KeyCode == Enum.KeyCode.R then
		if (AmmoAmount.Value < MaxAmmoAmount.Value) and (isReloading == false) and (canFire == true) and (Gun.Values.IsGun.Value == true) then
			isReloading = true
			ToReload:FireServer()
			isAiming = false
			Main.aim(false, ViewModel, Gun)
			Main.lean("Forward", ViewModel, Gun)
			
			if Gun.Values.IsBoltAction.Value == true then
				AmmoAmount.Value = Main.reload(ViewModel, Gun, game.ReplicatedStorage.WeaponAnimations:FindFirstChild(Gun.Name.."_Animations").Reload, game.ReplicatedStorage.WeaponAnimations:FindFirstChild(Gun.Name.."_Animations").Startup, game.ReplicatedStorage.WeaponAnimations:FindFirstChild(Gun.Name.."_Animations").SingleHand, game.ReplicatedStorage.WeaponAnimations:FindFirstChild(Gun.Name.."_Animations").ClipReload, game.ReplicatedStorage.WeaponAnimations:FindFirstChild(Gun.Name.."_Animations").LoadRound, game.ReplicatedStorage.WeaponAnimations:FindFirstChild(Gun.Name.."_Animations").EndLoad)
			else
				AmmoAmount.Value = Main.reload(ViewModel, Gun, game.ReplicatedStorage.WeaponAnimations:FindFirstChild(Gun.Name.."_Animations").Reload, game.ReplicatedStorage.WeaponAnimations:FindFirstChild(Gun.Name.."_Animations").TacticalReload, AmmoAmount)
			end

			MainGUI.WeaponStuffs.Ammo.Text = AmmoAmount.Value.."/"..MaxAmmoAmount.Value
			isReloading = false
		end
	elseif input.KeyCode == Enum.KeyCode.One then
		if canFire == true then
			local canEquip = true
			
			if ViewModel then
				if ViewModel:FindFirstChildWhichIsA("Model").Name ~= player.Backpack.Slot1.Value then
					ToRemove:FireServer()
					Main.unequip(ViewModel, Gun, game.ReplicatedStorage.WeaponAnimations:FindFirstChild(Gun.Name.."_Animations").Unequip)
				else
					canEquip = false
				end
			end
			
			if canEquip == true then
				if Gun then
					local loadTestAnim = ViewModel:WaitForChild("AnimationController"):LoadAnimation(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(Gun.Name.."_Animations").Unequip)
					repeat wait() until loadTestAnim.Length > 0
					wait(loadTestAnim.Length)
					workspace.Camera:ClearAllChildren()
					SpringFunction:Disconnect()
				else
					wait(0.3)
				end
				
				Gun = game.ReplicatedStorage.Weapons:WaitForChild(player.Backpack.Slot1.Value):Clone() 
				ViewModel = game.ReplicatedStorage.ViewModel:Clone()
				
				if Gun.Values.IsGun.Value == true then
					FireRate = Gun.Values.FireRate
					AmmoAmount = Gun.Values.Ammo
					MaxAmmoAmount = Gun.Values.MaxAmmo
					RecoilSpring = Spring.new()
					BobbingSpring = Spring.new()
					SwaySpring = Spring.new()
				end
				
				isAiming = false
				Main.aim(false, ViewModel, Gun)
				ToAim:FireServer(false)
				setUp()
				loadViewModel()
			end
		end
	elseif input.KeyCode == Enum.KeyCode.Two then
		if canFire == true then
			local canEquip = true

			if ViewModel then
				if ViewModel:FindFirstChildWhichIsA("Model").Name ~= player.Backpack.Slot2.Value then
					ToRemove:FireServer()
					Main.unequip(ViewModel, Gun, game.ReplicatedStorage.WeaponAnimations:FindFirstChild(Gun.Name.."_Animations").Unequip)
				else
					canEquip = false
				end
			end

			if canEquip == true then
				if Gun then
					local loadTestAnim = ViewModel:WaitForChild("AnimationController"):LoadAnimation(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(Gun.Name.."_Animations").Unequip)
					repeat wait() until loadTestAnim.Length > 0
					wait(loadTestAnim.Length)
					workspace.Camera:ClearAllChildren()
					SpringFunction:Disconnect()
				else
					wait(0.3)
				end

				Gun = game.ReplicatedStorage.Weapons:WaitForChild(player.Backpack.Slot2.Value):Clone() 
				ViewModel = game.ReplicatedStorage.ViewModel:Clone()

				if Gun.Values.IsGun.Value == true then
					FireRate = Gun.Values.FireRate
					AmmoAmount = Gun.Values.Ammo
					MaxAmmoAmount = Gun.Values.MaxAmmo
					RecoilSpring = Spring.new()
					BobbingSpring = Spring.new()
					SwaySpring = Spring.new()
				end
				
				isAiming = false
				Main.aim(false, ViewModel, Gun)
				ToAim:FireServer(false)
				setUp()
				loadViewModel()
			end
		end
	elseif input.KeyCode == Enum.KeyCode.Three then
		if canFire == true then
			local canEquip = true
			
			if ViewModel then
				if ViewModel:FindFirstChildWhichIsA("Model").Name ~= player.Backpack.Slot3.Value then
					Main.unequip(ViewModel, Gun, game.ReplicatedStorage.WeaponAnimations:FindFirstChild(Gun.Name.."_Animations").Unequip)
					ToRemove:FireServer() 
				else
					canEquip = false
				end
			end
			
			if canEquip == true then
				if Gun then
					local loadTestAnim = ViewModel:WaitForChild("AnimationController"):LoadAnimation(game.ReplicatedStorage.WeaponAnimations:FindFirstChild(Gun.Name.."_Animations").Unequip)
					repeat wait() until loadTestAnim.Length > 0
					wait(loadTestAnim.Length)
					workspace.Camera:ClearAllChildren()
					SpringFunction:Disconnect()
				else
					wait(0.3)
				end
				
				Gun = game.ReplicatedStorage.Weapons:WaitForChild(player.Backpack.Slot3.Value):Clone() 
				ViewModel = game.ReplicatedStorage.ViewModel:Clone()
				
				if Gun.Values.IsGun.Value == true then
					FireRate = Gun.Values.FireRate
					AmmoAmount = Gun.Values.Ammo
					MaxAmmoAmount = Gun.Values.MaxAmmo
					RecoilSpring = Spring.new()
					BobbingSpring = Spring.new()
					SwaySpring = Spring.new()
				end
				
				isAiming = false
				Main.aim(false, ViewModel, Gun)
				ToAim:FireServer(false)
				setUp()
				loadViewModel()
			end
		end
	end
end)

RunService.RenderStepped:Connect(function()
	character.Humanoid.Died:Connect(function()
		isDead = true
		MainGUI.Enabled = false

		if ViewModel and Gun then
			for i, v in pairs(ViewModel:GetDescendants()) do
				if v:IsA("Part") then
					v.Transparency = 1
				end
			end
			
			Main.unequip(ViewModel, Gun, game.ReplicatedStorage.WeaponAnimations:FindFirstChild(Gun.Name.."_Animations").Unequip)
			Main.died(ViewModel, Gun)
		end

		repeat wait()
			Camera.CameraType = Enum.CameraType.Scriptable
			Camera.CFrame = character.Head.CFrame
		until player.Character.Humanoid.Health > 0

		character = player.Character or player.CharacterAdded:Wait()
		ViewModel = nil
		Gun = nil
		Camera.CameraType = Enum.CameraType.Custom
		Camera.CameraSubject = player.Character.Humanoid

		MainGUI.Enabled = true
		isDead = false
	end)
end)

game:GetService("UserInputService").InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		isPlayingHoldingMouse = false
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
		if Gun then
			if Gun.Values.IsGun.Value == true then
				local AimOutSound = Gun.Sounds.AimOut:Clone()
				AimOutSound.Parent = game.Workspace
				AimOutSound:Play()
				
				isAiming = false
				Main.aim(false, ViewModel, Gun)
				ToAim:FireServer(false)
				
				wait(AimOutSound.TimeLength)
				
				AimOutSound.Parent = nil
				AimOutSound:Destroy()
			end
		end
	end
end)

UserInputService.MouseIconEnabled = false
repeat wait() until player.Backpack:FindFirstChild("Slot1") and player.Backpack:FindFirstChild("Slot2") and player.Backpack:FindFirstChild("Slot3")
MainGUI.Weapons.GunImage1.Image = game.ReplicatedStorage.Images.WeaponImages:FindFirstChild(player.Backpack.Slot1.Value).Value
MainGUI.Weapons.GunImage2.Image = game.ReplicatedStorage.Images.WeaponImages:FindFirstChild(player.Backpack.Slot2.Value).Value
MainGUI.Weapons.GunImage3.Image = game.ReplicatedStorage.Images.WeaponImages:FindFirstChild(player.Backpack.Slot3.Value).Value
RunService.Heartbeat:Connect(shoot)