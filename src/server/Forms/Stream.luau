-- Form "Stream": after a short wind-up, the caster pours a cone of magic forward for spell.StreamTime
-- seconds (Flame Burst). The cone is checked spell.Ticks times; everyone inside, with nothing solid in
-- between, takes spell.Damage and a small shove each time. Standing in it the whole time = every tick.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)

local Stream = {}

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

function Stream.cast(ctx)
	local spell = ctx.spell
	local dir = flat(ctx.aim - ctx.root.Position)
	if dir == Vector3.zero then
		dir = flat(ctx.root.CFrame.LookVector)
	end

	Remotes.SpellFx:FireAllClients("StreamCast", {
		caster = ctx.caster,
		spell = ctx.spellId,
		dir = dir,
		seq = ctx.seq,
	})

	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	local halfCone = math.rad(spell.ConeAngle / 2)
	local gap = spell.StreamTime / spell.Ticks
	task.wait(gap * 0.5) -- the flames need a moment to reach anyone
	for _ = 1, spell.Ticks do
		if not Targets.isAlive(ctx.caster) or ctx.caster:GetAttribute("Ragdolled") then
			return -- knocked down mid-stream: the flames stop
		end
		local origin = ctx.root.Position
		for _, victim in ipairs(Targets.all()) do
			if victim ~= ctx.caster then
				local vRoot = Targets.root(victim)
				local offset = vRoot.Position - origin
				local dist = offset.Magnitude
				local angle = math.acos(math.clamp(dir:Dot(flat(offset)), -1, 1))
				if
					dist <= spell.Range
					and math.abs(offset.Y) < 8
					and (dist < 3 or angle <= halfCone)
					and clearLine(origin, vRoot.Position, { ctx.caster, victim })
				then
					HitService.hit(ctx.caster, victim, ctx.spellId, {
						from = origin,
						dir = dir,
						force = 1,
						point = vRoot.Position,
					})
				end
			end
		end
		task.wait(gap)
	end
end

return Stream
