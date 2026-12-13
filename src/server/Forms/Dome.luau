-- Form "Dome" (Rare Technique Orb + Wall, cast in Arcane; Wizard Combo Spells §5: "a bubble around you that stops
-- spells for a moment"). It stays an attack-slot spell (W-034): taking it costs an attack.
-- After the charge a bubble of Radius studs closes round the caster and moves with them for Duration seconds.
-- Enemy spells coming at the caster from outside the bubble are stopped on its surface (DeflectService: flying
-- spells and beams in catch, direct hits in HitService.isBlocked). The caster's own spells go out through it.
-- It does no damage of its own (the notes give it none). Every screen draws it from "SpellStep" (Fx/Dome.luau):
-- "up" when it closes, "stop" for each spell it stops (sent by DeflectService.deflected), "down" when it opens.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local DeflectService = require(script.Parent.Parent.DeflectService)
local Crater = require(script.Parent.Crater)

local Dome = {}

function Dome.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	local spell = ctx.spell
	if not Targets.isAlive(ctx.caster) then
		return
	end
	DeflectService.addDome(ctx.caster, ctx.spellId, spell.Radius, spell.Duration)
	if spell.Crater then -- (Epic Fire Dome) anyone inside or touching the dome keeps getting Crater.TickEffect
		local caster = ctx.caster
		Crater.start(ctx, function()
			local r = Targets.isAlive(caster) and Targets.root(caster)
			return if r then r.Position - Vector3.new(0, 3, 0) else nil
		end)
	end
	Remotes.SpellFx:FireAllClients("SpellStep", {
		fx = "Dome",
		step = "up",
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		radius = spell.Radius,
		time = spell.Duration,
	})
	task.delay(spell.Duration, function()
		Remotes.SpellFx:FireAllClients("SpellStep", {
			fx = "Dome",
			step = "down",
			caster = ctx.caster,
			spell = ctx.spellId,
			seq = ctx.seq,
			radius = spell.Radius,
		})
	end)
end

return Dome
