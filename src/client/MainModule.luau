local Main = {}
local Loop
local player = game.Players.LocalPlayer
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local EventsFolder = game.ReplicatedStorage:WaitForChild("Events")
local FastCast = require(game.ReplicatedStorage.Modules.FastCastRedux)
local tweenInfo = TweenInfo.new(0.01, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)
local ToDamage = EventsFolder:WaitForChild("ToDamage")
local ToHit = EventsFolder:WaitForChild("ToHit")
local MainGUI = player.PlayerGui:WaitForChild("MainGUI")

local idleIsLoaded = false
local canHit = true
local isReloading = false
local isLeaningRight = false
local isLeaningLeft = false
local isAiming = false

function Main.weldWeapon(weapon)
	local MainPart = weapon.WeaponParts.MainPart
	
	for i, v in ipairs(weapon:GetDescendants()) do
		if v.Parent:IsA("Folder") or v.Parent == weapon then
			if v:IsA("BasePart") and v ~= MainPart then
				local NewMotor6D = Instance.new("Motor6D")
				NewMotor6D.Name = v.Name
				NewMotor6D.Part0 = MainPart
				NewMotor6D.Part1 = v
				NewMotor6D.C0 = NewMotor6D.Part0.CFrame:Inverse() * NewMotor6D.Part1.CFrame
				NewMotor6D.Parent = MainPart
			end
		end
	end
end

function Main.getMouse(Distance, castParams)
	local MouseLocation = UserInputService:GetMouseLocation()
	local UnitRay = workspace.Camera:ViewportPointToRay(MouseLocation.X, MouseLocation.Y)
	
	local origin = UnitRay.Origin
	local endP = UnitRay.Direction * Distance
	local Hit = workspace:Raycast(origin, endP, castParams)

	if Hit then
		return Hit.Position
	else
		return UnitRay.Origin + UnitRay.Direction * Distance
	end
end

function Main.cast(origin, endPosition, velocity, canDamage)
	
	local caster = FastCast.new()
	caster.VisualizeCasts = true
	
	local Character = game.Players.LocalPlayer.Character or game.Players.LocalPlayer.CharacterAdded:Wait()
	
	local castParams = RaycastParams.new()
	castParams.FilterType = Enum.RaycastFilterType.Blacklist
	castParams.CollisionGroup = "Raycasts"
	castParams.FilterDescendantsInstances = {Character:GetDescendants()}
	
	local castBehavior = FastCast.newBehavior()
	castBehavior.AutoIgnoreContainer = false
	castBehavior.RaycastParams = castParams
	castBehavior.Acceleration = Vector3.new(0, (-workspace.Gravity / 10), 0)
	castBehavior.CosmeticBulletContainer = workspace:WaitForChild("BulletsFolder")
	castBehavior.CosmeticBulletTemplate = game.ReplicatedStorage.Effects.Bullet:Clone() 
	
	local direction = (endPosition - origin).Unit
	
	caster:Fire(origin, direction, velocity, castBehavior)
	
	local function onlengthchanged(cast, lastPoint, direction, length, velocity, bullet)
		if bullet then
			local newPosition = lastPoint + (direction * length)
			
			bullet.Position = newPosition
		end
	end

	local function onRayHit(cast, result, velocity, bullet)
		local hit = result.Instance
		local hitPoint = result.Position
		local normal = result.Normal
		
		if hit then
			if hit.Parent:FindFirstChild("Humanoid") and canDamage == true then
				ToDamage:FireServer(hit.Parent, "Gun")
			elseif hit.Parent.Parent:FindFirstChild("Humanoid") and canDamage == true then
				ToDamage:FireServer(hit.Parent.Parent, "Gun")
			else
				ToHit:FireServer(hitPoint, normal)
			end
		end
		
		bullet:Destroy()
	end

	caster.LengthChanged:Connect(onlengthchanged)
	caster.RayHit:Connect(onRayHit)
end

