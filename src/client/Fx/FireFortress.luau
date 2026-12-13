-- Ring of Fire look (Epic batch 2, Fire + Fortress = Fire + Push + Wall; Source "Ground", pose "Fortress"). "Walls of
-- fire burst up in a ring around you, pushing and burning everyone they touch." Server: Forms/Fortress (solid
-- invisible walls; they widen and shove, stand, then fall outward). Effect: Burn. Shape word: RING.
-- Charge: Meteor Leap's charge (flames catching round the feet).
-- Rise (SpellStep "rise"): every wall bursts up as a short Fire Wall curtain (flame blades, fire rolling up over a
--   white-hot line on the ground, embers); the ring widens (W-039), leaving a scorched ring; the floor inside glows orange.
-- Crash (SpellStep "crash"): the flames lean outward and slam down in a wave of fire bursting out from each wall.

local Common = require(script.Parent.Common)
local FR = require(script.Parent.FireReactions)
local Flame = require(script.Parent.Flame)
local FireLeapSlam = require(script.Parent.FireLeapSlam)
local Kit = require(script.Parent.Kit)
local Arcane = require(script.Parent.Arcane)
local Mesh = require(script.Parent.Mesh)

local FireFortress = {}
FireFortress.OwnSteps = true

local SOOT = Color3.fromRGB(30, 24, 22)
local rings: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

FireFortress.charge = FireLeapSlam.charge

function FireFortress.rise(data)
	local el = Common.element(data.spell)
	local center: Vector3 = data.center
	local outs: { Vector3 } = data.outs or {}
	local feet: { number } = data.feet or {}
	local heights: { number } = data.heights or {}
	local r0: number, r1: number = data.r0 or 4, data.r1 or 10
	local adv: number = data.advance or 0.35
	local thick: number = data.thick or 1.2
	local duration: number = data.duration or 4
	local n = #outs
	local budget = Kit.budget.new(center, Kit.isMine(data.caster))
	local lod = budget.lod
	-- each wall is a short Fire Wall curtain (the approved Fx/FireWall look): a white-hot base line, tall flame
	-- blades (Blender "FlameBlade") standing on it, hot flames shooting up from the line and fire rolling up
	-- through the full height
	local walls = {}
	local rate = math.max(lod, 0.5)
	local per = if lod >= 1 then 3 elseif lod >= 0.5 then 2 else 1
	for i, out in ipairs(outs) do
		local h = heights[i] or 8
		local base = Common.part({ Size = Vector3.one, Color = el.Core, Transparency = 0.1 })
		Common.tween(base, 0.6, { Color = el.Secondary })
		local body = Common.part({ Size = Vector3.one, Transparency = 1 })
		local wl = { out = out, foot = feet[i] or center.Y, h = h, base = base, body = body, blades = {}, fx = {} }
		wl.fx[1] = Common.emitter(
			base,
			Flame.fire({
				Shape = Enum.ParticleEmitterShape.Box,
				Color = Flame.HOT,
				Size = Common.nseq({ { 0, h * 0.25 }, { 0.5, h * 0.42 }, { 1, h * 0.3 } }),
				Transparency = Common.nseq({ { 0, 0.05 }, { 0.7, 0.25 }, { 1, 1 } }),
				Speed = NumberRange.new(h * 0.6, h * 0.95),
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(6, 6),
				Acceleration = Vector3.new(0, 6, 0),
				Lifetime = NumberRange.new(0.5, 0.65),
				Rate = 10 * rate,
				LightEmission = 0.5,
			})
		)
		wl.fx[2] = Common.emitter(
			body,
			Flame.fire({
				Shape = Enum.ParticleEmitterShape.Box,
				Color = Flame.OWN,
				Size = Common.nseq({ { 0, h * 0.24 }, { 0.5, h * 0.4 }, { 1, h * 0.44 } }),
				Transparency = Common.nseq({ { 0, 0.15 }, { 0.7, 0.35 }, { 1, 1 } }),
				Speed = NumberRange.new(3, 6),
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(12, 12),
				Acceleration = Vector3.new(0, 6, 0),
				Lifetime = NumberRange.new(0.6, 0.8),
				Rate = 8 * rate,
			})
		)
		wl.fx[3] = Common.emitter(body, FR.embers(el, { Rate = 6 * lod, Speed = NumberRange.new(4, 9) }))
		if Mesh.has("FlameBlade") then
			for b = 1, per do
				for _, hot in ipairs({ false, true }) do
					local bh = h * (if hot then 0.55 else 0.85) * (0.85 + math.random() * 0.3)
					local blade = Mesh.clone("FlameBlade", {
						Material = Enum.Material.Neon,
						Color = if hot then el.Core else el.Secondary,
						Transparency = if hot then 0.35 else 0.45,
						Size = Vector3.new(if hot then 0.9 else 1.8, bh, 0.05),
					})
					if blade then
						table.insert(
							wl.blades,
							{ part = blade, x = (b - 0.5) / per - 0.5, h = bh, hot = hot, seed = math.random() * 50 }
						)
					end
				end
			end
		end
		walls[i] = wl
		Kit.starFlash(Vector3.new(center.X, wl.foot, center.Z) + out * r0 + Vector3.new(0, 1, 0), el.Secondary, 4, 2)
	end
	Kit.stage({ from = center, hold = 0.12, worldOnly = true, world = 0.18, tint = el.Light })
	Kit.floorLight(center, el.Light, r1 * 1.4, 2, duration + adv, { budget = budget })
	Common.sound("FlameCast", center)
	Common.sound("WallUp", center)
	local clock = 0
	local function place(r: number)
		local w = 2 * r * math.tan(math.pi / math.max(n, 3)) + thick * 0.9
		for _, wl in ipairs(walls) do
			local pos = Vector3.new(center.X, wl.foot, center.Z) + wl.out * r
			local cf = CFrame.lookAt(pos, pos + wl.out)
			wl.base.Size = Vector3.new(w, 0.3, thick + 0.4)
			wl.base.CFrame = cf * CFrame.new(0, 0.65, 0)
			wl.body.Size = Vector3.new(w, wl.h * 0.85, thick)
			wl.body.CFrame = cf * CFrame.new(0, 0.5 + wl.h * 0.45, 0)
			for _, b in ipairs(wl.blades) do
				local flick = 0.9 + 0.12 * math.sin(clock * 9 + b.seed)
				local bh = b.h * flick
				b.part.Size = Vector3.new(b.part.Size.X, bh, 0.05)
				b.part.CFrame = cf * CFrame.new(b.x * w * 0.95, 0.5 + bh / 2, if b.hot then -0.1 else 0)
			end
		end
	end
	place(r0)
	local done = false
	rings[key(data)] = function()
		done = true
	end
	Kit.every(function(dt, t)
		if done or t > duration + adv + 2 then
			return false
		end
		clock += dt
		local k = math.clamp(t / adv, 0, 1)
		place(r0 + (r1 - r0) * (1 - (1 - k) ^ 2))
		if k >= 1 and not walls.scorched then
			walls.scorched = true
			Kit.groundMark("magma", center, Vector3.yAxis, r1 * 2.3, { el = el, coolTime = duration })
		end
		return true
	end)
	rings[key(data) .. ":walls"] = function()
		for _, wl in ipairs(walls) do
			for _, e in ipairs(wl.fx) do
				e.Enabled = false
			end
			for _, b in ipairs(wl.blades) do
				Kit.fade(b.part, 0.2, { thin = "Y" })
			end
			Common.cleanup(wl.body, 1)
			Kit.fade(wl.base, 0.3)
		end
	end
	task.delay(duration + adv + 2, function() -- safety: no crash came
		local f = rings[key(data) .. ":walls"]
		if f then
			rings[key(data) .. ":walls"] = nil
			f()
		end
	end)
