-- Bouncing Fireball look (Epic batch 2, Fire + Bounce Bomb = Fire + Orb + Push; Source "RightHand", pose
-- "BounceBomb"). "Bowl a fireball that bounces along the ground, exploding on every bounce and growing bigger each
-- time." Server: Forms/BounceBomb with the option Grow (each bounce wider). Effect: Burn. Shape word: BOUNCE.
-- Charge: the Fireball charge. Throw (SpellStep "throw"): a molten fireball (Fire Mortar shell) hops along its
-- landings, spinning, trailing flame and soot, a little bigger after every bounce. Each bounce (SpellStep "bounce"):
-- a fire blast sized to that bounce's radius with a scorch mark; the last is the full Fire Mortar blast.

local Common = require(script.Parent.Common)
local FR = require(script.Parent.FireReactions)
local Fireball = require(script.Parent.Fireball)
local FireMortar = require(script.Parent.FireMortar)
local Kit = require(script.Parent.Kit)

local FireBounceBomb = {}
FireBounceBomb.OwnSteps = true

local SOOT = Color3.fromRGB(30, 24, 22)
local bombs: { [string]: { stop: () -> (), grow: (number) -> () } } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

FireBounceBomb.charge = Fireball.charge

function FireBounceBomb.throw(data)
	local el = Common.element(data.spell)
	local from: Vector3 = data.from
	local landings: { Vector3 } = data.landings or {}
	local hop: number = data.hopTime or 0.42
	local height: number = data.height or 6
	if #landings == 0 then
		return
	end
	local r = 0.8
	local shell = FireMortar.makeShell(from, el, r)
	local holder = Common.anchor(CFrame.new(from), hop * #landings + 2)
	local fire = Common.emitter(
		holder,
		FR.flame({
			Color = Common.seq(el.Core, el.Secondary, el.Primary),
			Rate = 45,
			Speed = NumberRange.new(1, 2),
			Size = Common.nseq({ { 0, 1.8 }, { 1, 0.3 } }),
			Lifetime = NumberRange.new(0.2, 0.3),
			LightEmission = 0.6,
		})
	)
	local smoke = Common.emitter(
		holder,
		FR.smoke(SOOT, {
			Rate = 14,
			Speed = NumberRange.new(0.5, 1),
			Size = Common.nseq({ { 0, 1.5 }, { 1, 3.5 } }),
			Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.8),
		})
	)
	Common.sound("FlameCast", from)
	local done = false
	local function stop()
		if done then
			return
		end
		done = true
		shell.heart:Destroy()
		fire.Enabled = false
		smoke.Enabled = false
		Common.cleanup(holder, 1)
	end
	bombs[key(data)] = {
		stop = stop,
		grow = function(i: number)
			r = 0.8 * (1 + 0.3 * i)
		end,
	}
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		local i = math.floor(t / hop) + 1
		if i > #landings then
			stop()
			return false
		end
		local a = if i == 1 then from else landings[i - 1]
		local b = landings[i]
		local k = (t - (i - 1) * hop) / hop
		local pos = a:Lerp(b, k) + Vector3.new(0, 4 * height * k * (1 - k) + r, 0)
		shell.place(CFrame.new(pos) * CFrame.Angles(t * 9, 0, 0), r)
		holder.CFrame = CFrame.new(pos)
		return true
	end)
end

function FireBounceBomb.bounce(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius or 6
	local b = bombs[key(data)]
	if data.last then
		bombs[key(data)] = nil
		if b then
			b.stop()
		end
		FireMortar.land({
			caster = data.caster,
			spell = data.spell,
			seq = data.seq,
			point = point,
			normal = normal,
			radius = r,
			victims = data.victims,
		})
		return
	end
	if b then
		b.grow(data.index or 1)
	end
	Kit.impact(point, {
		el = el,
		normal = normal,
		size = 0.6 + r * 0.06,
		sparks = 20,
		embers = 8,
		mark = "magma",
		markSize = r * 1.4,
		markOpts = { coolTime = 1.5 },
		shake = 0.25,
		sound = "SlamImpact",
	})
	if type(data.victims) == "table" then
		for _, v in ipairs(data.victims) do
			if typeof(v) == "Instance" and v:IsA("Model") then
				FR.overlay(v, el.Primary:Lerp(el.Secondary, 0.25))
			end
		end
	end
end

function FireBounceBomb.hit(point: Vector3, el, data)
	FR.overlay(data and data.victim, el.Primary:Lerp(el.Secondary, 0.25))
	Kit.starFlash(point, el.Secondary, 3, 2, { pop = false })
end

return FireBounceBomb
