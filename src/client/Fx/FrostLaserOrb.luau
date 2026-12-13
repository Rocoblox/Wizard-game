-- Spinning Ice Orb look (Epic batch 5, Frost + Laser Orb = Beam + Frost + Orb; Source "RightHand", pose
-- "LaserOrb"). "Send out a spinning ball of ice that fires freezing beams all around it, then shatters." Server:
-- Forms/LaserOrb + option EndBlast. Look: the Laser Orb in frost colours (its crystal reads as ice), frost mist and
-- glints trailing it; each beam end throws ice chips; the end is a big ice burst.

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local FrostEpic = require(script.Parent.FrostEpic)
local Kit = require(script.Parent.Kit)
local LaserOrb = require(script.Parent.LaserOrb)

local FrostLaserOrb = {}
FrostLaserOrb.OwnSteps = true

local orbs: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

FrostLaserOrb.charge = LaserOrb.charge

function FrostLaserOrb.launch(data)
	LaserOrb.launch(data)
	local from: Vector3 = data.from
	local park: Vector3 = data.park
	local travel: number = math.max(data.travel or 0.1, 0.05)
	local life: number = travel + (data.duration or 4) + 1
	local lod = Kit.budget.lod(park, Kit.isMine(data.caster))
	local holder = Common.part({ Size = Vector3.one * 1.5, Transparency = 1, CFrame = CFrame.new(from) })
	local fx = {
		Common.emitter(
			holder,
			Frost.mist({
				Rate = 14 * lod + 4,
				Speed = NumberRange.new(0.2, 0.8),
				Acceleration = Vector3.new(0, -1.5, 0),
				Size = Common.nseq({ { 0, 1 }, { 1, 2.6 } }),
				Lifetime = NumberRange.new(0.6, 0.9),
			})
		),
		Common.emitter(holder, Frost.glitterProps({ Rate = 14 * lod + 4 })),
	}
	local done = false
	local function stop()
		if done then
			return
		end
		done = true
		for _, e in ipairs(fx) do
			e.Enabled = false
		end
		Common.cleanup(holder, 1.2)
	end
	orbs[key(data)] = stop
	Kit.every(function(_dt, t)
		if done or t > life then
			stop()
			return false
		end
		holder.CFrame = CFrame.new(from:Lerp(park, math.clamp(t / travel, 0, 1)))
		return true
	end)
end

function FrostLaserOrb.pulse(data)
	LaserOrb.pulse(data)
	local el = Common.element(data.spell)
	for _, stop in ipairs(data.ends or {}) do
		local _, att = Common.anchor(CFrame.lookAt(stop, data.park), 1.2)
		Frost.chips(att, 4)
	end
	FrostEpic.flash(data.victims, el)
end

function FrostLaserOrb.fade(data)
	LaserOrb.fade(data)
	local stop = orbs[key(data)]
	orbs[key(data)] = nil
	if stop then
		stop()
	end
	if data.blast then
		local el = Common.element(data.spell)
		local park: Vector3 = data.park
		local feet, n = Frost.groundUnder(park)
		FrostEpic.burst(feet, n, el, data.blast / 6, Kit.budget.new(feet, Kit.isMine(data.caster)))
		FrostEpic.flash(data.victims, el)
	end
end

FrostLaserOrb.hit = FrostEpic.hit

return FrostLaserOrb
