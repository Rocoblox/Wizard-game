-- Form "Laser" (Laser = Lightning + Light, a Rare Reaction cast alone; Wizard Combo Spells §4 row 18):
-- "An instant, long, thin beam; high damage, no effect". Effect: Extra damage.
--
-- In plain words: after the charge (the light gathers to a needle point at the fingertip), one razor-thin beam
-- fires instantly toward the aim, up to Range studs. The first body on the line (within Radius of it) takes the
-- high Damage and a short jolt; walls stop it, a deflect wave catches it (W-032). No status effect: its effect IS
-- the damage. Every screen draws it (SpellFx "SpellStep", client Fx/Laser.luau).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)
local DeflectService = require(script.Parent.Parent.DeflectService)

local Laser = {}

function Laser.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	if not Targets.isAlive(ctx.caster) or ctx.caster:GetAttribute("Ragdolled") then
		return
	end
	local spell = ctx.spell
	local origin: Vector3 = ctx.origin
	local dir = ctx.aim - origin
	dir = if dir.Magnitude > 1 then dir.Unit else ctx.root.CFrame.LookVector
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	p.FilterDescendantsInstances = { ctx.caster }
	local result = workspace:Spherecast(origin, spell.Radius, dir * spell.Range, p)
	local stopAt = if result then result.Position else origin + dir * spell.Range
	local normal = if result then result.Normal else -dir
	local victim, outcome = nil, nil
	local blocker, at = DeflectService.catch(ctx.caster, origin, stopAt)
	if blocker and at then
		DeflectService.deflected(blocker, at, origin, ctx.spellId)
		stopAt, normal = at, -dir
	elseif result then
		victim = Targets.fromPart(result.Instance)
		if victim then
			outcome = HitService.hit(ctx.caster, victim, ctx.spellId, { from = origin, dir = dir, point = stopAt })
		end
	end
	Remotes.SpellFx:FireAllClients("SpellStep", {
		spell = ctx.spellId,
		fx = ctx.spellId,
		step = "fire",
		caster = ctx.caster,
		from = origin,
		point = stopAt,
		normal = normal,
		hitWorld = result ~= nil and victim == nil,
		victim = victim,
		outcome = outcome,
	})
end

return Laser