end

function FireFortress.shove(data)
	local el = Common.element(data.spell)
	FR.overlay(data.victim, el.Primary:Lerp(el.Secondary, 0.25))
end

function FireFortress.crash(data)
	local el = Common.element(data.spell)
	local stop = rings[key(data)]
	rings[key(data)] = nil
	if stop then
		stop()
	end
	local walls = rings[key(data) .. ":walls"]
	rings[key(data) .. ":walls"] = nil
	if walls then
		walls()
	end
	local center: Vector3 = data.center
	local r: number = data.r or 10
	local reach: number = data.reach or 8
	local budget = Kit.budget.new(center, Kit.isMine(data.caster))
	for i, out in ipairs(data.outs or {}) do
		local foot = (data.feet and data.feet[i]) or center.Y
		local at = Vector3.new(center.X, foot + 0.5, center.Z) + out * (r + reach * 0.4)
		local _, att = Common.anchor(CFrame.lookAt(at, at + out + Vector3.new(0, 0.35, 0)), 2)
		Kit.flipBurst(
			att,
			"FireBurstHD",
			if budget.lod >= 1 then 6 else 3,
			FR.burst({
				Color = Common.seq(el.Core, el.Secondary, el.Primary),
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(30, 15),
				Speed = NumberRange.new(reach * 1.8, reach * 2.6),
				Size = Common.nseq({ { 0, 3 }, { 1, 1.2 } }),
				Lifetime = NumberRange.new(0.3, 0.45),
			}),
			{ budget = budget }
		)
		if budget.lod >= 0.5 then
			Kit.flipBurst(at, "SmokeRoll", 2, FR.smoke(SOOT, { Speed = NumberRange.new(4, 8) }), { budget = budget })
		end
	end
	Arcane.ring(
		Mesh.up(center + Vector3.new(0, 0.2, 0), Vector3.yAxis),
		r,
		r + reach,
		0.3,
		el.Secondary,
		{ thick = 1.6 }
	)
	Common.shake(0.4, 0.3, center, 40)
	Common.sound("SlamImpact", center)
	Common.sound("FlameCast", center)
end

function FireFortress.crashHit(data)
	local el = Common.element(data.spell)
	for _, v in ipairs(data.victims or {}) do
		if typeof(v) == "Instance" and v:IsA("Model") then
			FR.overlay(v, el.Primary:Lerp(el.Secondary, 0.25))
		end
	end
end

function FireFortress.hit(point: Vector3, el, data)
	FR.overlay(data and data.victim, el.Primary:Lerp(el.Secondary, 0.25))
	Kit.starFlash(point, el.Secondary, 3, 2, { pop = false })
end

return FireFortress
