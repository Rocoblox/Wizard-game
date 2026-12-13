-- Spinning Rock Orb look (Epic batch 7, Earth + Laser Orb; Source "RightHand", pose "LaserOrb"). "Throw a floating
-- rock orb that fires short beams around it, then bursts." Server: Forms/LaserOrb + option EndBlast. Look: the
-- Laser Orb in Earth colours inside a tumbling boulder shedding grit; rock chips where the beams end; a big rock
-- burst at the end.

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local EarthEpic = require(script.Parent.EarthEpic)
local Kit = require(script.Parent.Kit)
local LaserOrb = require(script.Parent.LaserOrb)
local Mesh = require(script.Parent.Mesh)

local EarthLaserOrb = {}
EarthLaserOrb.OwnSteps = true

local orbs: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

EarthLaserOrb.charge = LaserOrb.charge

function EarthLaserOrb.launch(data)
	LaserOrb.launch(data)
	local from: Vector3 = data.from
	local park: Vector3 = data.park
	local travel: number = math.max(data.travel or 0.1, 0.05)
	local life: number = travel + (data.duration or 4) + 1
	local lod = Kit.budget.lod(park, Kit.isMine(data.caster))
	local mat, col = Earth.rockLook(nil)
	local rock = Mesh.clone(
		"Boulder",
		{ Size = Vector3.one * 2.2, Material = mat, Color = col, CFrame = CFrame.new(from) }
	) or Common.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2.2, Material = mat, Color = col })
	rock.CastShadow = true
	local grit = Common.emitter(rock, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(Earth.SOIL, Earth.ROCK),
		LightEmission = 0,
		LightInfluence = 1,
		Size = Common.nseq({ { 0, 0.3 }, { 1, 0.2 } }),
		Speed = NumberRange.new(0.5, 2),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -40, 0),
		Lifetime = NumberRange.new(0.5, 0.8),
		Rate = 14 * lod + 4,
	})
	local done = false
	local function stop()
		if done then
			return
		end
		done = true
		grit.Enabled = false
		Common.tween(rock, 0.2, { Transparency = 1 })
		Common.cleanup(rock, 0.4)
	end
	orbs[key(data)] = stop
	local rot = CFrame.identity
	Kit.every(function(dt, t)
		if done or t > life then
			stop()
			return false
		end
		rot *= CFrame.Angles(dt * 1.3, dt * 2.1, dt * 0.7)
		rock.CFrame = CFrame.new(from:Lerp(park, math.clamp(t / travel, 0, 1))) * rot
		return true
	end)
end

function EarthLaserOrb.pulse(data)
	LaserOrb.pulse(data)
	local el = Common.element(data.spell)
	local budget = Kit.budget.new(data.park, Kit.isMine(data.caster))
	for _, stop in ipairs(data.ends or {}) do
		Earth.debris(
			stop,
			Vector3.yAxis,
			1,
			{ budget = budget, size = { 0.3, 0.5 }, up = { 6, 10 }, speed = { 3, 6 }, rest = 0.4 }
		)
	end
	EarthEpic.flash(data.victims, el)
end

function EarthLaserOrb.fade(data)
	LaserOrb.fade(data)
	local stop = orbs[key(data)]
	orbs[key(data)] = nil
	if stop then
		stop()
	end
	if data.blast then
		local el = Common.element(data.spell)
		local park: Vector3 = data.park
		local g = Earth.ground(park, 20)
		local feet: Vector3 = if g then g.position else park - Vector3.new(0, 3, 0)
		local budget = Kit.budget.new(feet, Kit.isMine(data.caster))
		EarthEpic.burst(feet, Vector3.yAxis, el, data.blast / 6, budget)
		EarthEpic.spikes(feet, Vector3.yAxis, Vector3.zAxis, 4, 1.1, el, budget, 1)
		EarthEpic.flash(data.victims, el)
	end
end

EarthLaserOrb.hit = EarthEpic.hit

return EarthLaserOrb
