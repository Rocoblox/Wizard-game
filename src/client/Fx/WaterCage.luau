-- Water Cage look (Epic batch 9, Water + Cage). "Walls of water crash down from the sky around your target and trap
-- them." Server: Forms/Cage + Chill (Soaked again every second inside). Look: the Cage in Water colours; splashes
-- under the walls as they land, fountains at the corners, a puddle inside.

local Cage = require(script.Parent.Cage)
local Common = require(script.Parent.Common)
local WaterEpic = require(script.Parent.WaterEpic)
local Kit = require(script.Parent.Kit)

local WaterCage = {}
WaterCage.OwnSteps = true

local cages: { [string]: { CFrame: CFrame, half: number } } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

WaterCage.charge = Cage.charge

function WaterCage.cast(data)
	Cage.cast(data)
	local el = Common.element(data.spell)
	local base: CFrame = data.base
	local half: number = data.half
	local landAt = (data.warning or 0.8) + (data.fall or 0.3)
	local duration: number = data.duration or 3
	cages[key(data)] = { CFrame = base, half = half }
	task.delay(landAt, function()
		local budget = Kit.budget.new(base.Position, Kit.isMine(data.caster))
		for k = 0, 3 do
			local turn = base * CFrame.Angles(0, k * math.pi / 2, 0)
			local mid = (turn * CFrame.new(0, 0, -half)).Position
			local corner = (turn * CFrame.new(half, 0, -half)).Position
			WaterEpic.burst(mid, base.UpVector, el, 0.7, budget)
			WaterEpic.spikes(corner, base.UpVector, (corner - base.Position).Unit, 2, 1.3, el, budget, duration)
		end
		WaterEpic.patch(base.Position, el, { Radius = half, Duration = duration })
		Common.shake(0.4, 0.3, base.Position, 60)
	end)
end

function WaterCage.crash(data)
	Cage.crash(data)
	local c = cages[key(data)]
	cages[key(data)] = nil
	local el = Common.element(data.spell)
	if c then
		local budget = Kit.budget.new(c.CFrame.Position, Kit.isMine(data.caster))
		for k = 0, 3 do
			local turn = c.CFrame * CFrame.Angles(0, k * math.pi / 2, 0)
			WaterEpic.burst((turn * CFrame.new(0, 0, -c.half - 2)).Position, c.CFrame.UpVector, el, 0.8, budget)
		end
	end
	WaterEpic.flash(data.victims, el)
end

WaterCage.hit = WaterEpic.hit

return WaterCage
