-- Form "Aura" (Aurora = Wind + Light, a Rare Reaction cast alone; Wizard Combo Spells §4 row 22):
-- "Glowing ribbons around you that speed you up". Effect: Speed.
--
-- In plain words: after the charge, glowing ribbons of light unfurl round the caster and the caster walks faster
-- (the Speed effect, Config.Spells.Effects.Speed: SpeedScale x the walk speed for Time seconds; StatusService).
-- It hits nobody. Every screen draws the ribbons for as long as the Speed lasts (SpellFx "SpellStep" and the
-- "SpeedUntil" stamp on the body, client Fx/Aurora.luau).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local StatusService = require(script.Parent.Parent.StatusService)

local Aura = {}

function Aura.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	if ctx.caster:GetAttribute("Ragdolled") then
		return
	end
	StatusService.apply(ctx.caster, ctx.spell.Effect, ctx.caster)
	Remotes.SpellFx:FireAllClients("SpellStep", {
		spell = ctx.spellId,
		fx = ctx.spellId,
		step = "unfurl",
		caster = ctx.caster,
		time = Config.Spells.Effects.Speed.Time,
	})
end

return Aura
