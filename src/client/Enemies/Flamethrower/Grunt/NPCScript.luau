local NPC = script.Parent
local PathfindingService = game:GetService("PathfindingService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local HumanoidRootPart = NPC:WaitForChild("HumanoidRootPart") 
local Humanoid = NPC:WaitForChild("Humanoid")
local Target = nil
local isAttacking = false
local isDamaged = false
local isDead = false
local inRangeValue = 50
local inAttackValue = 1
local debounce = false

local path = PathfindingService:CreatePath()

local function retarget()
	for i, player in pairs(game.Players:GetPlayers()) do

		if Target then
			if (NPC.HumanoidRootPart.Position - player.Character.HumanoidRootPart.Position).Magnitude < (NPC.HumanoidRootPart.Position - Target.Position).Magnitude then
				Target = player.Character.HumanoidRootPart
			end
			
			if player.Character:FindFirstChildWhichIsA("Model") then
				if player.Character:FindFirstChildWhichIsA("Model").WeaponParts.Barrel:FindFirstChildWhichIsA("Sound") and NPC.isTakedown.Value == false then
					Target = nil
				end
			end
		else
			if player.Character then
				if player.Character:FindFirstChildWhichIsA("Model") then
					if player.Character:FindFirstChildWhichIsA("Model").WeaponParts.Barrel:FindFirstChildWhichIsA("Sound") then
						if (NPC.HumanoidRootPart.Position - player.Character.HumanoidRootPart.Position).Magnitude <= player.Character:FindFirstChildWhichIsA("Model").WeaponParts.Barrel:FindFirstChildWhichIsA("Sound").RollOffMaxDistance then
							Target = player.Character.HumanoidRootPart
						end
					end
				end
			end
		end
	end
end

local function damaged()
	if Humanoid.Health > 0 then
		if isDamaged == false then
			isDamaged = true
			Humanoid.WalkSpeed = 35
			Humanoid:MoveTo((HumanoidRootPart.CFrame * CFrame.new(math.random(-50, 50), 0, math.random(-50, 50))).Position)
			Humanoid.MoveToFinished:Wait()
			isDamaged = false
			Humanoid.WalkSpeed = 20
		end
	end
end

local function attack()
	if Target then
		if ((NPC.HumanoidRootPart.Position - Target.Position).Magnitude <= inAttackValue) and (Humanoid.Health > 0) and (isAttacking == false) then
			isAttacking = true
			local loadTakedownAnimation = NPC.Humanoid:LoadAnimation(NPC.Animations.TakedownAnimation)
			local loadEnemyTakedownAnimation = Target.Parent.Humanoid:LoadAnimation(NPC.Animations.EnemyTakedownAnimation)
			
			NPC.Torso["Left Hip"].Enabled = true
			NPC.Torso["Right Hip"].Enabled = true
			NPC.Torso["Fake Left Hip"].Enabled = false
			NPC.Torso["Fake Right Hip"].Enabled = false
			game.ReplicatedStorage.Events.ToTakedown:FireAllClients(Target.Parent, "Disable", Target.CFrame)
			NPC.Animate.Enabled = false
			NPC.HumanoidRootPart.Anchored = true 
			NPC.isTakedown.Value = true
			Target.Anchored = true
			repeat wait() until loadTakedownAnimation.Length > 0 and loadEnemyTakedownAnimation.Length > 0
			NPC.HumanoidRootPart.CFrame = Target.CFrame * CFrame.new(0, 0, 3)
			loadTakedownAnimation:Play()
			loadEnemyTakedownAnimation:Play()
			wait(loadTakedownAnimation.Length)
			NPC.HumanoidRootPart.Anchored = false
			Target.Parent.Humanoid.Health -= 100
			Target.Anchored = false
			NPC.isTakedown.Value = false
			isAttacking = false
			NPC.Torso["Left Hip"].Enabled = false
			NPC.Torso["Right Hip"].Enabled = false
			NPC.Torso["Fake Left Hip"]:Destroy()
			NPC.Torso["Fake Right Hip"]:Destroy()
			NPC.Torso["Fake Left Leg"]:Destroy()
			NPC.Torso["Fake Right Leg"]:Destroy()
			NPC.Animate.Enabled = true			
			game.ReplicatedStorage.Events.ToTakedown:FireAllClients(Target.Parent, "Enable", nil)
			Target = nil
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

Humanoid:GetPropertyChangedSignal("Health"):Connect(damaged)

Humanoid.Died:Connect(function()
	isDead = true
end)

RunService.Heartbeat:Connect(function()
	retarget()
	attack()
	
	if (Target) and (isAttacking == false) and (isDead == false) then
		path:ComputeAsync(HumanoidRootPart.Position, Target.Position)
		
		local waypoints = path:GetWaypoints()
		
		for i, v in pairs(waypoints) do
			if (isAttacking == false) and (isDead == false) and (isDamaged == false) then
				if i % 2 == 0 then
					Humanoid:MoveTo(v.Position)
					Humanoid.MoveToFinished:Wait()
				end
			end
		end
	end
end)