--!nocheck
-- Builds Workspace.Arena (deletes the old one first). Run from Studio's command bar in Edit mode:
--   local t = game.ServerScriptService.Server.ArenaBuild:Clone(); print(require(t.Build)()); t:Destroy()
-- (cloning makes Studio load the newest code instead of a cached copy)

local Lib = require(script.Parent.Lib)
local Ground = require(script.Parent.Ground)
local Plaza = require(script.Parent.Plaza)
local Stairs = require(script.Parent.Stairs)
local Props = require(script.Parent.Props)

return function()
	local t0 = os.clock()
	Lib.reseed(20261212)
	local old = workspace:FindFirstChild("Arena")
	if old then
		old:Destroy()
	end
	local arena = Instance.new("Model")
	arena.Name = "Arena"
	arena:SetAttribute("Origin", Lib.ORIGIN)
	arena:SetAttribute("Phase", "Art pass v1")
	arena.Parent = workspace

	Ground.build(arena)
	task.wait()
	Plaza.build(arena)
	Stairs.build(arena)
	task.wait()
	Props.build(arena)

	local parts = 0
	for _, d in arena:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	local counts = {}
	for _, c in arena:GetChildren() do
		local k = 0
		for _, d in c:GetDescendants() do
			if d:IsA("BasePart") then
				k += 1
			end
		end
		table.insert(counts, c.Name .. " " .. k)
	end
	return string.format("Arena built in %.1fs: %d parts (%s)", os.clock() - t0, parts, table.concat(counts, ", "))
end
