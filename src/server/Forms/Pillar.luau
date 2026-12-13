-- Form "Pillar" (Rock Pillar): the ground under the aimed spot cracks for a moment (the warning, so it
-- can be dodged), then a pillar of rock bursts out and launches everyone standing on it.
-- The pillar itself is only drawn (client); it isn't solid.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)
local StatusService = require(script.Parent.Parent.StatusService)

local Pillar = {}

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.zero
end

-- The spot: the aim, no further than Range (flat) from the caster, dropped onto the ground.
function Pillar.spot(ctx): (Vector3, Vector3)
	local spell = ctx.spell
	local rootPos = ctx.root.Position
	local offset = Vector3.new(ctx.aim.X - rootPos.X, 0, ctx.aim.Z - rootPos.Z)
	if offset.Magnitude > spell.Range then
		offset = offset.Unit * spell.Range
	end
	local above = Vector3.new(rootPos.X + offset.X, math.max(ctx.aim.Y, rootPos.Y) + 20, rootPos.Z + offset.Z)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = {}
	for _, t in ipairs(Targets.all()) do
		table.insert(ignore, t)
	end
	params.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(above, Vector3.new(0, -80, 0), params)
	if hit then
		return hit.Position, hit.Normal
	end
	return Vector3.new(above.X, ctx.aim.Y, above.Z), Vector3.yAxis
end

function Pillar.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	local spell = ctx.spell
	local point, normal = Pillar.spot(ctx)
	Remotes.SpellFx:FireAllClients("PillarCast", {
		caster = ctx.caster,
		spell = ctx.spellId,
		point = point,
		normal = normal,
		warning = spell.Warning,
		seq = ctx.seq,
	})
	task.wait(spell.Warning)
	Remotes.SpellFx:FireAllClients("PillarRise", {
		caster = ctx.caster,
		spell = ctx.spellId,
		point = point,
		normal = normal,
	})
	for _, victim in ipairs(Targets.all()) do
		if victim ~= ctx.caster then
			local vRoot = Targets.root(victim)
			local offset = vRoot.Position - point
			local horizontal = Vector3.new(offset.X, 0, offset.Z)
			if horizontal.Magnitude <= spell.Radius + 1 and offset.Y > -2 and offset.Y < 7 then
				local away = flat(horizontal)
				HitService.hit(ctx.caster, victim, ctx.spellId, {
					from = point - Vector3.new(0, 2, 0),
					dir = if away == Vector3.zero then flat(vRoot.CFrame.LookVector) else away,
					point = vRoot.Position,
				})
			end
		end
	end
	-- Phase E option, Healing Spring (Water + Light Rare, "you heal a little while standing in it"): after the burst
	-- the glowing pool stays Spring.Time s at the spot, and the CASTER gets Spring.Heal HP every Spring.Every s while
	-- standing in it (within Spring.Radius, flat). Only the caster (W-034: small heals). Spells without Spring are
	-- unchanged. The pool is only drawn (client Fx/HealingSpring.luau); it isn't solid.
	local spring = spell.Spring
	if spring then
		task.spawn(function()
			local t = 0
			while t < spring.Time - 1e-3 do
				task.wait(spring.Every)
				t += spring.Every
				local root = ctx.caster.Parent and Targets.isAlive(ctx.caster) and Targets.root(ctx.caster)
				if root then
					local o = root.Position - point
					if Vector3.new(o.X, 0, o.Z).Magnitude <= spring.Radius and o.Y > -2 and o.Y < 7 then
						StatusService.heal(ctx.caster, spring.Heal)
					end
				end
			end
		end)
	end
end

return Pillar
