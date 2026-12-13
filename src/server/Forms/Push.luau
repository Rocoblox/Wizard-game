-- Form "Push": a blast in a cone in front of the caster (Wind Gust).
-- Everyone inside the cone, with nothing solid in between, is hit and thrown away.
-- Closer = stronger (spell.FarForce at the far end).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)

local Push = {}

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.zero
end

local function clearLine(from: Vector3, to: Vector3, ignore: { Instance }): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	return workspace:Raycast(from, to - from, params) == nil
end

function Push.cast(ctx)
	local spell = ctx.spell
	local dir = flat(ctx.aim - ctx.root.Position)
	if dir == Vector3.zero then
		dir = flat(ctx.root.CFrame.LookVector)
	end

	Remotes.SpellFx:FireAllClients("GustCast", {
		caster = ctx.caster,
		spell = ctx.spellId,
		dir = dir,
		seq = ctx.seq,
	})

	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	if not Targets.isAlive(ctx.caster) then
		return
	end

	local origin = ctx.root.Position
	local halfCone = math.rad(spell.ConeAngle / 2)
	for _, victim in ipairs(Targets.all()) do
		if victim ~= ctx.caster then
			local vRoot = Targets.root(victim)
			local offset = vRoot.Position - origin
			local horizontal = flat(offset)
			local dist = offset.Magnitude
			local inCone = dist < 4 or math.acos(math.clamp(dir:Dot(horizontal), -1, 1)) <= halfCone
			if
				dist <= spell.Range
				and math.abs(offset.Y) < 12
				and inCone
				and clearLine(origin, vRoot.Position, { ctx.caster, victim })
			then
				local force = 1 + (spell.FarForce - 1) * (dist / spell.Range)
				-- mostly straight ahead, a bit away from the centre line
				local pushDir = (dir * 0.7 + horizontal * 0.3)
				HitService.hit(ctx.caster, victim, ctx.spellId, {
					from = origin,
					dir = pushDir,
					force = force,
					point = vRoot.Position,
				})
			end
		end
	end
end

return Push
