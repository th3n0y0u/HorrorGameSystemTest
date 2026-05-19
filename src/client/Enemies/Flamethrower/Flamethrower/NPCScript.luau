local NPC = script.Parent
local PathfindingService = game:GetService("PathfindingService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local HumanoidRootPart = NPC:WaitForChild("HumanoidRootPart") 
local Humanoid = NPC:WaitForChild("Humanoid")
local Target = nil
local isAttacking = false
local isDead = false
local inRangeValue = 250
local inAttackValue = 35
local debounce = false

local function retarget()
	for i, player in pairs(game.Players:GetPlayers()) do

		if Target then
			if (NPC.HumanoidRootPart.Position - player.Character.HumanoidRootPart.Position).Magnitude < (NPC.HumanoidRootPart.Position - Target.Position).Magnitude then
				Target = player.Character.HumanoidRootPart
			end
		else
			if player.Character then
				if (NPC.HumanoidRootPart.Position - player.Character.HumanoidRootPart.Position).Magnitude <= inRangeValue then
					Target = player.Character.HumanoidRootPart
				end
			end
		end
	end
end

local function attack()
	local loadAttackAnimation = NPC.Humanoid:LoadAnimation(NPC.Animations.AttackAnimation)
	
	if Target then
		if (NPC.HumanoidRootPart.Position - Target.Position).Magnitude <= inAttackValue and Humanoid.Health > 0 then
			if isAttacking == false then
				isAttacking = true
				loadAttackAnimation:Play()
				NPC.Flamethrower.ShootPart.Gasoline.Enabled = true
				wait(.5)
				NPC.Flamethrower.ShootPart.Fire.Enabled = true
				NPC.Flamethrower.ShootPart.Smoke.Enabled = true
				wait(.5)
				NPC.Flamethrower.ShootPart.Gasoline.Enabled = false
			elseif isAttacking == true then
				TweenService:Create(NPC.HumanoidRootPart, TweenInfo.new(0.01, Enum.EasingStyle.Linear, Enum.EasingDirection.Out), {CFrame = CFrame.lookAt(NPC.HumanoidRootPart.Position, Vector3.new(Target.Position.X, NPC.HumanoidRootPart.Position.Y, Target.Position.Z), NPC.HumanoidRootPart.CFrame.UpVector)}):Play()
			end
		else
			NPC.Flamethrower.ShootPart.Fire.Enabled = false
			NPC.Flamethrower.ShootPart.Smoke.Enabled = false
			loadAttackAnimation:Stop()
			isAttacking = false
		end
		
		
		local origin = NPC.Flamethrower.Body.Position
		local direction = ((NPC.HumanoidRootPart.CFrame * CFrame.new(0, 0, -35)).Position - origin).Unit

		local castParams = RaycastParams.new()
		castParams.FilterType = Enum.RaycastFilterType.Blacklist
		castParams.FilterDescendantsInstances = {NPC:GetDescendants()}

		local result = workspace:Raycast(origin, direction * 300, castParams)
		
		if result then
			if (NPC.HumanoidRootPart.Position - Target.Position).Magnitude <= 35 and debounce == false then
				if NPC.Flamethrower.ShootPart.Fire.Enabled == true then
					debounce = true
					local newFireParticle = NPC.Flamethrower.Body.Fire:Clone()
					local newSmokeParticle = NPC.Flamethrower.Body.Smoke:Clone()
					
					if Target:FindFirstChild("Fire") == nil then
						newFireParticle.Parent = Target
						newSmokeParticle.Parent = Target
						newFireParticle.Enabled = true
						newSmokeParticle.Enabled = true
					end
					
					
					Target.Parent.Humanoid:TakeDamage(3)
					wait(.1)
					Target.Parent.Humanoid:TakeDamage(1)
					wait(.1)
					Target.Parent.Humanoid:TakeDamage(0.2)
					debounce = false
					wait(5)
					newFireParticle.Enabled = false
					newSmokeParticle.Enabled = false
					newFireParticle:Destroy()
					newSmokeParticle:Destroy()
				end
			end
		end
	end
end

local loadIdleAnimation = NPC.Humanoid:LoadAnimation(NPC.Animations.IdleAnimation)
loadIdleAnimation:Play()

for i, v in pairs(NPC:GetChildren()) do
	if v:IsA("Part") then
		v:SetNetworkOwner(nil)
	end
end

Humanoid.Died:Connect(function()
	isDead = true
end)

RunService.Heartbeat:Connect(function()
	retarget()
	attack()
	
	if Target and isAttacking == false and isDead == false then
		local path = PathfindingService:CreatePath()
		path:ComputeAsync(HumanoidRootPart.Position, Target.Position)
		
		local waypoints = path:GetWaypoints()
		
		for i, v in pairs(waypoints) do
			if isAttacking == false and isDead == false then
				if i % 2 == 0 then
					Humanoid:MoveTo(v.Position)
					Humanoid.MoveToFinished:Wait()
				end
			end
		end
	end
end)