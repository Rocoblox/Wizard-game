-- Spinning Water Orb look (Epic batch 8, Water + Laser Orb; Source "RightHand", pose "LaserOrb"). "Throw a floating
-- water orb that sprays jets of water around it, then bursts in a splash." Server: Forms/LaserOrb + option
-- EndBlast. Look: the Laser Orb in Water colours inside a wobbling ball of clear water dripping drops; splashes
-- where the jets end; a big splash at the end.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local LaserOrb = require(script.Parent.LaserOrb)
local Water = require(script.Parent.Water)
local WaterEpic = require(script.Parent.WaterEpic)

local WaterLaserOrb = {}
WaterLaserOrb.OwnSteps = true

local orbs: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

WaterLaserOrb.charge = LaserOrb.charge

function WaterLaserOrb.launch(data)
	LaserOrb.launch(data)
	local el = Common.element(data.spell)
	local c = Water.colors(el)
	local from: Vector3 = data.from
	local park: Vector3 = data.park
	local travel: number = math.max(data.travel or 0.1, 0.05)
	local life: number = travel + (data.duration or 4) + 1
	local lod = Kit.budget.lod(park, Kit.isMine(data.caster))
	local ball = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 2.6,
		CFrame = CFrame.new(from),
		Color = c.water,
		Material = Enum.Material.Glass,
		Transparency = 0.35,
	})
	local drip = Common.emitter(ball, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.3,
		Size = Common.nseq({ { 0, 0.3 }, { 1, 0.2 } }),
		Speed = NumberRange.new(0.5, 2),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -50, 0),
		Lifetime = NumberRange.new(0.5, 0.8),
		Rate = 18 * lod + 5,
	})
	local done = false
	local function stop()
		if done then
			return
		end
		done = true
		drip.Enabled = false
		Common.tween(ball, 0.2, { Transparency = 1, Size = ball.Size * 1.3 })
		Common.cleanup(ball, 0.4)
	end
	orbs[key(data)] = stop
	Kit.every(function(_dt, t)
		if done or t > life then
			stop()
			return false
		end
		local w = 1 + 0.08 * math.sin(t * 9)
		ball.Size = Vector3.new(2.6 * w, 2.6 / w, 2.6 * w)
		ball.CFrame = CFrame.new(from:Lerp(park, math.clamp(t / travel, 0, 1)))
		return true
	end)
end

function WaterLaserOrb.pulse(data)
	LaserOrb.pulse(data)
	local el = Common.element(data.spell)
	local budget = Kit.budget.new(data.park, Kit.isMine(data.caster))
	for _, stop in ipairs(data.ends or {}) do
		Water.drops(stop, 4, el, { Speed = NumberRange.new(6, 12) }, budget)
	end
	WaterEpic.flash(data.victims, el)
end

function WaterLaserOrb.fade(data)
	LaserOrb.fade(data)
	local stop = orbs[key(data)]
	orbs[key(data)] = nil
	if stop then
		stop()
	end
	if data.blast then
		local el = Common.element(data.spell)
		local feet, n = WaterEpic.ground(data.park)
		WaterEpic.burst(feet, n, el, data.blast / 6, Kit.budget.new(feet, Kit.isMine(data.caster)))
		WaterEpic.flash(data.victims, el)
	end
end

WaterLaserOrb.hit = WaterEpic.hit

return WaterLaserOrb
