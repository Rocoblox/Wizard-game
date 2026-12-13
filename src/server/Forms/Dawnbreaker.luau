-- Form "Dawnbreaker": Legendary A3 Dawnbreaker (Angel, great bow, zone denial). Vault: Wizard Legendary
-- Abilities.md "Batch 2", W-070. The server decides every hit; clients draw (client Fx/Dawnbreaker.luau).
--
-- Timeline after G (numbers in Config, PLACEHOLDER):
--   charge   WindUp s: dawn light, the bow draws itself out of light; light-line wings, a sun disc
--   draw     DrawTime s: an orange-gold circle (Radius) at the point under the mouse at the press (pushed out to
--            MinRange / pulled in to MaxRange, on the ground) on every screen; the bow drawn up at the sky
--   loose    the volley flies up; from here the caster is free (Busy ends) while the rain keeps going on its own
--   rain     RainTime s: every TickEvery s everyone inside takes TickDamage (no push). The last tick breaks arena
--            pieces in the circle.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local HitService = require(script.Parent.Parent.HitService)
local Kit = require(script.Parent.TechniqueKit)
local HeavensLance = require(script.Parent.HeavensLance)

local Dawnbreaker = {}

function Dawnbreaker.cast(ctx)
	local s = ctx.spell
	local point, normal = HeavensLance.target(ctx, s.MinRange, s.MaxRange) -- locked at the press
	if not CastCharge.wait(ctx) then
		return
	end
	if not Targets.isAlive(ctx.caster) then
		return
	end
	local root: BasePart = ctx.root
	local dir = Kit.flat(point - root.Position)
	if dir == Vector3.zero then
		dir = Kit.aimDir(ctx)
	end
	Kit.send("Dawnbreaker", "draw", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true, -- (not a hit: ArenaBreak skips it)
		ground = point,
		normal = normal,
		radius = s.Radius,
		dir = dir,
		drawTime = s.DrawTime,
		rainTime = s.RainTime,
		every = s.TickEvery,
		startAt = workspace:GetServerTimeNow(),
	})
	task.wait(s.DrawTime)
	if not root.Parent or not Targets.isAlive(ctx.caster) then
		return
	end
	Kit.send("Dawnbreaker", "loose", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true,
		start = root.Position + Vector3.new(0, 3, 0),
		ground = point,
		normal = normal,
		radius = s.Radius,
		rainTime = s.RainTime,
		stay = s.LeftoverStay,
	})
	-- the rain (it keeps falling even if the caster falls: the volley is already in the air)
	local ticks = math.max(1, math.floor(s.RainTime / s.TickEvery + 1e-6))
	for i = 1, ticks do
		task.wait(s.TickEvery)
		local hits = {}
		for _, victim in ipairs(Targets.all()) do
			local vRoot = victim ~= ctx.caster and Targets.root(victim)
			if vRoot then
				local off = vRoot.Position - point
				local flat = Vector3.new(off.X, 0, off.Z)
				if flat.Magnitude <= s.Radius and off.Y > -6 and off.Y < s.HitHeight then
					local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
						from = vRoot.Position + Vector3.new(0, 8, 0),
						dir = if flat.Magnitude > 0.5 then flat.Unit else dir,
						point = vRoot.Position,
						damage = s.TickDamage,
						noKnock = true, -- (a sting, not a throw)
					})
					if outcome == "hit" then
						table.insert(hits, victim)
					end
				end
			end
		end
		local last = i == ticks
		Kit.send("Dawnbreaker", "tick", {
			caster = ctx.caster,
			spell = ctx.spellId,
			seq = ctx.seq,
			warning = if last then nil else true, -- (only the last breaks the arena)
			point = if last then point else nil,
			ground = point,
			radius = s.Radius,
			victims = hits,
			index = i,
			last = last,
		})
	end
end

return Dawnbreaker
