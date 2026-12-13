-- Form "LeapSlam" (Rare Technique, Slam + Rain, cast in Arcane; Wizard Combo Spells §5 row 11):
-- "Jump high and crash down where you aim."
-- After the charge the caster leaps in an arc (LeapHeight studs up, LeapTime seconds) to the aimed spot, at most
-- Range studs away (flat), and slams down there: everyone within Radius is hit and thrown up and away (EdgeForce at
-- the edge). The landing spot is marked on every screen for the whole leap (the Rain warning), so it can be
-- dodged. A player's own computer moves their body (it owns it, like a dash: client Fx/LeapSlam.luau); the server
-- moves dummies. If a wall stops the leap the slam lands where the body really is; knocked down in the air = no
-- slam. Busy (Config) keeps the caster from casting anything else mid-air.
-- Option Crater (Epic Meteor Leap = Fire Leap Slam): the landing leaves a burning crater (Forms/Crater.luau).
-- Option Spikes (Epic Frozen Leap): the crash sends a row of ice spikes racing on ahead along the leap's direction
-- (Forms/GlacierSpikes.row from the landing; step "spikes" goes to Fx/<spell id>.luau).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Kit = require(script.Parent.TechniqueKit)
local Crater = require(script.Parent.Crater)

local LeapSlam = {}

-- The arc of the leap: k = 0..1 (same formula on the client, Fx/LeapSlam.luau)
function LeapSlam.pathAt(from: Vector3, to: Vector3, height: number, k: number): Vector3
	return from:Lerp(to, k) + Vector3.new(0, 4 * height * k * (1 - k), 0)
end

function LeapSlam.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	if not Targets.isAlive(ctx.caster) then
		return
	end
	local spell = ctx.spell
	local root: BasePart = ctx.root
	local params = Kit.params()
	local from = root.Position
	local off = Vector3.new(ctx.aim.X - from.X, 0, ctx.aim.Z - from.Z)
	if off.Magnitude > spell.Range then
		off = off.Unit * spell.Range
	end
	local dir = if off.Magnitude > 0.1 then off.Unit else Kit.aimDir(ctx)
	local under = Kit.ground(from, params, 1, 12)
	local hip = if under then from.Y - under.Y else 3
	local spot = from + off
	local g, n = Kit.ground(spot, params, math.max(ctx.aim.Y - spot.Y, 0) + 12, 60)
	local point = g or Vector3.new(spot.X, from.Y - hip, spot.Z)
	local normal = n or Vector3.yAxis
	local to = point + Vector3.new(0, hip, 0)
	local height = spell.LeapHeight + math.max(to.Y - from.Y, 0) * 0.5

	Kit.send("LeapSlam", "leap", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		from = from,
		to = to,
		point = point,
		normal = normal,
		dir = dir,
		height = height,
		time = spell.LeapTime,
		radius = spell.Radius,
		startAt = workspace:GetServerTimeNow(),
	})
	if ctx.player then
		task.wait(spell.LeapTime)
	else
		Kit.follow(root, spell.LeapTime, function(k)
			return LeapSlam.pathAt(from, to, height, k)
		end, dir)
	end
	if not root.Parent or not Targets.isAlive(ctx.caster) or ctx.caster:GetAttribute("Ragdolled") then
		return -- knocked out of the air: no slam
	end
	-- a player's body may still be a frame or two behind (ping): trust the plan unless the body is far from it
	local now = root.Position
	local flatOff = Vector3.new(now.X - to.X, 0, now.Z - to.Z).Magnitude
	if flatOff > 10 then
		local g2, n2 = Kit.ground(now, params, 2, 20)
		point = g2 or Vector3.new(now.X, now.Y - hip, now.Z)
		normal = n2 or Vector3.yAxis
	end
	local victims = Kit.slamArea(ctx, point, spell.Radius, spell.EdgeForce)
	Kit.send("LeapSlam", "slam", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		point = point,
		normal = normal,
		radius = spell.Radius,
		victims = victims,
	})
	if spell.Crater then
		Crater.start(ctx, point)
	end
	local sp = spell.Spikes
	if sp then
		local flatDir = Kit.flat(dir)
		if flatDir.Magnitude > 0.1 then
			local a = point + flatDir.Unit * (sp.Start or 4)
			task.spawn(
				require(script.Parent.GlacierSpikes).row,
				ctx,
				a,
				a + flatDir.Unit * sp.Spacing * sp.Count,
				"beam"
			)
		end
	end
end

return LeapSlam
