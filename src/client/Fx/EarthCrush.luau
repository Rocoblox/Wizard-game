-- Earth Crush look (Epic batch 7, Earth + Crush; Source "BothHands", pose "Crush"). "Pull everyone nearby in, then
-- slam the ground and throw them all into the air." Server: Forms/Crush. Look: the Crush in Earth colours; pulled
-- bodies drag dust and grit; the slam adds a big rock burst and a ring of stone spikes.

local Common = require(script.Parent.Common)
local Crush = require(script.Parent.Crush)
local EarthEpic = require(script.Parent.EarthEpic)
local Kit = require(script.Parent.Kit)

local EarthCrush = {}
EarthCrush.OwnSteps = true

EarthCrush.charge = Crush.charge

function EarthCrush.pull(data)
	Crush.pull(data)
	local el = Common.element(data.spell)
	if type(data.victims) == "table" then
		for _, v in ipairs(data.victims) do
			EarthEpic.onBody(v, (data.time or 0.45) + 0.3, el, 0.8)
		end
	end
end

function EarthCrush.slam(data)
	Crush.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	EarthEpic.burst(point, n, el, 1.5, budget)
	EarthEpic.spikes(point, n, Vector3.zAxis, 6, 1.2, el, budget, 1.1)
	EarthEpic.flash(data.victims, el)
end

EarthCrush.hit = EarthEpic.hit

return EarthCrush