function Main.throw(viewmodel, weapon, swingAnim)
	local Character = game.Players.LocalPlayer.Character or game.Players.LocalPlayer.CharacterAdded:Wait()
	local origin = weapon.WeaponParts.MainPart.Position
	local ifhit = false
	
	local castParams = RaycastParams.new()
	castParams.FilterType = Enum.RaycastFilterType.Blacklist
	castParams.CollisionGroup = "Raycasts"
	castParams.FilterDescendantsInstances = {Character:GetDescendants()}
	
	local endPosition = Main.getMouse(500, castParams)
	local caster = FastCast.new()
	caster.VisualizeCasts = true

	local Character = game.Players.LocalPlayer.Character or game.Players.LocalPlayer.CharacterAdded:Wait()

	local castBehavior = FastCast.newBehavior()
	castBehavior.MaxDistance = 5
	castBehavior.AutoIgnoreContainer = false
	castBehavior.RaycastParams = castParams

	local direction = (endPosition - origin).Unit

	caster:Fire(origin, direction, 2500, castBehavior)
	
	local function setSwing()
		local FireSound = weapon.Sounds.Fire:Clone()

		local PlayFireSound = coroutine.wrap(function()
			FireSound.Parent = game.Workspace
			FireSound:Play()
			wait(FireSound.TimeLength)
			FireSound.Parent = nil
			FireSound:Destroy()
		end)

		PlayFireSound()

		ToDamage:FireServer(nil, "Melee")
		local loadSwing = viewmodel.AnimationController:LoadAnimation(swingAnim)
		loadSwing:Play()
		loadSwing.Stopped:Wait()
	end
	
	local function onRayHit(cast, result, velocity)
		local hit = result.Instance
		local hitPoint = result.Position
		local normal = result.Normal
		
		if hit then
			ifhit = true
			
			if hit.Parent:FindFirstChild("Humanoid") then
				if (hit.Parent.Humanoid.Health - weapon.Values.Damage.Value) <= 0 then
					ToDamage:FireServer(hit, "Takedown")
				else
					setSwing()
				end
			else
				setSwing()
			end
		else
			setSwing()
		end
	end
	
	caster.RayHit:Connect(onRayHit)
	caster.CastTerminating:Connect(function()
		if ifhit == false then
			setSwing()
		end
	end)
end

