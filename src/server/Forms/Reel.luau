-- Reeling a hooked body in (Epic pilot 2026-12-10: Frost Harpoon = Frost + Harpoon). Not a Form on its own:
-- Forms/Bolt calls Reel.drag after a real hit when the spell has Pull + Reel. Instead of Harpoon's single long shove
-- (which can carry a body past its stop if the caster moves), the victim is dragged toward the caster in short
-- shoves (like Tractor Beam, Forms/TractorBeam.luau) that slow down as they near Pull.StopAt studs in front of him,
-- so the victim always stops IN FRONT of the caster, never on him (owner rule W-046).
-- Reel: Speed (studs/s, top drag speed), Time (s, the most it can drag), Tick (s between shoves), Arrive (optional
-- effect name put on the victim when it arrives: Frost Harpoon's Root, its feet frozen to the ground). PLACEHOLDER.
-- The reel breaks when the time is up, the victim arrives, either body is knocked down or dies, a wall comes
-- between them, or the victim's Block / Dome stops it.
-- Every screen gets SpellStep "reelEnd" { victim, arrived } (fx = the spell id: Fx/<SpellId>.luau) to let the
-- chain go.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastPoint = require(Shared.Modules.CastPoint)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)
local RagdollService = require(script.Parent.Parent.RagdollService)
local StatusService = require(script.Parent.Parent.StatusService)

local Reel = {}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function Reel.drag(ctx, victim: Model, seq: number)
	local spell = ctx.spell
	local r = spell.Reel
	local stopAt = spell.Pull.StopAt
	local caster: Model = ctx.caster
	local sight = RaycastParams.new()
	sight.FilterType = Enum.RaycastFilterType.Exclude
	sight.FilterDescendantsInstances = Targets.all()
	local arrived = false
	local t0 = os.clock()
	-- option Bite (Epic wave 3: Frostbite Hook): while dragged, every Bite.Every s the cold line bites the victim,
	-- harder each time (Forms/FrostbiteMist.luau)
	local bite = if r.Bite then { n = 0, at = t0 + r.Bite.Every } else nil
	while os.clock() - t0 < r.Time do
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
		local toCaster = flat(cRoot.Position - vRoot.Position)
		local gap = toCaster.Magnitude - stopAt
		if gap <= 0.6 then
			arrived = true
			break
		end
		local from = CastPoint.origin(cRoot, vRoot.Position, ctx.spellId)
		if workspace:Raycast(from, vRoot.Position - from, sight) or HitService.isBlocked(victim, from) then
			break -- a wall came between them, or a Block / Dome
		end
		-- slows down near the stop so the last shove can't carry the body past it (or onto the caster)
		local push = r.Tick + 0.06
		local speed = math.clamp(gap / push, 0, r.Speed)
		RagdollService.knock(
			victim,
			toCaster.Unit * speed + Vector3.new(0, if speed > 4 then 2 else 0, 0),
			0,
			push,
			nil
		)
		if bite and os.clock() >= bite.at then
			bite.at += r.Bite.Every
			require(script.Parent.FrostbiteMist).reelBite(ctx, victim, bite, cRoot.Position)
		end
		task.wait(r.Tick)
	end
	if arrived and r.Arrive then
		StatusService.apply(victim, r.Arrive, caster) -- (it skips knocked-down or Dome-protected bodies itself)
	end
	Remotes.SpellFx:FireAllClients("SpellStep", {
		fx = ctx.spellId,
		step = "reelEnd",
		caster = caster,
		spell = ctx.spellId,
		seq = seq,
		victim = victim,
		arrived = arrived,
	})
end

return Reel
