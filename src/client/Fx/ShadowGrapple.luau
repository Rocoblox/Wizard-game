-- Shadow Grapple look (Epic batch 15: an old Legendary recipe slot, now an ordinary Epic, W-062). Renamed from the
-- approved WaterGrapple (same steps, same server Form), drawn with this Element's Epic kit.

local Common = require(script.Parent.Common)
local ShadowEpic = require(script.Parent.ShadowEpic)
local Grapple = require(script.Parent.Grapple)
local Kit = require(script.Parent.Kit)

local ShadowGrapple = {}
ShadowGrapple.OwnSteps = true

local pulled: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

ShadowGrapple.charge = Grapple.charge

function ShadowGrapple.cast(data)
	Grapple.cast(data)
	local el, spell = Common.element(data.spell)
	local g = spell.Grapple
	local dist = (data.anchor - data.origin).Magnitude
	pulled[key(data)] = ShadowEpic.onBody(data.caster, dist / g.HookSpeed + g.MaxPullTime + 0.2, el, 1)
end

local function endPull(data)
	local stop = pulled[key(data)]
	pulled[key(data)] = nil
	if stop then
		stop()
	end
end

function ShadowGrapple.arrive(data)
	Grapple.arrive(data)
	endPull(data)
	if data.blast then
		local el = Common.element(data.spell)
		local feet = data.point - Vector3.new(0, 3, 0)
		local budget = Kit.budget.new(feet, Kit.isMine(data.caster))
		ShadowEpic.burst(feet, Vector3.yAxis, el, data.blast / 7, budget)
		ShadowEpic.spikes(feet, Vector3.yAxis, Vector3.zAxis, 4, 1.1, el, budget, 1)
		ShadowEpic.flash(data.victims, el)
	end
end

function ShadowGrapple.release(data)
	Grapple.release(data)
	endPull(data)
end

ShadowGrapple.hit = ShadowEpic.hit

return ShadowGrapple
