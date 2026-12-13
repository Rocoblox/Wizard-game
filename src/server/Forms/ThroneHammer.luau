-- Form "ThroneHammer": Legendary A4 Throne Hammer (Angel, warhammer, engage / gap-closer). Vault: Wizard Legendary
-- Abilities.md "Batch 1", W-069. The server decides every hit; clients draw (client Fx/ThroneHammer.luau).
--
-- Timeline after G (numbers in Config, PLACEHOLDER):
--   charge   WindUp s: storm light gathers, the hammer forms with a thunder crack
--   crouch   CrouchTime s: the landing ring (Radius) shows on every screen at the point under the mouse at the press
--            (pushed out to MinRange / pulled in to MaxRange, on the ground)
--   flight   FlightTime s: the caster leaps in an arc ApexHeight studs above the higher end and slams down there
--   land     a wave races from the centre to the edge in WaveTime s; each body it passes takes Damage and is stunned
--            for StunTime s (legs locked, nobody thrown). Arena pieces in the ring break.
-- The caster ends the cast at the landing point. A player's own computer moves their body; the server moves dummies.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local HitService = require(script.Parent.Parent.HitService)
local StatusService = require(script.Parent.Parent.StatusService)
local Kit = require(script.Parent.TechniqueKit)
local HeavensLance = require(script.Parent.HeavensLance)

local ThroneHammer = {}

-- Where the body is k (0..1) of the way through the flight. Same formula on the client (Fx/ThroneHammer.luau).
function ThroneHammer.pathAt(from: Vector3, land: Vector3, apex: number, k: number): Vector3
	local e = k * k * (3 - 2 * k) * 0.35 + k * 0.65 -- a slightly slower take-off and landing
	local flat = from:Lerp(land, e)
	local top = math.max(from.Y, land.Y) + apex
	-- a parabola through from.Y, top and land.Y (peaks a bit before the middle, then drops hard)
	local y = from.Y + (land.Y - from.Y) * e + (top - (from.Y + land.Y) / 2) * 4 * e * (1 - e)
	return Vector3.new(flat.X, y, flat.Z)
end

function ThroneHammer.cast(ctx)
	local s = ctx.spell
	local point, normal = HeavensLance.target(ctx, s.MinRange, s.MaxRange) -- locked at the press
	if not CastCharge.wait(ctx) then
		return
	end
	if not Targets.isAlive(ctx.caster) then
		return
	end
	local root: BasePart = ctx.root
	local params = Kit.params()
	local from = root.Position
	local g = Kit.ground(from, params, 2, 30)
	local hip = if g then from.Y - g.Y else 3
	local land = point + Vector3.new(0, hip, 0)
	local dir = Kit.flat(land - from)
	if dir == Vector3.zero then
		dir = Kit.aimDir(ctx)
	end
	Kit.send("ThroneHammer", "crouch", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true, -- (not a hit: ArenaBreak skips it)
		start = from,
		land = land,
		ground = point,
		normal = normal,
		radius = s.Radius,
		dir = dir,
		apex = s.ApexHeight,
		crouch = s.CrouchTime,
		flight = s.FlightTime,
		startAt = workspace:GetServerTimeNow(),
	})
	task.wait(s.CrouchTime)
	if not root.Parent or not Targets.isAlive(ctx.caster) then
		return
	end
	if not ctx.player then -- (a player's own computer moves their body)
		task.spawn(function()
			Kit.follow(root, s.FlightTime, function(k)
				return ThroneHammer.pathAt(from, land, s.ApexHeight, k)
			end, dir)
		end)
	end
	task.wait(s.FlightTime)
	if not Targets.isAlive(ctx.caster) then
		return
	end
	Kit.send("ThroneHammer", "land", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		point = point, -- (ArenaBreak breaks the arena within radius of point)
		normal = normal,
		radius = s.Radius,
		dir = dir,
		waveTime = s.WaveTime,
		stay = s.LeftoverStay,
	})
	-- the wave: hits each body as its edge passes
	local done: { [Model]: boolean } = { [ctx.caster] = true }
	local t0 = os.clock()
	while true do
		local t = os.clock() - t0
		local reach = s.Radius * math.clamp(t / s.WaveTime, 0, 1)
		for _, victim in ipairs(Targets.all()) do
			local vRoot = not done[victim] and Targets.root(victim)
			if vRoot then
				local off = vRoot.Position - point
				local flat = Vector3.new(off.X, 0, off.Z)
				if flat.Magnitude <= reach + 1 and off.Y > -6 and off.Y < s.HitHeight then
					done[victim] = true
					local away = if flat.Magnitude > 0.5 then flat.Unit else dir
					local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
						from = point,
						dir = away,
						point = vRoot.Position,
						damage = s.Damage,
						noKnock = true, -- (stunned, not thrown)
					})
					if outcome == "hit" then
						StatusService.stun(victim, s.StunTime)
						Kit.send("ThroneHammer", "stun", {
							caster = ctx.caster,
							spell = ctx.spellId,
							seq = ctx.seq,
							warning = true,
							victim = victim,
							time = s.StunTime,
						})
					end
				end
			end
		end
		if t >= s.WaveTime then
			break
		end
		task.wait()
	end
end

return ThroneHammer
