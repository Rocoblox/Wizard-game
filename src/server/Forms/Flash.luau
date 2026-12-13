-- Form "Flash" (Light alone: "bright burst around you, small self-heal", Wizard Base Spells).
-- A burst of light around the caster: everyone within Radius takes a small hit and is shoved back, and the
-- caster heals a little (W-034: Light heals, but only small heals). Blind (the combo effect) is not added here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)

local Flash = {}

function Flash.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	local spell = ctx.spell
	local center = ctx.root.Position
	Remotes.SpellFx:FireAllClients("FlashBurst", {
		caster = ctx.caster,
		spell = ctx.spellId,
		point = center,
		seq = ctx.seq,
	})
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.root(victim)
		if vRoot then
			local offset = vRoot.Position - center
			if offset.Magnitude <= spell.Radius then
				HitService.hit(ctx.caster, victim, ctx.spellId, {
					from = center,
					dir = offset,
					point = vRoot.Position,
				})
			end
		end
	end
	local hum = ctx.caster:FindFirstChildOfClass("Humanoid")
	-- (option: a spell without Heal heals nothing, e.g. Solar Flare, a Rare Fire Reaction: Burn + Blind, no heal)
	if hum and hum.Health > 0 and (spell.Heal or 0) > 0 then
		hum.Health = math.min(hum.MaxHealth, hum.Health + spell.Heal)
	end
end

return Flash
