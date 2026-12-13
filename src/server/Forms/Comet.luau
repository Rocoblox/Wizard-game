-- Comet's blast (Phase E, Rare Technique Bolt + Dash, Wizard Combo Spells section 5): "you fly forward as a bolt and
-- explode at the end". The flight is the Dash Form (Forms/Dash.luau, option Comet: the caster's own computer moves
-- the body, so it feels instant; the path itself hits nobody). When the flight ends, Comet.arm explodes where the
-- body really is: everyone within Comet.Radius with nothing solid in between is hit, weaker toward the edge
-- (Comet.EdgeForce), pushed away from the blast and a little along the flight. Never the caster.
-- Message ("SpellStep", fx = the spell id: Fx/<SpellId>.luau): "blast" (point, ground, normal, dir, radius, victims =
-- the bodies really hit), sent after the hits.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)

local Comet = {}

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.zero
end

local function blast(ctx, dir: Vector3)
	local spell = ctx.spell
	local c = spell.Comet
	local root: BasePart = ctx.root
	local center = root.Position + dir * 1.5
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = Targets.all()
	local g = workspace:Raycast(center, Vector3.new(0, -8, 0), params)
	local ground = if g then g.Position else center - Vector3.new(0, 3, 0)
	local victims = {}
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.root(victim)
		if vRoot then
			local offset = vRoot.Position - center
			local dist = offset.Magnitude
			if dist <= c.Radius + 1.5 and not workspace:Raycast(center, offset, params) then
				local k = math.clamp(dist / c.Radius, 0, 1)
				local away = flat(offset)
				local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
					from = center,
					dir = if away == Vector3.zero then dir else (away + dir * 0.4),
					force = 1 + (c.EdgeForce - 1) * k,
					point = vRoot.Position,
				})
				if outcome == "hit" then
					table.insert(victims, victim)
				end
			end
		end
	end
	Remotes.SpellFx:FireAllClients("SpellStep", {
		fx = ctx.spellId,
		step = "blast",
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		point = center,
		ground = ground,
		normal = if g then g.Normal else Vector3.yAxis,
		dir = dir,
		radius = c.Radius,
		victims = victims,
	})
end

-- Called by Dash.cast as the flight starts: explode when it ends. A player's body started moving on their own
-- computer a moment before this server knew, so it doesn't wait as long for them.
function Comet.arm(ctx, dir: Vector3)
	local wait = ctx.spell.DashTime + (if ctx.player then 0.08 else 0.02)
	task.delay(wait, function()
		if ctx.root.Parent and Targets.isAlive(ctx.caster) and not ctx.caster:GetAttribute("Ragdolled") then
			blast(ctx, dir)
		end
	end)
end

return Comet
