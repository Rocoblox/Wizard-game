-- The Dazzle look on a body (Flash, owner 2026-12-10; server StatusService "Dazzle", SpellFx "Status"). What OTHER
-- screens see on a dazzled wizard: a small, sharp glint at the eyes (a 4-point star that flares and turns, with a
-- soft warm glow behind it) right when the light hits, then a faint shimmer at the eyes until the dazzle wears off.
-- Small on purpose: the big effect is on the victim's own screen (client/ShadowVision.luau, the white-out), so the
-- victim's own screen skips this. A new Dazzle on a dazzled body restarts the glint instead of adding a second one.
-- ElementFx.status hands "Dazzle" here.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)

local Dazzle = {}

local active: { [Model]: { until_: number, t0: number } } = setmetatable({}, { __mode = "k" }) :: any

local function glintImage(parent: Instance, tex: string, color: Color3): ImageLabel
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.Position = UDim2.fromScale(0.5, 0.5)
	img.Size = UDim2.fromScale(1, 1)
	img.Image = tex
	img.ImageColor3 = color
	img.ImageTransparency = 1
	img.Parent = parent
	return img
end

function Dazzle.apply(victim: Model, time: number)
	if Players.LocalPlayer and victim == Players.LocalPlayer.Character then
		return -- your own screen shows the white-out instead (ShadowVision)
	end
	local head = victim:FindFirstChild("Head") :: BasePart?
	if not head or time <= 0 then
		return
	end
	local now = os.clock()
	local st = active[victim]
	if st then -- already dazzled: the same glint flares again and lasts longer
		st.t0 = now
		st.until_ = now + time
		return
	end
	st = { until_ = now + time, t0 = now }
	active[victim] = st
	local el = Common.Config.Spells.Elements.Light
	local warm = (el and el.Core) or Color3.fromRGB(255, 244, 210)

	local att = Instance.new("Attachment")
	att.Name = "DazzleGlint"
	att.Position = Vector3.new(0, 0.12, -0.55) -- in front of the eyes
	att.Parent = head
	local bb = Instance.new("BillboardGui")
	bb.Adornee = att
	bb.Size = UDim2.fromScale(2.4, 2.4) -- studs
	bb.LightInfluence = 0
	bb.Brightness = 3
	bb.AlwaysOnTop = false
	bb.MaxDistance = 220
	bb.Parent = att
	local glow = glintImage(bb, Common.Tex.GlowSoft or Common.Tex.Glow, warm)
	local star = glintImage(bb, Common.Tex.StarFlash4 or Common.Tex.Spark4 or Common.Tex.Sparkle, Color3.new(1, 1, 1))
	local light = Common.light(att, warm, 8, 0, nil)

	local conn: RBXScriptConnection? = nil
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock()
		if not att.Parent or t >= st.until_ then
			if conn then
				conn:Disconnect()
			end
			att:Destroy()
			if active[victim] == st then
				active[victim] = nil
			end
			return
		end
		local age = t - st.t0
		-- the flare: full at once, gone in ~0.45 s
		local flare = math.clamp(1 - age / 0.45, 0, 1) ^ 2
		-- then a faint shimmer at the eyes for the rest of the dazzle, fading out over the last 0.3 s
		local tail = math.clamp((st.until_ - t) / 0.3, 0, 1)
		local shimmer = 0.22 * tail * (0.6 + 0.4 * math.sin(t * 23) * math.sin(t * 9.1))
		local k = math.max(flare, shimmer)
		local s = 1.1 + 1.6 * flare + 0.25 * shimmer
		bb.Size = UDim2.fromScale(s, s)
		star.Rotation = age * 60
		star.ImageTransparency = 1 - k
		glow.ImageTransparency = 1 - 0.7 * k
		light.Brightness = 3 * flare + 0.4 * shimmer
	end)
end

return Dazzle
