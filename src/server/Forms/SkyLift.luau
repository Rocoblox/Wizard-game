-- Form "SkyLift" (Rare Technique, Rain + Hook, cast in Arcane; Wizard Combo Spells section 5 row 26: "Pull the
-- target up into the air"). Rain's warning on the aimed spot + Hook's pull, upward: a rune marks the spot for
-- Warning seconds (so it can be dodged; it snaps onto the nearest enemy within Lift.Snap studs of the aim), then a
-- claw drops out of the sky and everyone within Radius is hit and hauled straight up Lift.Height studs over
-- Lift.Time seconds, held there for Lift.Hold, and let go to fall (knocked down: they stay down Knockback.Ragdoll s
-- after landing, W-030). A body that can't be knocked down right now is shoved up standing instead.
-- Every screen draws it from "SpellStep" (fx "SkyLift": cast, grab, drop). Numbers: Config Spells.List.SkyLift.
-- Option Crater (Epic Flame Geyser): the spot keeps giving the spell's effect for Crater.Duration s from the grab,
-- so the victims land back in it (Forms/Crater.luau).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)
local RagdollService = require(script.Parent.Parent.RagdollService)
local Pillar = require(script.Parent.Pillar)

local SkyLift = {}

-- The aimed spot, moved onto the nearest enemy standing within `snap` studs of it ("the target").
function SkyLift.snap(ctx, point: Vector3, snap: number): Vector3
	local best, bestD = nil, snap
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.root(victim)
		if vRoot then
			local o = vRoot.Position - point
			local d = Vector3.new(o.X, 0, o.Z).Magnitude
			if d <= bestD and math.abs(o.Y) < 10 then
				best, bestD = vRoot, d
			end
		end
	end
	if best then
		return Vector3.new(best.Position.X, point.Y, best.Position.Z)
	end
	return point
end

local function haul(ctx, victim: Model, top: Vector3)
	local spell = ctx.spell
	local l = spell.Lift
	local kb = spell.Knockback
	local vRoot = Targets.root(victim)
	if not vRoot then
		return
	end
	local rise = (top.Y - vRoot.Position.Y) / l.Time
	if not RagdollService.canRagdoll(victim) then
		RagdollService.knock(victim, Vector3.new(0, rise, 0), 0, l.Time, nil) -- shoved up standing
		return
	end
	RagdollService.knock(victim, Vector3.new(0, rise, 0), kb.Ragdoll, 0, "Flip")
	local t0 = os.clock()
	while os.clock() - t0 < l.Time + l.Hold do
		task.wait(0.05)
		local r = Targets.root(victim)
		if not r or not victim:GetAttribute("Ragdolled") then
			return
		end
		-- drawn up the line to the claw, swinging a little, then hanging under it
		local toTop = top - r.Position
		local v = if os.clock() - t0 < l.Time
			then Vector3.new(toTop.X * 4, math.max(rise, toTop.Y * 4), toTop.Z * 4)
			else toTop * 6
		RagdollService.steer(victim, v, Vector3.new(0, l.Spin, 0))
	end
	-- let go: thrown down a little (the Rain half: it comes back down hard)
	RagdollService.steer(victim, Vector3.new(0, -l.Drop, 0), Vector3.new(0, l.Spin * 0.5, 0))
end

function SkyLift.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	local spell = ctx.spell
	local l = spell.Lift
	local point = SkyLift.snap(ctx, (Pillar.spot(ctx)), l.Snap)
	Remotes.SpellFx:FireAllClients("SpellStep", {
		fx = "SkyLift",
		step = "cast",
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		point = point,
		warning = spell.Warning,
		radius = spell.Radius,
		height = l.Height,
	})
	task.wait(spell.Warning)
	local caught = {}
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.root(victim)
		if vRoot then
			local o = vRoot.Position - point
			if Vector3.new(o.X, 0, o.Z).Magnitude <= spell.Radius and o.Y > -2 and o.Y < 8 then
				local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
					from = point + Vector3.new(0, l.Height, 0),
					dir = Vector3.new(-o.X, 0, -o.Z),
					point = vRoot.Position,
					noKnock = true, -- the haul below does the moving
				})
				if outcome == "hit" then
					table.insert(caught, victim)
				end
			end
		end
	end
	local top = point + Vector3.new(0, l.Height, 0)
	Remotes.SpellFx:FireAllClients("SpellStep", {
		fx = "SkyLift",
		step = "grab",
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		point = point,
		top = top,
		victims = caught,
		lift = l.Time,
		hold = l.Hold,
	})
	for _, victim in ipairs(caught) do
		task.spawn(haul, ctx, victim, top)
	end
	if spell.Crater then
		require(script.Parent.Crater).start(ctx, point)
	end
end

return SkyLift
