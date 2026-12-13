-- The caster's own legs during a Legendary that changes how they move (W-072): Aegis Sanctum plants the feet,
-- Warlord's Flail walks slowly while whirling. Sets the Humanoid's WalkSpeed (and JumpHeight) for `time` seconds,
-- then puts back whatever this changed, unless something else (a Root, a Freeze) changed it meanwhile.

local CasterSpeed = {}

function CasterSpeed.hold(char: Model, scale: number, time: number, noJump: boolean?)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	if char:GetAttribute("BaseWalkSpeed") == nil then
		char:SetAttribute("BaseWalkSpeed", hum.WalkSpeed)
	end
	if char:GetAttribute("BaseJumpHeight") == nil then
		char:SetAttribute("BaseJumpHeight", hum.JumpHeight)
	end
	local base = char:GetAttribute("BaseWalkSpeed")
	local speed = base * scale
	hum.WalkSpeed = speed
	if noJump then
		hum.JumpHeight = 0
	end
	task.delay(time, function()
		if not hum.Parent then
			return
		end
		if math.abs(hum.WalkSpeed - speed) < 0.01 then -- (the property is stored as a float: never == the number)
			hum.WalkSpeed = base
		end
		if
			noJump
			and hum.JumpHeight == 0
			and (char:GetAttribute("RootedUntil") or 0) < workspace:GetServerTimeNow()
		then
			hum.JumpHeight = char:GetAttribute("BaseJumpHeight")
		end
	end)
end

return CasterSpeed
