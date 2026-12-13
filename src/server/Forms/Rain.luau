-- Form "Rain" (Arcane Rain, Rain alone: "spells fall onto the aimed spot after a short warning",
-- Wizard Base Spells). A glowing circle marks the spot for Warning seconds (so it can be dodged), then Drops
-- bolts fall one after another onto random points inside it. Each bolt hits everyone near where it lands;
-- one victim can be hit by at most MaxHitsEach bolts.
-- Option Seek (Epic Storm Rain): the strikes hunt bodies inside the circle (Forms/SeekRain.luau).
-- Option Crystals (Epic Crystal Shock Rain): each shard stays where it lands as a shock crystal (Forms/ShockCrystals).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)
local Pillar = require(script.Parent.Pillar)

local Rain = {}

function Rain.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	local spell = ctx.spell
	if spell.Seek then -- (Epic Storm Rain) strikes that hunt bodies inside the circle: Forms/SeekRain.luau
		require(script.Parent.SeekRain).run(ctx)
		return
	end
	local point = Pillar.spot(ctx)
	-- where each bolt lands, decided now so every screen draws the same rain
	local rng = Random.new()
	local drops = {}
	for i = 1, spell.Drops do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = spell.Radius * math.sqrt(rng:NextNumber(0, 1))
		drops[i] = point + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
	end
	Remotes.SpellFx:FireAllClients("RainCast", {
		caster = ctx.caster,
		spell = ctx.spellId,
		point = point,
		drops = drops,
		warning = spell.Warning,
		gap = spell.DropGap,
		fall = spell.FallTime,
		seq = ctx.seq,
	})
	task.wait(spell.Warning)
	if spell.Linger then -- (Epic Plasma Rain) the circle stays a crackling field after the last drop (Forms/Linger)
		task.delay((#drops - 1) * spell.DropGap + spell.FallTime, function()
			require(script.Parent.Linger).start(ctx, point)
		end)
	end
	local hits: { [Model]: number } = {}
	for i, at in ipairs(drops) do
		task.delay((i - 1) * spell.DropGap + spell.FallTime, function()
			if spell.Crystals then -- (Epic wave 2 Crystal Shock Rain) the shard stays as a shock crystal
				require(script.Parent.ShockCrystals).drop(ctx, at)
			end
			if spell.Stones then -- (Epic wave 4 Magnet Rain) the lodestone stays planted and pulls: Forms/MagnetField
				task.spawn(require(script.Parent.MagnetField).stone, ctx, at)
			end
			if spell.Ramp then -- (Epic wave 3 Frostbite Rain) bites harder the longer you stand in the circle
				ctx.rainStay = ctx.rainStay or {}
				require(script.Parent.FrostbiteMist).rainDrop(ctx, at, point, ctx.rainStay, hits)
				return
			end
			for _, victim in ipairs(Targets.all()) do
				local vRoot = victim ~= ctx.caster and Targets.root(victim)
				if vRoot and (hits[victim] or 0) < spell.MaxHitsEach then
					local o = vRoot.Position - at
					if Vector3.new(o.X, 0, o.Z).Magnitude <= spell.DropRadius and o.Y > -2 and o.Y < 7 then
						hits[victim] = (hits[victim] or 0) + 1
						HitService.hit(ctx.caster, victim, ctx.spellId, {
							from = at + Vector3.new(0, 10, 0),
							dir = Vector3.new(o.X, 0, o.Z),
							point = vRoot.Position,
						})
					end
				end
			end
		end)
	end
end

return Rain
