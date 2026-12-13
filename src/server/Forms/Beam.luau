-- Form "Beam" (Arcane Beam): after charging at the spell's Source (palm/hands) for WindUp seconds, a straight beam fires toward the
-- aim for BeamTime seconds. The caster stands still while it fires. It is checked Ticks times: the first
-- body along it (within Radius) takes Damage and a shove; walls stop it, a deflect wave stops it too.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastPoint = require(Shared.Modules.CastPoint)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)
local DeflectService = require(script.Parent.Parent.DeflectService)
local Chain = require(script.Parent.Chain) -- (Epic Chain Shock Beam: option Chain)
local MoltenTrail = require(script.Parent.MoltenTrail) -- (Epic wave 1 Lava Beam: option Molten)
local Linger = require(script.Parent.Linger) -- (Epic wave 1 Steam Beam: option Linger)
local StatusService = require(script.Parent.Parent.StatusService) -- (Epic wave 3 Blizzard Beam: option Drift)

local Beam = {}

-- Where the beam starts and which way it goes (same on every computer: Fx/Beam.luau).
function Beam.path(root: BasePart, dir: Vector3, spellId: string?): (Vector3, Vector3)
	local facing = CFrame.lookAt(root.Position, root.Position + Vector3.new(dir.X, 0, dir.Z))
	return CastPoint.fromFacing(facing, spellId), dir
end

