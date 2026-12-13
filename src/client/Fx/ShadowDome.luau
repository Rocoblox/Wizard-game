-- Shadow Dome look (Epic batch 12, Shadow + Dome; shared template). "A dome of darkness forms around you and stops
-- spells for a moment. The ground inside blinds anyone on it." Server: Forms/Dome + Crater (Blind). Look: the Dome in
-- Shadow colours, darkness erupting from a torn rift at your feet, a pool of shadow, wisps off you; a burst of
-- darkness when it ends.

local Common = require(script.Parent.Common)
local Dome = require(script.Parent.Dome)
local Kit = require(script.Parent.Kit)
local ShadowEpic = require(script.Parent.ShadowEpic)

local ShadowDome = {}
ShadowDome.OwnSteps = true

local domes: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

ShadowDome.charge = Dome.charge

function ShadowDome.up(data)
	Dome.up(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local radius: number = data.radius or 7
	local time: number = data.time or 2.5
	local budget = Kit.budget.new(root.Position, Kit.isMine(char))
	local feet = ShadowEpic.ground(root.Position)
	ShadowEpic.spikes(feet, Vector3.yAxis, Vector3.zAxis, 3, radius / 5, el, budget, time)
	if spell.Crater and ShadowEpic.patch then
		ShadowEpic.patch(feet, el, spell.Crater)
	end
	local stopBody = ShadowEpic.onBody(char, time, el, radius / 3)
	local done = false
	domes[key(data)] = function()
		if done then
			return
		end
		done = true
		stopBody()
		local at = root.Position
		local f, n = ShadowEpic.ground(at)
		ShadowEpic.burst(f, n, el, radius / 7, Kit.budget.new(at, Kit.isMine(char)))
	end
end

local function finish(data)
	local stop = domes[key(data)]
	domes[key(data)] = nil
	if stop then
		stop()
	end
end

function ShadowDome.stop(data)
	Dome.stop(data)
	finish(data)
end

function ShadowDome.down(data)
	Dome.down(data)
	finish(data)
end

ShadowDome.hit = ShadowEpic.hit

return ShadowDome
