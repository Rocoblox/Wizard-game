-- Thunder Dome look (Epic batch 11, Lightning + Dome; Source "Chest", pose "Dome"). "A crackling dome of lightning
-- forms around you and stops spells for a moment." Server: Forms/Dome. Look: the Dome in Lightning colours with
-- arcs crawling over its shell and the ground crackling at its foot; a strike when it ends.

local Common = require(script.Parent.Common)
local Dome = require(script.Parent.Dome)
local Kit = require(script.Parent.Kit)
local LightningEpic = require(script.Parent.LightningEpic)
local Shock = require(script.Parent.Shock)

local LightningDome = {}
LightningDome.OwnSteps = true

local domes: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

LightningDome.charge = Dome.charge

function LightningDome.up(data)
	Dome.up(data)
	local el = Common.element(data.spell)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local radius: number = data.radius or 7
	local time: number = data.time or 2.5
	local budget = Kit.budget.new(root.Position, Kit.isMine(char))
	LightningEpic.spikes(root.Position, Vector3.yAxis, Vector3.zAxis, 3, 1, el, budget, time)
	local done = false
	local t0 = os.clock()
	local nextArc = 0
	Shock.animate(function()
		local t = os.clock() - t0
		if done or t > time or not root.Parent then
			return false
		end
		if t >= nextArc then
			nextArc = t + (if budget.lod >= 0.5 then 0.06 else 0.14)
			local c = root.Position
			local a = c + Shock.randomUnit() * radius
			local b = c + (a - c + Shock.randomUnit() * radius * 0.6).Unit * radius
			Shock.bolt(a, b, 0.18, 0.08)
		end
		return true
	end)
	domes[key(data)] = function()
		if done then
			return
		end
		done = true
		local at = root.Position
		local feet, n = LightningEpic.ground(at)
		LightningEpic.burst(feet, n, el, radius / 7, Kit.budget.new(at, Kit.isMine(char)))
	end
end

local function finish(data)
	local stop = domes[key(data)]
	domes[key(data)] = nil
	if stop then
		stop()
	end
end

function LightningDome.stop(data)
	Dome.stop(data)
	finish(data)
end

function LightningDome.down(data)
	Dome.down(data)
	finish(data)
end

LightningDome.hit = LightningEpic.hit

return LightningDome