function Beam.cast(ctx)
	local spell = ctx.spell
	local dir = ctx.aim - ctx.origin
	dir = if dir.Magnitude > 1 then dir.Unit else ctx.root.CFrame.LookVector
	Remotes.SpellFx:FireAllClients("BeamCast", {
		caster = ctx.caster,
		spell = ctx.spellId,
		dir = dir,
		seq = ctx.seq,
	})
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	local gap = spell.BeamTime / spell.Ticks
	task.wait(gap * 0.5)
	for _ = 1, spell.Ticks do
		if not Targets.isAlive(ctx.caster) or ctx.caster:GetAttribute("Ragdolled") then
			return -- knocked down: the beam stops
		end
		local origin = Beam.path(ctx.root, dir, ctx.spellId)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { ctx.caster }
		local result = workspace:Spherecast(origin, spell.Radius, dir * spell.Range, params)
		local stopAt = if result then result.Position else origin + dir * spell.Range
		-- option Molten (Epic wave 1: Lava Beam): on the first tick, molten rock starts dripping off the beam onto the
		-- ground under it: a strip of lava from 3 studs in front of the caster to under where the beam ends, spreading
		-- out along it over Molten.Grow s, that burns whoever stands in it (Forms/MoltenTrail.luau)
		if spell.Molten and not ctx.moltenLaid then
			ctx.moltenLaid = true
			task.spawn(MoltenTrail.lay, ctx, origin + dir * 3, stopAt)
		end
		-- option Crystals (Epic wave 2: Crystal Shock Beam): on the first tick a row of shock crystals erupts along the
		-- ground under the beam, from Crystals.Start studs ahead to under where it ends (Forms/ShockCrystals.luau)
		if spell.Crystals and not ctx.crystalsLaid then
			ctx.crystalsLaid = true
			task.spawn(require(script.Parent.ShockCrystals).line, ctx, origin + dir * spell.Crystals.Start, stopAt)
		end
		-- option Spikes (Epic wave 3: Glacier Beam): remember the line under the beam; when it ends a row of glacier
		-- spikes bursts up along it (below, Forms/GlacierSpikes.luau)
		if spell.Spikes then
			ctx.spikesFrom, ctx.spikesTo = origin + dir * (spell.Spikes.Start or 5), stopAt
		end
		-- option FieldLine (Epic wave 4: Magnet Beam): remember the line under the beam; when it ends the field stays
		-- there and drags people onto it (below, Forms/MagnetField.luau)
		if spell.FieldLine then
			ctx.lineFrom, ctx.lineTo = origin + dir * (spell.FieldLine.Start or 4), stopAt
		end
		local blocker, at = DeflectService.catch(ctx.caster, origin, stopAt)
		if result and not blocker then
			ctx.lingerAt = result.Position -- (Epic wave 1 Steam Beam) where the steam piles up
		end
		if blocker and at then
			DeflectService.deflected(blocker, at, origin, ctx.spellId)
		elseif result then
			local victim = Targets.fromPart(result.Instance)
			-- option Ramp (Epic wave 3: Frostbite Beam): each tick the beam holds the SAME body bites harder, Damage +
			-- Ramp x ticks already held, at most MaxDamage; losing it starts again (Forms/FrostbiteMist.luau)
			local ramp = if spell.Ramp then require(script.Parent.FrostbiteMist).beamDamage(ctx, victim) else nil
			if victim then
				local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
					from = origin,
					dir = dir,
					point = result.Position,
					damage = ramp,
				})
				if ramp then
					require(script.Parent.FrostbiteMist).beamHit(ctx, victim, outcome, ramp, result.Position)
				end
				-- option Chain (Epic: Chain Shock Beam): from a body the beam hits, lightning jumps on to the bodies
				-- near it (Forms/Chain.luau Chain.jump), at most once every Chain.Every seconds
				local c = spell.Chain
				if c and outcome == "hit" and os.clock() >= (ctx.nextChain or 0) then
					ctx.nextChain = os.clock() + c.Every
					task.spawn(Chain.jump, ctx, victim, { [victim] = true }, c)
				end
			end
		end
		-- option Drift (Epic wave 3: Blizzard Beam): snow blown off the beam settles on everyone standing within
		-- Drift.Radius studs of it (not just the body it strikes): the spell's Effect, at most every Drift.Every s
		-- per body, never the caster (downed / domed bodies get nothing: StatusService.apply)
		local dr = spell.Drift
		if dr and not blocker then
			ctx.driftAt = ctx.driftAt or {}
			local seg = stopAt - origin
			local len2 = seg:Dot(seg)
			for _, victim in ipairs(Targets.all()) do
				local vRoot = victim ~= ctx.caster and Targets.root(victim)
				if vRoot and os.clock() - (ctx.driftAt[victim] or -math.huge) >= dr.Every then
					local k = if len2 > 1e-6 then math.clamp((vRoot.Position - origin):Dot(seg) / len2, 0, 1) else 0
					if (vRoot.Position - (origin + seg * k)).Magnitude <= dr.Radius then
						ctx.driftAt[victim] = os.clock()
						StatusService.apply(victim, spell.Effect, ctx.caster)
					end
				end
			end
		end
		task.wait(gap)
	end
	-- option Linger (Epic wave 1: Steam Beam): the scalding steam piled up where the beam last struck something stays
	-- as a burning cloud (Forms/Linger.luau; the client draws it at the beam's end: Fx/SteamBeam.luau)
	if spell.Linger and ctx.lingerAt then
		task.spawn(Linger.start, ctx, ctx.lingerAt)
	end
	-- option AfterBurst (Epic wave 2: Geyser Beam): the boiling water pooled on the ground under where the beam last
	-- struck boils for AfterBurst.Delay s, then bursts up as a geyser that hits everyone on it (Forms/AfterBurst.luau;
	-- never the caster; the client draws it: Fx/GeyserBeam.luau "dark" / "burst")
	if spell.AfterBurst and ctx.lingerAt then
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = Targets.all()
		local down = workspace:Raycast(ctx.lingerAt + Vector3.new(0, 2, 0), Vector3.new(0, -14, 0), params)
		local at = if down then down.Position else ctx.lingerAt
		task.spawn(require(script.Parent.AfterBurst).run, ctx, at, Vector3.yAxis, nil)
	end
	-- option Spikes (Epic wave 3: Glacier Beam): a row of glacier spikes bursts up along the ground under the beam,
	-- racing out from the caster, launching whoever stands on it (Forms/GlacierSpikes.luau; never the caster; the
	-- client draws it: Fx/GlacierBeam.luau "spikes")
	if spell.Spikes and ctx.spikesTo then
		task.spawn(require(script.Parent.GlacierSpikes).row, ctx, ctx.spikesFrom, ctx.spikesTo, "beam")
	end
	-- option FieldLine (Epic wave 4: Magnet Beam): the field line stays along the ground under the beam and drags
	-- anyone near it sideways onto it (Forms/MagnetField.luau; the client draws it: Fx/MagnetBeam.luau "line")
	if spell.FieldLine and ctx.lineTo then
		task.spawn(require(script.Parent.MagnetField).line, ctx, ctx.lineFrom, ctx.lineTo)
	end
end

return Beam
