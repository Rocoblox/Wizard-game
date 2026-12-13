-- Form "TractorBeam" (Rare Technique Beam + Hook, cast in Arcane; Wizard Combo Spells §5: "a beam that slowly drags
-- the target to you"). After the charge a beam shoots from both palms toward the aim (Range, Radius fat). The first
-- body it touches is caught (Damage) and then dragged toward the caster at DragSpeed studs/s for up to BeamTime
-- seconds, until it is StopAt studs away; while held it takes Damage again every DamageEvery seconds.
-- The hold breaks when: the time is up, the caster is knocked down or dies, the target is knocked down, a wall comes
-- between them, the target's Block or Dome stops it, or the target gets more than Range + 8 studs away.
-- Pulling uses short shoves like Arcane Hook's pull (RagdollService.knock, standing), not a new status.
-- Every screen draws it from "SpellStep" (client Fx/TractorBeam.luau): "miss" (nothing caught), "latch", "release".

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastPoint = require(Shared.Modules.CastPoint)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)
local DeflectService = require(script.Parent.Parent.DeflectService)
local RagdollService = require(script.Parent.Parent.RagdollService)

local TractorBeam = {}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function TractorBeam.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	local spell = ctx.spell
	local caster: Model = ctx.caster
	if not Targets.isAlive(caster) then
		return
	end
	local origin = CastPoint.origin(ctx.root, ctx.aim, ctx.spellId)
	local dir = ctx.aim - origin
	dir = if dir.Magnitude > 1 then dir.Unit else ctx.root.CFrame.LookVector
	local function send(phase: string, extra)
		local data = { fx = "TractorBeam", step = phase, caster = caster, spell = ctx.spellId, seq = ctx.seq }
		for k, v in pairs(extra) do
			data[k] = v
		end
		Remotes.SpellFx:FireAllClients("SpellStep", data)
	end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { caster }
	local result = workspace:Spherecast(origin, spell.Radius, dir * spell.Range, params)
	local stopAt = if result then result.Position else origin + dir * spell.Range
	local blocker, at = DeflectService.catch(caster, origin, stopAt)
	if blocker and at then
		DeflectService.deflected(blocker, at, origin, ctx.spellId)
		send("miss", { origin = origin, point = at, time = spell.MissTime })
		return
	end
	local victim = result and Targets.fromPart(result.Instance)
	if not victim or not result then
		send("miss", { origin = origin, point = stopAt, time = spell.MissTime })
		return
	end
	local outcome = HitService.hit(caster, victim, ctx.spellId, {
		from = origin,
		dir = -dir,
		point = result.Position,
		noKnock = true, -- the drag below does the moving
	})
	if outcome ~= "hit" then
		send("miss", { origin = origin, point = result.Position, time = spell.MissTime })
		return
	end
	send("latch", { victim = victim, origin = origin, time = spell.BeamTime })

	local sight = RaycastParams.new()
	sight.FilterType = Enum.RaycastFilterType.Exclude
	sight.FilterDescendantsInstances = Targets.all()
	local t0 = os.clock()
	local nextDamage = spell.DamageEvery
	while os.clock() - t0 < spell.BeamTime do
		task.wait(spell.Tick)
		local cRoot, vRoot = Targets.root(caster), Targets.root(victim)
		if
			not cRoot
			or not vRoot
			or not Targets.isAlive(caster)
			or not Targets.isAlive(victim)
			or caster:GetAttribute("Ragdolled")
			or victim:GetAttribute("Ragdolled")
		then
			break
		end
		local from = CastPoint.origin(cRoot, vRoot.Position, ctx.spellId)
		local toCaster = flat(cRoot.Position - vRoot.Position)
		if toCaster.Magnitude > spell.Range + 8 then
			break
		end
		if workspace:Raycast(from, vRoot.Position - from, sight) then
			break -- a wall came between them
		end
		local b = DeflectService.catch(caster, from, vRoot.Position)
		if b or HitService.isBlocked(victim, from) then
			DeflectService.deflected(victim, vRoot.Position, from, ctx.spellId)
			break
		end
		-- owner (2026-12-10): the victim stops in FRONT of the caster, never on top of him: the drag slows down as
		-- it nears StopAt (so the shove can't carry them past it) and holds them there once they arrive
		local gap = toCaster.Magnitude - spell.StopAt
		local push = spell.Tick + 0.06
		local speed = math.clamp(gap / push, 0, spell.DragSpeed)
		RagdollService.knock(
			victim,
			toCaster.Unit * speed + Vector3.new(0, if speed > 0.5 then 1.5 else 0, 0),
			0,
			push,
			nil
		)
		nextDamage -= spell.Tick
		if nextDamage <= 0 then
			nextDamage = spell.DamageEvery
			if
				HitService.hit(caster, victim, ctx.spellId, {
					from = from,
					dir = toCaster,
					point = vRoot.Position,
					noKnock = true,
				}) ~= "hit"
			then
				break
			end
		end
	end
	send("release", { victim = victim })
end

return TractorBeam