function Main.update(viewmodel, weapon, dt, RecoilSpring, BobbingSpring, SwaySpring)
	if idleIsLoaded == true then
		
		local function getBobbing(addition)
			return math.sin(tick() * addition * 1.3) * 0.5
		end
		
		viewmodel.HumanoidRootPart.CFrame = game.Workspace.Camera.CFrame
		
		local Bobble = Vector3.new(getBobbing(10), getBobbing(5), getBobbing(5))
		local MouseDT = UserInputService:GetMouseDelta()
		
		local Character = game.Players.LocalPlayer.Character or game.Players.LocalPlayer.CharacterAdded:Wait()
		
		BobbingSpring:shove(Bobble / 15 * (Character:WaitForChild("HumanoidRootPart").Velocity.Magnitude) / 15)
		SwaySpring:shove(Vector3.new(-MouseDT.X / 500, MouseDT.Y / 250, 0))
		
		local UpdatedRecoilSpring = RecoilSpring:update(dt)
		local UpdatedBobbingSpring = BobbingSpring:update(dt)
		local UpdatedSwaySpring = SwaySpring:update(dt)
		
		if weapon.Values.IsGun.Value == true then
			weapon.WeaponParts.Sight.CFrame = weapon.WeaponParts.Sight.CFrame:Lerp(viewmodel.HumanoidRootPart.CFrame, game.ReplicatedStorage.Values.AimAlpha.Value)
		end 
		
		if game.ReplicatedStorage.Values.AimAlpha.Value == 1 then
			viewmodel.HumanoidRootPart.CFrame = viewmodel.HumanoidRootPart.CFrame:ToWorldSpace(CFrame.new((UpdatedBobbingSpring.Y / 5), (UpdatedBobbingSpring.X / 5), 0))
		elseif game.ReplicatedStorage.Values.AimAlpha.Value < 1 then
			viewmodel.HumanoidRootPart.CFrame = viewmodel.HumanoidRootPart.CFrame:ToWorldSpace(CFrame.new(UpdatedBobbingSpring.Y, UpdatedBobbingSpring.X, 0))
		end
		
		if isReloading == false then
			viewmodel.HumanoidRootPart.CFrame = viewmodel.HumanoidRootPart.CFrame:Lerp(viewmodel.HumanoidRootPart.CFrame * CFrame.Angles(0, 0, math.rad(5)) * CFrame.new(-0.01, -0.05, 0), game.ReplicatedStorage.Values.RightAlpha.Value)
			viewmodel.HumanoidRootPart.CFrame = viewmodel.HumanoidRootPart.CFrame:Lerp(viewmodel.HumanoidRootPart.CFrame * CFrame.Angles(0, 0, math.rad(-5)) * CFrame.new(0.01, 0.05, 0), game.ReplicatedStorage.Values.LeftAlpha.Value)
			viewmodel.HumanoidRootPart.CFrame = viewmodel.HumanoidRootPart.CFrame:Lerp(viewmodel.HumanoidRootPart.CFrame * CFrame.Angles(0, 0, 0), game.ReplicatedStorage.Values.ForwardAlpha.Value)
			viewmodel.HumanoidRootPart.CFrame = viewmodel.HumanoidRootPart.CFrame:Lerp(viewmodel.HumanoidRootPart.CFrame * CFrame.Angles(math.rad(-2.5), 0, 0), game.ReplicatedStorage.Values.BackwardAlpha.Value)
		end
		
		viewmodel.HumanoidRootPart.CFrame *= CFrame.new(UpdatedSwaySpring.X, UpdatedSwaySpring.Y, 0)
		MainGUI.Weapons.Position = UDim2.new(MainGUI.Weapons.Position.X.Scale, (UpdatedBobbingSpring.X * 100), MainGUI.Weapons.Position.Y.Scale, (UpdatedBobbingSpring.Y * 100)) 
		MainGUI.WeaponStuffs.Position = UDim2.new(MainGUI.WeaponStuffs.Position.X.Scale, (UpdatedBobbingSpring.X * 100), MainGUI.WeaponStuffs.Position.Y.Scale, (UpdatedBobbingSpring.Y * 100)) 
	
		viewmodel.HumanoidRootPart.CFrame *= CFrame.Angles(math.rad(UpdatedRecoilSpring.X) * 2, 0, 0) 
		game.Workspace.CurrentCamera.CFrame *= CFrame.new(0, 0, (UpdatedRecoilSpring.Z / 45))
		game.Workspace.CurrentCamera.CFrame *= CFrame.Angles(math.rad(UpdatedRecoilSpring.X), math.rad(UpdatedRecoilSpring.Y), math.rad(UpdatedRecoilSpring.Z))
	else
		if viewmodel:FindFirstChild("HumanoidRootPart") then
			viewmodel.HumanoidRootPart.CFrame = CFrame.new(game.Workspace.Camera.CFrame.Position.X, game.Workspace.Camera.CFrame.Position.Y - 1000, game.Workspace.Camera.CFrame.Position.Z)
		end	
	end
end

function Main.equip(viewmodel, weapon, idleAnim, equipAnim)
	local WeaponHandle = weapon.WeaponParts.MainPart
	local HRPMotor6D = viewmodel:WaitForChild("HumanoidRootPart").MainPart
	
	weapon.Parent = viewmodel
	HRPMotor6D.Part0 = viewmodel.HumanoidRootPart
	HRPMotor6D.Part1 = WeaponHandle

	if weapon.Name == player.Backpack:WaitForChild("Slot1").Value then
		weapon.Values.Ammo.Value = player.Backpack.Slot1:WaitForChild("Slot1Ammo").Value
	elseif weapon.Name == player.Backpack:WaitForChild("Slot2").Value then
		weapon.Values.Ammo.Value = player.Backpack.Slot2:WaitForChild("Slot2Ammo").Value 
	elseif weapon.Name == player.Backpack:WaitForChild("Slot3").Value then
		weapon.Values.Ammo.Value = player.Backpack.Slot3:WaitForChild("Slot3Ammo").Value
	end
	
	local loadEquipAnim = viewmodel.AnimationController:LoadAnimation(equipAnim)
	local loadIdleAnim = viewmodel.AnimationController:LoadAnimation(idleAnim)
	
	repeat wait() until loadEquipAnim.Length > 0
	idleIsLoaded = true
	loadEquipAnim:Play()
	loadEquipAnim.Stopped:Wait()
	loadIdleAnim:Play()
