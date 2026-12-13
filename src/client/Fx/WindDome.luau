-- Wind Dome look (Epic batch 10, Wind + Dome; Source "Chest", pose "Dome"). "A spinning dome of wind forms around you
-- and stops spells for a moment." Server: Forms/Dome. Look: the Dome in Wind colours with wind ribbons whirling
-- round its shell and dust swept round its foot; it ends in a gust.

local Common = require(script.Parent.Common)
local Dome = require(script.Parent.Dome)
local Kit = require(script.Parent.Kit)
local WindEpic = require(script.Parent.WindEpic)

local WindDome = {}
WindDome.OwnSteps = true

local domes: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

WindDome.charge = Dome.charge

function WindDome.up(data)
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
	local feet = WindEpic.ground(root.Position)
	local stopWhirl = WindEpic.whirl(feet, radius, radius * 1.6, time, el, budget)
	local stopBody = WindEpic.onBody(char, time, el, radius / 3)
	local done = false
	domes[key(data)] = function()
		if done then
			return
		end
		done = true
		stopWhirl()
		stopBody()
		local at = root.Position
		WindEpic.burst(WindEpic.ground(at), Vector3.yAxis, el, radius / 7, Kit.budget.new(at, Kit.isMine(char)))
	end
end

local function finish(data)
	local stop = domes[key(data)]
	domes[key(data)] = nil
	if stop then
		stop()
	end
end

function WindDome.stop(data)
	Dome.stop(data)
	finish(data)
end

function WindDome.down(data)
	Dome.down(data)
	finish(data)
end

WindDome.hit = WindEpic.hit

return WindDome
