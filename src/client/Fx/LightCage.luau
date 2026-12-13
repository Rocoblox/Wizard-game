-- Light Cage look (Epic batch 12, Light + Cage). Renamed from the approved EarthCage (same steps, same server Form).
-- Look: the base Technique in Light colours with Fx/LightEpic: bursts of holy light, pillars of light from the sky,
-- gold sparkles off bodies.

local Cage = require(script.Parent.Cage)
local Common = require(script.Parent.Common)
local LightEpic = require(script.Parent.LightEpic)
local Kit = require(script.Parent.Kit)

local LightCage = {}
LightCage.OwnSteps = true

local cages: { [string]: { CFrame: CFrame, half: number } } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

LightCage.charge = Cage.charge

function LightCage.cast(data)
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
			LightEpic.burst(mid, base.UpVector, el, 0.7, budget)
			LightEpic.spikes(corner, base.UpVector, (corner - base.Position).Unit, 2, 1.3, el, budget, duration)
		end
		Common.shake(0.4, 0.3, base.Position, 60)
	end)
end

function LightCage.crash(data)
	Cage.crash(data)
	local c = cages[key(data)]
	cages[key(data)] = nil
	local el = Common.element(data.spell)
	if c then
		local budget = Kit.budget.new(c.CFrame.Position, Kit.isMine(data.caster))
		for k = 0, 3 do
			local turn = c.CFrame * CFrame.Angles(0, k * math.pi / 2, 0)
			LightEpic.burst((turn * CFrame.new(0, 0, -c.half - 2)).Position, c.CFrame.UpVector, el, 0.8, budget)
		end
	end
	LightEpic.flash(data.victims, el)
end

LightCage.hit = LightEpic.hit

return LightCage
