-- Form "Crush" (Rare Technique, Slam + Hook, cast in Arcane; Wizard Combo Spells §5 row 12):
-- "Pull everyone nearby in, then slam."
-- After the charge everyone within Pull.Radius (flat, near the caster's height) is dragged toward the caster for
-- Pull.Time seconds, just far enough to stop Pull.StopAt studs away (the Hook's pull: a shove, no damage, they stay
-- standing). A body knocked down already (down-shield, W-028) or facing the caster with its deflect wave out
-- (W-032) is not pulled. Then the caster slams the ground: everyone within Radius is hit and thrown up and away
-- (EdgeForce at the edge). The Pull effect the Lightning + Wind helper is adding (Magnet) can replace the shove
-- later; this uses the Hook's way. Every screen draws it (client Fx/Crush.luau, "SpellStep" pull / slam).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local HitService = require(script.Parent.Parent.HitService)
local RagdollService = require(script.Parent.Parent.RagdollService)
local DeflectService = require(script.Parent.Parent.DeflectService)
local Kit = require(script.Parent.TechniqueKit)
local Crater = require(script.Parent.Crater)

local Crush = {}

function Crush.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	if not Targets.isAlive(ctx.caster) then
		return
	end
	local spell = ctx.spell
	local p = spell.Pull
	local root: BasePart = ctx.root
	local center = root.Position

	-- the pull
	local pulled: { Model } = {}
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.root(victim)
		if vRoot and not victim:GetAttribute("Burrowed") then
			local off = center - vRoot.Position
			local flatOff = Vector3.new(off.X, 0, off.Z)
			if flatOff.Magnitude <= p.Radius and math.abs(off.Y) <= 8 then
				if victim:GetAttribute("Ragdolled") then
					continue -- down-shield (W-028): can't be pulled while down
				end
				if HitService.isBlocked(victim, center) then
					DeflectService.deflected(victim, vRoot.Position, center, ctx.spellId)
					continue
				end
				local travel = math.max(flatOff.Magnitude - p.StopAt, 0)
				if travel > 0.5 then
					local v = flatOff.Unit * (travel / p.Time) + Vector3.new(0, p.Up, 0)
					RagdollService.knock(victim, v, 0, p.Time, nil)
				end
				table.insert(pulled, victim)
			end
		end
	end
	Kit.send("Crush", "pull", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		center = center,
		radius = p.Radius,
		time = p.Time,
		victims = pulled,
	})
	task.wait(p.Time)
	if not root.Parent or not Targets.isAlive(ctx.caster) or ctx.caster:GetAttribute("Ragdolled") then
		return -- knocked down while pulling: no slam
	end

	-- the slam
	local params = Kit.params()
	local g, n = Kit.ground(root.Position, params, 1, 14)
	local point = g or (root.Position - Vector3.new(0, 3, 0))
	local victims = Kit.slamArea(ctx, point, spell.Radius, spell.EdgeForce)
	if spell.Crater then -- (Epic) a burning crater where it slammed
		Crater.start(ctx, point)
	end
	Kit.send("Crush", "slam", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		point = point,
		normal = n or Vector3.yAxis,
		radius = spell.Radius,
		victims = victims,
	})
end

return Crush
