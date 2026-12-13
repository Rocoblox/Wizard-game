-- Spinning Wind Orb look (Epic batch 10, Wind + Laser Orb; Source "RightHand", pose "LaserOrb"). "Throw a floating
-- whirlwind that fires blasts of wind around it, then bursts." Server: Forms/LaserOrb + EndBlast. Look: the Laser
-- Orb in Wind colours with a whirlwind spinning round it once it stops; each pulse throws a wind crescent where
-- the beams end; a big gust at the end.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local LaserOrb = require(script.Parent.LaserOrb)
local Wind = require(script.Parent.Wind)
local WindEpic = require(script.Parent.WindEpic)

local WindLaserOrb = {}
WindLaserOrb.OwnSteps = true

local orbs: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

WindLaserOrb.charge = LaserOrb.charge

function WindLaserOrb.launch(data)
	LaserOrb.launch(data)
	local el = Common.element(data.spell)
	local park: Vector3 = data.park
	local travel: number = math.max(data.travel or 0.1, 0.05)
	local duration: number = data.duration or 4
	local budget = Kit.budget.new(park, Kit.isMine(data.caster))
	local stop: (() -> ())? = nil
	local cancelled = false
	orbs[key(data)] = function()
		cancelled = true
		if stop then
			stop()
		end
	end
	task.delay(travel, function()
		if not cancelled then
			stop = WindEpic.whirl(park - Vector3.new(0, 2, 0), 3, 5, duration + 0.3, el, budget)
		end
	end)
end

function WindLaserOrb.pulse(data)
	LaserOrb.pulse(data)
	local budget = Kit.budget.new(data.park, Kit.isMine(data.caster))
	for _, stop in ipairs(data.ends or {}) do
		local d = Wind.flat(stop - data.park)
		if d.Magnitude > 0.01 then
			Wind.crescent(
				CFrame.lookAt(stop, stop + d),
				{ size = 3.5, time = 0.2, drift = d * 8, minor = true, budget = budget }
			)
		end
	end
	WindEpic.flash(data.victims)
end

function WindLaserOrb.fade(data)
	LaserOrb.fade(data)
	local stop = orbs[key(data)]
	orbs[key(data)] = nil
	if stop then
		stop()
	end
	if data.blast then
		local el = Common.element(data.spell)
		local feet, n = WindEpic.ground(data.park)
		WindEpic.burst(feet, n, el, data.blast / 6, Kit.budget.new(feet, Kit.isMine(data.caster)))
		WindEpic.flash(data.victims)
	end
end

WindLaserOrb.hit = WindEpic.hit

return WindLaserOrb
