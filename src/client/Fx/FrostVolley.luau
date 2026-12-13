-- Icicle Rain look (Epic batch 4, Frost + Volley = Frost + Rain + Strike; Source "RightHand", pose "Volley"). "Throw
-- a fan of icicles into the air that rain down on the spot you aim at." Server: Forms/Lob with Volley. Look: the
-- Volley's darts and arcs in frost colours; each landing adds a small ice burst and a frost mark.

local Common = require(script.Parent.Common)
local FrostEpic = require(script.Parent.FrostEpic)
local Kit = require(script.Parent.Kit)
local Volley = require(script.Parent.Volley)

local FrostVolley = {}
FrostVolley.OwnSteps = true

FrostVolley.charge = Volley.charge
FrostVolley.lob = Volley.lob

function FrostVolley.land(data)
	Volley.land(data)
	if data.outcome == "blocked" then
		return
	end
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	FrostEpic.burst(point, data.normal or Vector3.yAxis, el, 0.55, Kit.budget.new(point, Kit.isMine(data.caster)))
	FrostEpic.flash(data.victims, el)
end

FrostVolley.hit = FrostEpic.hit

return FrostVolley
