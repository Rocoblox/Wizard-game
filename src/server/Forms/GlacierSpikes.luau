-- Option "Spikes" (Epic wave 3: the Glacier family = Frost + Earth + a Form). Glacier's own behaviour ("huge ice
-- spikes burst from the ground", Launch + Slow, Wizard Combo Spells §4 row 10) carried into a Form as a ROW of
-- glacier spikes bursting up along a line on the ground, one cluster after another (so the row races along it).
-- Whoever stands within Spikes.Reach of a cluster when it bursts is hit once per cast: Spikes.Damage, Spikes.Knock
-- (thrown up) and the spell's effects (Launch, Slow) through HitService. Never the caster (W-046); downed / domed
-- bodies are shielded in HitService.
-- Used by:
--   Glacier Beam (Forms/Beam.luau)  when the beam ends: from Spikes.Start studs ahead of the hands to under where
--                                    the beam ended, racing out from the caster (kind "beam")
--   Glacier Dash (Forms/Dash.luau)  when he lands: along the path behind him, from where he started to
--                                    Spikes.StopShort studs before where he stopped, chasing him (kind "trail")
-- Every screen draws it from one "SpellStep" step "spikes" (client Fx/<spell id>.luau spikes(data)): the spots and
-- the second each one bursts, so the frost line (the warning) and the spikes line up with the server's hits.
-- Config: Spikes = { Start?, Spacing, Count, Delay, Gap, Reach, Damage, Knock, StopShort? }. All PLACEHOLDER.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local HitService = require(script.Parent.Parent.HitService)
local TechniqueKit = require(script.Parent.TechniqueKit)

local GlacierSpikes = {}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- A row of spike clusters on the ground from `from` to `to` (only the flat direction counts; each spot is dropped
-- onto the ground under it, a spot with no ground near is skipped: no spikes hanging in the air).
function GlacierSpikes.row(ctx, from: Vector3, to: Vector3, kind: string?)
	local s = ctx.spell.Spikes
	if not s then
		return
	end
	local line = flat(to - from)
	local len = line.Magnitude
	if len < 1 then
		return
	end
	local dir = line.Unit
	local params = TechniqueKit.params()
	local spots: { Vector3 } = {}
	local times: { number } = {}
	local n = math.min(s.Count, math.floor(len / s.Spacing) + 1)
	for i = 1, n do
		local p = from + dir * math.min((i - 1) * s.Spacing, len)
		local g = TechniqueKit.ground(p, params, 6, 14)
		if g then
			table.insert(spots, g)
			table.insert(times, s.Delay + (#spots - 1) * s.Gap)
		end
	end
	if #spots == 0 then
		return
	end
	TechniqueKit.send(ctx.spellId, "spikes", {
		caster = ctx.caster,
		spell = ctx.spellId,
		spots = spots,
		times = times,
		dir = dir,
		reach = s.Reach,
		kind = kind or "beam",
	})
	local t0 = os.clock()
	local hit: { [Model]: boolean } = {}
	for i, spot in ipairs(spots) do
		local wait = times[i] - (os.clock() - t0)
		if wait > 0 then
			task.wait(wait)
		end
		for _, victim in ipairs(Targets.all()) do
			local vRoot = victim ~= ctx.caster and not hit[victim] and Targets.root(victim)
			if vRoot then
				local o = vRoot.Position - spot
				local side = flat(o)
				if side.Magnitude <= s.Reach and o.Y > -2 and o.Y < 8 then
					hit[victim] = true
					HitService.hit(ctx.caster, victim, ctx.spellId, {
						from = spot,
						dir = dir * 0.5 + (if side.Magnitude > 0.2 then side.Unit else Vector3.zero),
						point = vRoot.Position,
						damage = s.Damage,
						knock = s.Knock,
					})
				end
			end
		end
	end
end

return GlacierSpikes
