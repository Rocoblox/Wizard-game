-- Sky Tornado look (Epic batch 10, Wind + Sky Beam = Beam + Wind + Rain; Source "RightHand", pose "SkyBeam"). "Call
-- down a beam of wind from the sky and steer it, blowing everyone away." Server: Forms/SkyBeam. Look: the Sky Beam
-- in Wind colours; a whirlwind spinning round its foot that follows it, dust and leaves thrown off, a gust every
-- few studs of its path.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local SkyBeam = require(script.Parent.SkyBeam)
local Wind = require(script.Parent.Wind)
local WindEpic = require(script.Parent.WindEpic)

local WindSkyBeam = {}
WindSkyBeam.OwnSteps = true

type Foot = { v: any, at: Vector3, done: boolean }
local feet: { [string]: Foot } = {}
local last: { [string]: Vector3 } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

WindSkyBeam.charge = SkyBeam.charge

function WindSkyBeam.warn(data)
	SkyBeam.warn(data)
	last[key(data)] = nil
end

function WindSkyBeam.move(data)
	SkyBeam.move(data)
	local el = Common.element(data.spell)
	local p: Vector3? = data.point
	if typeof(p) ~= "Vector3" then
		return
	end
	local spot, n = WindEpic.ground(p + Vector3.new(0, 1, 0))
	local f = feet[key(data)]
	if not f then
		local lod = Kit.budget.lod(spot, Kit.isMine(data.caster))
		local foot: Foot = { v = Wind.vortex({ n = if lod >= 0.5 then 5 else 3, life = 8 }), at = spot, done = false }
		feet[key(data)] = foot
		local t0 = os.clock()
		Wind.animate(function()
			if foot.done or os.clock() - t0 > 8 then
				foot.v.stop()
				return false
			end
			foot.v.update(foot.at + Vector3.new(0, 3, 0), 3.5, 10, 6, 0)
			return true
		end)
		f = foot
	end
	local ff = f :: Foot
	ff.at = spot
	local prev = last[key(data)]
	if not prev or (Vector3.new(spot.X - prev.X, 0, spot.Z - prev.Z)).Magnitude >= 6 then
		last[key(data)] = spot
		WindEpic.burst(spot, n, el, 0.55, Kit.budget.new(spot, Kit.isMine(data.caster)))
	end
end

function WindSkyBeam.stop(data)
	SkyBeam.stop(data)
	last[key(data)] = nil
	local f = feet[key(data)]
	feet[key(data)] = nil
	if f then
		f.done = true
	end
end

WindSkyBeam.hit = WindEpic.hit

return WindSkyBeam