end

function Main.unequip(viewmodel, weapon, unequipAnim)
	local loadUnequipAnim = viewmodel.AnimationController:LoadAnimation(unequipAnim)
	loadUnequipAnim:Play()
	loadUnequipAnim.Stopped:Wait()
	idleIsLoaded = false
	weapon.Parent = nil
	viewmodel.HumanoidRootPart.MainPart.Part1 = nil
	
	local animations = viewmodel.AnimationController:GetPlayingAnimationTracks()
	for i, animation in pairs(animations) do
		animation:Stop()
	end
end


function Main.died(viewmodel, weapon)
	viewmodel.Parent = nil
	weapon.Parent = nil
end

function Main.reload(viewmodel, weapon, reloadAnim, startupAnim, handAnim, clipAnim, roundAnim, endAnim)
	isReloading = true
	if weapon.Values.IsBoltAction.Value == true then
		local isPlayingAnimation = false
		local loadAmmo = weapon.Values.MaxAmmo.Value - weapon.Values.Ammo.Value
		local loadedStartupAnim = viewmodel.AnimationController:LoadAnimation(startupAnim)
		local loadedEndAnim = viewmodel.AnimationController:LoadAnimation(endAnim)
		local loadedclipAnim = viewmodel.AnimationController:LoadAnimation(clipAnim)
		local loadedroundAnim = viewmodel.AnimationController:LoadAnimation(roundAnim)
		local loadedhandAnim = viewmodel.AnimationController:LoadAnimation(handAnim)
		local StartupSound = weapon.Sounds.Startup:Clone()
		StartupSound.Parent = game.Workspace
		StartupSound:Play()
		loadedStartupAnim:Play()
		loadedStartupAnim.Stopped:Wait()
		
		while wait() do
			if isPlayingAnimation == false then
				
				if loadAmmo >= 5 then
					if isPlayingAnimation == false then
						local ClipLoadSound = weapon.Sounds.ClipReload:Clone()
						ClipLoadSound.Parent = game.Workspace
						ClipLoadSound:Play()
						
						isPlayingAnimation = true
						loadedclipAnim:Play()
						loadedclipAnim.Stopped:Wait()
						loadAmmo -= 5
						isPlayingAnimation = false
					end
				elseif loadAmmo < 5 and loadAmmo > 0 then
					if isPlayingAnimation == false then
						isPlayingAnimation = true
						loadedhandAnim:Play()
						loadedhandAnim.Stopped:Wait()
						repeat wait()
							local RoundReloadSound = weapon.Sounds.RoundReload:Clone()
							RoundReloadSound.Parent = game.Workspace
							RoundReloadSound:Play()
							
							loadedroundAnim:Play()
							loadedroundAnim.Stopped:Wait()
							loadAmmo -= 1
						until loadAmmo <= 0 
						isPlayingAnimation = false
					end
				elseif loadAmmo <= 0 then
					break
				end
			end
		end
		
		local EndLoadSound = weapon.Sounds.EndLoad:Clone()
		EndLoadSound.Parent = game.Workspace
		EndLoadSound:Play()
		
		loadedEndAnim:Play()
		loadedEndAnim.Stopped:Wait()
		EndLoadSound.Parent = nil
	else
		if handAnim.Value > 0 then
			local TacticalReloadSound = weapon.Sounds.TacticalReload:Clone()
			TacticalReloadSound.Parent = game.Workspace
			TacticalReloadSound:Play()
			local loadedreloadAnim = viewmodel.AnimationController:LoadAnimation(startupAnim)
			loadedreloadAnim:Play()
			loadedreloadAnim.Stopped:Wait()
			loadedreloadAnim:Stop()
		else
			local ReloadSound = weapon.Sounds.Reload:Clone()
			ReloadSound.Parent = game.Workspace
			ReloadSound:Play()
			local loadedreloadAnim = viewmodel.AnimationController:LoadAnimation(reloadAnim)
			loadedreloadAnim:Play()
			loadedreloadAnim.Stopped:Wait()
			loadedreloadAnim:Stop()
		end
	end
	
	isReloading = false
	
	return weapon.Values.MaxAmmo.Value
