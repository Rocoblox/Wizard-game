-- The Pull status look (Rare effect "Pull": dragged toward a point; Wizard Combo Spells §2, Reactions only). Server:
-- StatusService.pull sets "PullPoint" / "PullUntil" on the body and sends SpellFx "Status" { effect = "Pull" }
-- (Fx/ElementFx.luau calls Pull.apply). Used by Magnet and Hurricane; Techniques that pull can reuse it.
--
-- Neutral on purpose (every pulling spell adds its own flavour on top: Magnet's field lines, Hurricane's spray):
--   * thin pale flow lines streaming off the body toward the point it is dragged to (it reads as being sucked in),
--   * the feet skidding: grey dust kicked up behind them every moment it moves, dragged grit,
--   * a short pale streak behind the body at the first tug.
-- Refreshed, never stacked: a new pull on the same body only moves the end time. No hit overlay (it isn't a hit).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Wind = require(script.Parent.Wind)

local Pull = {}

local LINE = Color3.fromRGB(215, 228, 236) -- pale air
local active: { [Model]: { untilT: number } } = setmetatable({}, { __mode = "k" }) :: any

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.zero
end

function Pull.apply(victim: Model, time: number)
	local root = victim:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or time <= 0 then
		return
	end
	local state = active[victim]
	if state then
		state.untilT = math.max(state.untilT, os.clock() + time)
		return
	end
	state = { untilT = os.clock() + time }
	active[victim] = state
	local lod = Kit.budget.lod(root.Position, Kit.isMine(nil, victim))

	-- the flow lines: an attachment on the body turned toward the pull point each frame, emitting thin streaks
	local att = Instance.new("Attachment")
	att.Parent = root
	local lines = Common.emitter(att, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 5 }, { 1, 3 } }),
		Color = ColorSequence.new(LINE),
		LightEmission = 0.6,
		LightInfluence = 0.2,
		Size = Common.nseq({ { 0, 0.05 }, { 1, 0.01 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.35 }, { 1, 1 } }),
		Speed = NumberRange.new(16, 26),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(14, 30),
		Shape = Enum.ParticleEmitterShape.Box,
		Lifetime = NumberRange.new(0.18, 0.28),
		Rate = 26 * lod,
	})
	local function pointOf(): Vector3?
		local p = victim:GetAttribute("PullPoint")
		return if typeof(p) == "Vector3" then p else nil
	end

	-- the first tug: a short pale streak behind the body
	local p0 = pointOf()
	if p0 then
		local d = flat(p0 - root.Position)
		if d ~= Vector3.zero then
			Kit.sparks(root.Position, 8, {
				color = LINE,
				dir = d,
				spread = 15,
				speed = { 30, 50 },
				life = { 0.1, 0.18 },
				size = 0.1,
				lod = lod,
			})
		end
	end

	local nextDust = 0
	local last = root.Position
	Kit.every(function(dt, t)
		if not root.Parent or os.clock() > state.untilT then
			lines.Enabled = false
			active[victim] = nil
			task.delay(0.4, function()
				att:Destroy()
			end)
			return false
		end
		local p = pointOf()
		if p then
			local d = flat(p - root.Position)
			if d ~= Vector3.zero then
				att.WorldCFrame = CFrame.lookAt(root.Position, root.Position + d)
			end
		end
		-- the feet skid: dust kicked up behind them while the body is really moving
		local moved = (root.Position - last).Magnitude / math.max(dt, 1 / 240)
		last = root.Position
		if t >= nextDust and moved > 4 and lod > 0.3 then
			nextDust = t + 0.14
			local feet = root.Position - Vector3.new(0, 2.8, 0)
			Wind.dust(feet, 1, Wind.dustColor(feet), {
				Size = Common.nseq({ { 0, 1 }, { 1, 2.6 } }),
				Speed = NumberRange.new(2, 4),
				Lifetime = NumberRange.new(0.4, 0.6),
				Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.55 }, { 1, 1 } }),
			}, { lod = lod })
		end
		return true
	end)
end

return Pull
