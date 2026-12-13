-- Form "Swirl": a big wind swirl that stands on the aimed spot (no further than Range) for a while. Two Rare
-- Reactions cast alone use it (Wizard Combo Spells §4), each with its own Mode:
--
--   Sandstorm (Wind + Earth, row 19) "A sand cloud that blinds and pushes" (Blind, Knockback), Mode "Gusts":
--     the sand cloud rolls out to the spot in Travel s. Everyone inside it (Radius, Height) is hit when it lands
--     (Damage, pushed out hard, Blinded), and for Duration s it keeps gusting: every Gust.Every s everyone inside
--     takes Gust.Damage and a smaller push out, and their Blind starts again (so inside the cloud you can't see).
--   Hurricane (Wind + Water, row 20) "A big swirl that pulls players in, then throws them out" (Soaked,
--     Knockback), Mode "PullThrow": the swirl forms on the spot in Travel s and for PullTime s drags everyone
--     within Radius in toward its eye, spinning them round it (the Pull effect with a sideways Swirl). Then it
--     bursts: everyone within ThrowRadius takes Damage, is thrown out and up (Knockback) and Soaked.
--
-- Config "Effect" = Knockback (HitService makes the push harder), "AlsoEffect" = Blind / Soaked (Forms/RareHit).
-- Every screen draws it (SpellFx "SpellStep", client Fx/Sandstorm.luau and Fx/Hurricane.luau).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local StatusService = require(script.Parent.Parent.StatusService)
local WindCarry = require(script.Parent.WindCarry)
local Pillar = require(script.Parent.Pillar)
local RareHit = require(script.Parent.RareHit)

local Swirl = {}

local function outward(v): Vector3
	return if v.flat.Magnitude > 0.2 then v.flat else Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
end

local function send(ctx, step: string, data)
	data.spell = ctx.spellId
	data.fx = ctx.spellId -- client Fx/<spell id>.luau
	data.step = step
	data.caster = ctx.caster
	Remotes.SpellFx:FireAllClients("SpellStep", data)
end

local function gusts(ctx, point: Vector3, normal: Vector3)
	local spell = ctx.spell
	local hits = {}
	for _, v in ipairs(RareHit.inside(ctx, point, spell.Radius, 3, spell.Height, Targets)) do
		local outcome = RareHit.hit(ctx, v.model, {
			from = point,
			dir = outward(v),
			point = v.root.Position,
			noKnock = spell.Carry ~= nil, -- (the wind carry throws them instead)
		})
		if outcome == "hit" and spell.Carry then -- owner 2026-12-10: swept up into the storm (Forms/WindCarry)
			WindCarry.carry(v.model, point, spell.Carry)
		end
		table.insert(hits, { victim = v.model, outcome = outcome })
	end
	send(ctx, "land", { point = point, normal = normal, radius = spell.Radius, hits = hits })
	local g = spell.Gust
	local knock = { Push = g.Push, Up = g.Up, Ragdoll = 0, Tumble = "Spin", PushTime = g.PushTime }
	local t0 = os.clock()
	local nextGust = g.Every
	while os.clock() - t0 < spell.Duration do
		task.wait(0.1)
		if os.clock() - t0 >= nextGust then
			nextGust += g.Every
			local struck = {}
			for _, v in ipairs(RareHit.inside(ctx, point, spell.Radius, 3, spell.Height, Targets)) do
				if v.model:GetAttribute("Ragdolled") then
					continue -- (down or carried: the gust would only flash its shield)
				end
				local outcome = RareHit.hit(ctx, v.model, {
					from = point,
					dir = outward(v),
					point = v.root.Position,
					damage = g.Damage,
					knock = knock,
				})
				table.insert(struck, { victim = v.model, outcome = outcome })
			end
			send(ctx, "gust", { point = point, radius = spell.Radius, hits = struck })
		end
	end
	send(ctx, "fade", { point = point })
end

local function pullThrow(ctx, point: Vector3, normal: Vector3)
	local spell = ctx.spell
	local eye = point + Vector3.new(0, 2.5, 0)
	local pull = { Time = spell.PullTime, Speed = spell.PullSpeed, StopAt = spell.StopAt, Swirl = spell.Spin }
	send(ctx, "land", { point = point, normal = normal, radius = spell.Radius, pullTime = spell.PullTime })
	-- owner 2026-12-10: anyone in reach (or walking in) while it spins is caught (Damage, Soaked), knocked limp and
	-- whirled round inside the funnel in the air (Forms/WindCarry.luau), then thrown out by the burst.
	-- Someone who can't be knocked down (just stood up) is dragged round and in standing, as before.
	local caught: { [Model]: any } = {}
	local t0 = os.clock()
	while os.clock() - t0 < spell.PullTime do
		local left = spell.PullTime - (os.clock() - t0)
		for _, v in ipairs(RareHit.inside(ctx, point, spell.Radius, 4, spell.Height, Targets)) do
			if not caught[v.model] and not v.model:GetAttribute("Ragdolled") then
				caught[v.model] = true
				local outcome = RareHit.hit(ctx, v.model, {
					from = point,
					dir = outward(v),
					point = v.root.Position,
					noKnock = true,
				})
				local carry = spell.Carry and table.clone(spell.Carry)
				if carry then
					carry.Time = left
				end
				if outcome == "hit" then
					caught[v.model] = "hit" -- (already took the Damage: the burst only throws them)
				end
				if outcome ~= "hit" or not carry or not WindCarry.carry(v.model, point, carry) then
					StatusService.pull(
						v.model,
						eye,
						{ Time = left, Speed = pull.Speed, StopAt = pull.StopAt, Swirl = pull.Swirl }
					)
				end
			end
		end
		task.wait(0.25)
	end
	-- the burst: whoever is still standing close is thrown out and up, soaked (the carried ones are flung out by
	-- the carry itself and were already hit when caught)
	local hits = {}
	for _, v in ipairs(RareHit.inside(ctx, point, spell.ThrowRadius, 4, spell.Height, Targets)) do
		if not WindCarry.isCarried(v.model) then
			local outcome = RareHit.hit(ctx, v.model, {
				from = point,
				dir = outward(v),
				point = v.root.Position,
				damage = if caught[v.model] == "hit" then 0 else nil,
			})
			table.insert(hits, { victim = v.model, outcome = outcome })
		end
	end
	send(ctx, "burst", { point = point, normal = normal, radius = spell.ThrowRadius, hits = hits })
end

function Swirl.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	local spell = ctx.spell
	local point, normal = Pillar.spot(ctx)
	send(ctx, "cast", {
		from = ctx.origin,
		point = point,
		normal = normal,
		travel = spell.Travel,
		radius = spell.Radius,
		height = spell.Height,
		duration = spell.Duration or spell.PullTime,
	})
	task.wait(spell.Travel)
	if spell.Mode == "PullThrow" then
		pullThrow(ctx, point, normal)
	else
		gusts(ctx, point, normal)
	end
end

return Swirl
