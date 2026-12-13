-- Edit-mode filmstrip of a Legendary clip (Studio doesn't solve joints in Edit mode, so the poses are computed with
-- LegendAnim's own forward kinematics and copied onto anchored, joint-free body copies, one per sampled time, in a
-- row). Run from execute_luau / the command bar in Edit mode; delete workspace._LegendPreview afterwards.
-- Args via globals: _G.LP_TIMES = { ... } (seconds), _G.LP_SPACING (studs, default 9),
-- _G.LP_SPELL = "Seraph" (default) or "Reaper".
local cl = game.StarterPlayer.StarterPlayerScripts.Client
-- fresh copies (Studio caches a required module until the session ends, so edits wouldn't show)
local LegendAnim = require(cl.LegendAnim:Clone())
local LegendClips = require(cl.LegendClips:Clone())
local Config = require(game.ReplicatedStorage.Shared.Config:Clone())

local which = _G.LP_SPELL or "Seraph"
local s = if which == "Reaper" then Config.Spells.List.ReapersHarvest else Config.Spells.List.SeraphsVerdict
local clip = LegendClips[which].build(s)
local Seraph = LegendClips.Seraph
local Reaper = LegendClips.Reaper

local old = workspace:FindFirstChild("_LegendPreview")
if old then
	old:Destroy()
end
local f = Instance.new("Folder")
f.Name = "_LegendPreview"
f.Parent = workspace

local desc = Instance.new("HumanoidDescription")
desc.HeadColor = Color3.fromRGB(234, 184, 146)
desc.TorsoColor = Color3.fromRGB(40, 40, 48)
desc.LeftArmColor = Color3.fromRGB(234, 184, 146)
desc.RightArmColor = Color3.fromRGB(234, 184, 146)
desc.LeftLegColor = Color3.fromRGB(30, 30, 36)
desc.RightLegColor = Color3.fromRGB(30, 30, 36)
local rig = game.Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
rig.Name = "FKRig"
rig.Parent = f
rig.HumanoidRootPart.Anchored = true
local hrpY = 403

local floor = Instance.new("Part")
floor.Anchored = true
floor.Size = Vector3.new(400, 1, 60)
floor.CFrame = CFrame.new(150, 399.3, 600)
floor.Color = Color3.fromRGB(60, 62, 70)
floor.Parent = f

local meshes = game.ReplicatedStorage.Assets.VfxMeshes
local SWORD = {
	{ "SeraphBlade", Vector3.new(0, 2.3063, 0), Color3.fromRGB(58, 56, 62), Enum.Material.Metal },
	{ "SeraphBladeEdge", Vector3.new(0, 3.75, 0), Color3.fromRGB(255, 236, 180), Enum.Material.Neon },
	{ "SeraphGuard", Vector3.new(0.0032, 1.0465, 0), Color3.fromRGB(255, 196, 70), Enum.Material.Neon },
}
-- VfxKitReaper.json "groups.Scythe" (origin = the right hand's grip)
local SCYTHE = {
	{ "ReaperShaft", Vector3.new(0, 1.2168, 0.1141), Color3.fromRGB(28, 26, 30), Enum.Material.Metal },
	{ "ReaperBlade", Vector3.new(0, 5.4685, -2.5), Color3.fromRGB(40, 36, 40), Enum.Material.Metal },
	{ "ReaperEdge", Vector3.new(0, 4.9965, -2.5679), Color3.fromRGB(255, 90, 30), Enum.Material.Neon },
	{ "ReaperVeins", Vector3.new(0.0126, 1.4295, 0.0038), Color3.fromRGB(255, 70, 20), Enum.Material.Neon },
}

local times = _G.LP_TIMES or { 0.3, 0.77, 1.0, 1.4, 1.9, 2.79, 2.99, 3.07, 3.6, 4.4 }
local spacing = _G.LP_SPACING or 9
for i, t in ipairs(times) do
	local x = -(i - 1) * spacing -- left to right as seen from the front (the bodies face -Z)
	rig:PivotTo(CFrame.new(x, hrpY, 600))
	local frames, ch = LegendAnim.pose(rig, clip, t, 1)
	local copy = rig:Clone()
	copy.Name = string.format("t=%.2f", t)
	for _, d in ipairs(copy:GetDescendants()) do
		if d:IsA("Motor6D") or d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		end
	end
	local hum = copy:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	for _, p in ipairs(copy:GetChildren()) do
		if p:IsA("BasePart") then
			p.Anchored = true
			if frames[p.Name] then
				p.CFrame = frames[p.Name]
			end
		end
	end
	copy.Parent = f
	local hand = frames.RightHand
	if hand then
		local reaper = which == "Reaper"
		local sword = if reaper then Reaper.scytheFrame(hand, ch("grip"), ch("turn")) else Seraph.swordFrame(hand, ch("grip"))
		local scale = if reaper then Reaper.SCALE else Seraph.SWORD_SCALE
		for _, d in ipairs(if reaper then SCYTHE else SWORD) do
			local tpl = meshes:FindFirstChild(d[1])
			if tpl then
				local p = tpl:Clone()
				p.Size *= scale
				p.CFrame = sword * CFrame.new(d[2] * scale)
				p.Color = d[3]
				p.Material = d[4]
				p.Anchored = true
				p.Parent = copy
			end
		end
	end
	local lbl = Instance.new("Part")
	lbl.Anchored = true
	lbl.Size = Vector3.new(4, 0.2, 1.2)
	lbl.CFrame = CFrame.new(x, 399.9, 604)
	lbl.Color = Color3.fromRGB(20, 20, 20)
	lbl.Parent = f
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Top
	g.Parent = lbl
	local tl = Instance.new("TextLabel")
	tl.Size = UDim2.fromScale(1, 1)
	tl.BackgroundTransparency = 1
	tl.TextScaled = true
	tl.TextColor3 = Color3.new(1, 1, 1)
	tl.Text = string.format("%.2f", t)
	tl.Parent = g
end
rig:PivotTo(CFrame.new(0, hrpY, 900)) -- out of the way
return "ok " .. #times