end

function Main.aim(toaim, viewmodel, weapon)
	if toaim then
		isAiming = true
		TweenService:Create(game.ReplicatedStorage.Values.LeftAlpha, TweenInfo.new(.05, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Value = 0}):Play()
		TweenService:Create(game.ReplicatedStorage.Values.ForwardAlpha, TweenInfo.new(.05, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Value = 1}):Play()
		TweenService:Create(game.ReplicatedStorage.Values.BackwardAlpha, TweenInfo.new(.05, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Value = 0}):Play()
		TweenService:Create(game.ReplicatedStorage.Values.RightAlpha, TweenInfo.new(.05, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Value = 0}):Play()
		TweenService:Create(game.ReplicatedStorage.Values.AimAlpha, TweenInfo.new(.35, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Value = 1}):Play()
	else
		isAiming = false
		TweenService:Create(game.ReplicatedStorage.Values.AimAlpha, TweenInfo.new(.35, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Value = 0}):Play()
	end
end

function Main.lean(toLean, viewmodel, weapon)
	if toLean == "Left" then
		TweenService:Create(game.ReplicatedStorage.Values.RightAlpha, TweenInfo.new(.05, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Value = 0}):Play()
		TweenService:Create(game.ReplicatedStorage.Values.ForwardAlpha, TweenInfo.new(.05, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Value = 0}):Play()
		TweenService:Create(game.ReplicatedStorage.Values.BackwardAlpha, TweenInfo.new(.05, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Value = 0}):Play()
		TweenService:Create(game.ReplicatedStorage.Values.LeftAlpha, TweenInfo.new(.05, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Value = 1}):Play()
	elseif toLean == "Right" then
		TweenService:Create(game.ReplicatedStorage.Values.LeftAlpha, TweenInfo.new(.05, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Value = 0}):Play()
		TweenService:Create(game.ReplicatedStorage.Values.ForwardAlpha, TweenInfo.new(.05, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Value = 0}):Play()
		TweenService:Create(game.ReplicatedStorage.Values.BackwardAlpha, TweenInfo.new(.05, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Value = 0}):Play()
		TweenService:Create(game.ReplicatedStorage.Values.RightAlpha, TweenInfo.new(.05, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Value = 1}):Play()
	elseif toLean == "Forward" then
		if isAiming == false then
			TweenService:Create(game.ReplicatedStorage.Values.LeftAlpha, TweenInfo.new(.05, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Value = 0}):Play()
			TweenService:Create(game.ReplicatedStorage.Values.ForwardAlpha, TweenInfo.new(.05, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Value = 1}):Play()
			TweenService:Create(game.ReplicatedStorage.Values.BackwardAlpha, TweenInfo.new(.05, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Value = 0}):Play()
			TweenService:Create(game.ReplicatedStorage.Values.RightAlpha, TweenInfo.new(.05, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Value = 0}):Play()
		end
	elseif toLean == "Backward" then
		if isAiming == false then
			TweenService:Create(game.ReplicatedStorage.Values.LeftAlpha, TweenInfo.new(.05, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Value = 0}):Play()
			TweenService:Create(game.ReplicatedStorage.Values.ForwardAlpha, TweenInfo.new(.05, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Value = 0}):Play()
			TweenService:Create(game.ReplicatedStorage.Values.BackwardAlpha, TweenInfo.new(.05, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Value = 1}):Play()
			TweenService:Create(game.ReplicatedStorage.Values.RightAlpha, TweenInfo.new(.05, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Value = 0}):Play()
		end
	elseif toLean == nil then
		TweenService:Create(game.ReplicatedStorage.Values.LeftAlpha, TweenInfo.new(.05, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Value = 0}):Play()
		TweenService:Create(game.ReplicatedStorage.Values.RightAlpha, TweenInfo.new(.05, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Value = 0}):Play()
		TweenService:Create(game.ReplicatedStorage.Values.ForwardAlpha, TweenInfo.new(.05, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Value = 0}):Play()
		TweenService:Create(game.ReplicatedStorage.Values.BackwardAlpha, TweenInfo.new(.05, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Value = 0}):Play()
	end
end

return Main
