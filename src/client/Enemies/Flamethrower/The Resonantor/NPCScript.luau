local NPC = script.Parent
local PathfindingService = game:GetService("PathfindingService")
local RunService = game:GetService("RunService")
local HumanoidRootPart = NPC:WaitForChild("HumanoidRootPart") 
local Humanoid = NPC:WaitForChild("Humanoid")
local Target = nil
local isAttacking = false
local isDead = false
local inRangeValue = 250
local inAttackValue = 5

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
		if (NPC.HumanoidRootPart.Position - Target.Position).Magnitude <= inAttackValue and isAttacking == false then
			loadAttackAnimation:Play()
			
			isAttacking = true
			if (NPC.HumanoidRootPart.Position - Target.Position).Magnitude <= 2 then
				Target.Parent.Humanoid:TakeDamage(25)
			end
			
			loadAttackAnimation.Stopped:Wait()
			isAttacking = false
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