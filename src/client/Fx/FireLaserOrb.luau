-- Spinning Fire Orb look (Epic batch 4, Fire + Laser Orb = Beam + Fire + Orb; Source "RightHand", pose "LaserOrb").
-- "Send out a spinning ball of fire that sprays jets of flame all around it, then bursts." Server: Forms/LaserOrb
-- (floats out, hangs and fires Beams short beams every Every s, turning) + option EndBlast (it bursts at the end).
-- Look: the Laser Orb in fire colours, wrapped in a rolling ball of flame; each pulse the beams are thick jets of
-- fire spraying out to their ends; the end is the Blazing Charge fire slam where the orb hangs.

local Common = require(script.Parent.Common)
local FireEpic = require(script.Parent.FireEpic)
local FireRam = require(script.Parent.FireRam)
local Flame = require(script.Parent.Flame)
local FR = require(script.Parent.FireReactions)
local Kit = require(script.Parent.Kit)
local LaserOrb = require(script.Parent.LaserOrb)

local FireLaserOrb = {}
FireLaserOrb.OwnSteps = true

local balls: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

local function hot(el)
	return Common.seq(el.Core, el.Secondary, el.Primary)
end

FireLaserOrb.charge = LaserOrb.charge

function FireLaserOrb.launch(data)
	LaserOrb.launch(data)
	local el = Common.element(data.spell)
	local from: Vector3 = data.from
	local park: Vector3 = data.park
	local travel: number = math.max(data.travel or 0.1, 0.05)
	local life: number = travel + (data.duration or 4) + 1
	local lod = Kit.budget.lod(park, Kit.isMine(data.caster))
	local ball = Common.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 1.6, Transparency = 1 })
	ball.CFrame = CFrame.new(from)
	local fx = {
		Common.emitter(
			ball,
			Flame.fire({
				Color = hot(el),
				Shape = Enum.ParticleEmitterShape.Sphere,
				Rate = 30 * lod + 10,
				Speed = NumberRange.new(0.3, 1),
				Acceleration = Vector3.new(0, 3, 0),
				Size = Common.nseq({ { 0, 1.7 }, { 1, 0.4 } }),
				Transparency = Common.nseq({ { 0, 0.25 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.18, 0.28),
				LightEmission = 0.6,
			})
		),
		Common.emitter(ball, FR.embers(el, { Rate = 10 * lod, Speed = NumberRange.new(2, 6) })),
	}
	local light = Instance.new("PointLight")
	light.Color = el.Light
	light.Range = 14
	light.Brightness = 2
	light.Parent = ball
	local done = false
	local function stop()
		if done then
			return
		end
		done = true
		for _, e in ipairs(fx) do
			e.Enabled = false
		end
		light.Enabled = false
		Common.cleanup(ball, 0.8)
	end
	balls[key(data)] = stop
	Kit.every(function(_dt, t)
		if done or t > life then
			stop()
			return false
		end
		local k = math.clamp(t / travel, 0, 1)
		ball.CFrame = CFrame.new(from:Lerp(park, k)) * CFrame.Angles(0, t * 6, 0)
		return true
	end)
end

-- each beam is also a jet of fire spraying out to its end
function FireLaserOrb.pulse(data)
	LaserOrb.pulse(data)
	local el = Common.element(data.spell)
	local park: Vector3 = data.park
	local lod = Kit.budget.lod(park, Kit.isMine(data.caster))
	for _, stop in ipairs(data.ends or {}) do
		local d = stop - park
		local len = d.Magnitude
		if len > 0.5 then
			local _, att = Common.anchor(CFrame.lookAt(park, stop), 1)
			Common.burst(
				att,
				math.floor(6 * lod + 4),
				Flame.fire({
					Color = hot(el),
					Rate = 0,
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(4, 4),
					Speed = NumberRange.new(len / 0.32, len / 0.26),
					Drag = 2,
					Size = Common.nseq({ { 0, 0.9 }, { 0.5, 1.9 }, { 1, 1 } }),
					Transparency = Common.nseq({ { 0, 0.2 }, { 0.8, 0.5 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.26, 0.32),
					LightEmission = 0.6,
				})
			)
		end
	end
	FireEpic.flash(data.victims, el)
	Common.sound("FlameCast", park)
end

function FireLaserOrb.fade(data)
	LaserOrb.fade(data)
	local stop = balls[key(data)]
	balls[key(data)] = nil
	if stop then
		stop()
	end
	if data.blast then
		local park: Vector3 = data.park
		local feet, n = FR.ground(park, 8)
		FireRam.slam({
			caster = data.caster,
			spell = data.spell,
			seq = data.seq,
			point = feet,
			normal = n,
			radius = data.blast,
			victims = data.victims,
		})
	end
end

FireLaserOrb.hit = FireEpic.hit

return FireLaserOrb
