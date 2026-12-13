-- Lance look (Rare Technique, Beam + Dash, cast in Arcane, Source "RightHand", pose "Lance"; Phase E wave 2).
-- "Dash forward with a beam pointed ahead" (Wizard Combo Spells §5 row 18). Server: Forms/Dash with the Lance option
-- -> Forms/Lance (the caster zips forward like any dash with a beam held Reach studs ahead; everyone the beam or the
-- body passes is hit once). Drawn from "DashCast" (Fx/Dash.luau Own -> Lance.cast).
--
-- Charge (Charge.luau OWN -> Lance.charge): the right arm drawn back at the hip, the Arcane charge forming in the
--   palm, and a faceted spear head (Blender TechLanceHead) growing out of it, pointing ahead, glinting just before.
-- Dash: a star and a flat ring at the feet, a cracked spot, dust thrown back; the beam snaps out from the right hand
--   to the spear head held Reach ahead (white core, cyan rim, wide soft blue halo); thin rings peel off the tip
--   every few frames and stay behind like a sonic cone; streak sparks spray forward off the tip; a thin blue wake
--   follows the body. Where it went, a burnt line is cut into the floor (cooling white -> blue -> dark).
-- End: a star at the tip, the beam thins away, the head shatters into faceted shards, a navy puff.
-- Bodies hit flash blue (server "BodyHit" -> Lance.hit).

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local TechniqueFx = require(script.Parent.TechniqueFx)

local Lance = {}

local WHITE = Arcane.WHITE
local HEAD = 3.4 -- studs long, the spear head at the tip

-- the head points along its own +Y: turn a "look along dir" frame so +Y points along dir
local function along(pos: Vector3, dir: Vector3): CFrame
	return CFrame.lookAt(pos, pos + dir) * CFrame.Angles(-math.pi / 2, 0, 0)
end

local function headPart(el, alpha: number): (MeshPart?, Vector3?)
	local p = Arcane.neon("TechLanceHead", el.Secondary, alpha)
	return p, p and p.Size
end

-- ===== charge =====

function Lance.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local base = Arcane.palmCharge(data, windUp, { size = 0.35, rings = 2, cage = 1.5 })
	if not base then
		return nil
	end
	local head, tpl = headPart(el, 0.25)
	local done = false
	local glinted = false
	Kit.every(function(_dt, t)
		if done or not head or not tpl then
			return false
		end
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local p = Arcane.palm(char, data.spell, 0.3)
		if not p or not root then
			return true
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local len = HEAD * (0.3 + 0.7 * (1 - (1 - k) ^ 2))
		local s = len / tpl.Y
		local fwd = root.CFrame.LookVector
		head.Size = tpl * s
		head.CFrame = along(p + fwd * (len / 2 + 0.2), fwd)
		head.Transparency = 0.35 - 0.25 * k
		if not glinted and k >= 0.8 then
			glinted = true
			Kit.starFlash(p + fwd * len, el.Secondary, 4, 2, { pop = false })
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			done = true
			if head then
				if cancelled then
					Arcane.shatter(head.Position, 3, el, { speed = { 6, 12 }, scale = 0.4 })
				end
				head:Destroy()
			end
			base.stop(cancelled)
		end,
	}
end

-- ===== the dash =====

function Lance.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local dir: Vector3 = data.dir
	local l = spell.Lance or { Reach = 12 }
	local reach: number = l.Reach
	local time: number = spell.DashTime or 0.35
	local budget = Kit.budget.new(root.Position, Kit.isMine(char))
	local lod = budget.lod

	-- the kick-off at the feet
	local g0 = Kit.findGround(root.Position, Vector3.yAxis, 6)
	local feet = if g0 then g0.position else root.Position - Vector3.new(0, 3, 0)
	Kit.starFlash(feet + Vector3.new(0, 0.5, 0), el.Secondary, 6, 2)
	Arcane.ring(Mesh.up(feet + Vector3.new(0, 0.1, 0), Vector3.yAxis), 0.8, 6, 0.28, WHITE, { alpha = 0.15 })
	if g0 then
		local _, kickAtt =
			Common.anchor(CFrame.lookAt(feet + Vector3.new(0, 0.6, 0), feet + Vector3.new(0, 0.6, 0) - dir), 1.5)
		Kit.flipBurst(kickAtt, "DustBurst", 6, {
			Color = ColorSequence.new(g0.color:Lerp(Arcane.DUST, 0.6)),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(35, 15),
			Speed = NumberRange.new(10, 18),
			Size = Common.nseq({ { 0, 1.5 }, { 1, 4.5 } }),
			Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.6, 0.9),
		}, { budget = budget })
	end
	Common.sound("DashCast", root)
	Common.sound("BeamFire", root)

	-- the beam from the hand to the head held ahead
	local function hand(): Vector3
		local rh = char:FindFirstChild("RightHand") :: BasePart?
		if rh and rh:IsA("BasePart") then
			return rh.Position + dir * 0.4
		end
		return root.Position + dir * 1.5 + Vector3.new(0, 0.3, 0)
	end
	local function tip(): Vector3
		return root.Position + Vector3.new(0, 0.3, 0) + dir * reach
	end
	local handPart, handAtt = Common.anchor(CFrame.new(hand()), time + 2)
	local tipPart, tipAtt = Common.anchor(CFrame.new(tip()), time + 2)
	local beams = Kit.beam(handAtt, tipAtt, { el = el, width = 0.3, halo = 5, brightness = 3, taper = 0.6 })
	local head, tpl = headPart(el, 0.1)
	local light = Kit.floorLight(root.Position, el.Light, 12, 1.8, time + 0.3, { budget = budget })
	Kit.starFlash(tip(), WHITE, 7, 3)

	-- a thin blue wake behind the body
	local w0 = Instance.new("Attachment")
	w0.Position = Vector3.new(0, 0.8, 0)
	w0.Parent = handPart
	local w1 = Instance.new("Attachment")
	w1.Position = Vector3.new(0, -0.8, 0)
	w1.Parent = handPart
	local wake = Instance.new("Trail")
	wake.Attachment0 = w0
	wake.Attachment1 = w1
	wake.Lifetime = 0.25
	wake.LightEmission = 1
	wake.FaceCamera = true
	wake.Color = Common.seq(el.Core, el.Secondary, el.Primary)
	wake.Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } })
	wake.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.1 } })
	wake.Parent = handPart

	local startGround = feet
	local nextRing = 0
	local ended = false
	local function finish()
		if ended then
			return
		end
		ended = true
		local at = tipPart.Position
		Kit.starFlash(at, el.Secondary, 7, 3)
		Kit.fade(beams, 0.12)
		wake.Enabled = false
		if head then
			Arcane.shatter(head.Position, if lod >= 1 then 6 else 3, el, {
				dir = dir,
				spread = 0.6,
				speed = { 18, 34 },
				scale = 0.6,
			})
			head:Destroy()
		end
		Kit.flipBurst(
			at,
			"SmokeRoll",
			3,
			Arcane.smoke(el.Dark, {
				Speed = NumberRange.new(1, 4),
				Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
				Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.6, 0.9),
			})
		)
		-- the burnt line cut along the way
		local g1 = Kit.findGround(root.Position, Vector3.yAxis, 6)
		if g1 then
			TechniqueFx.crackLine(startGround + dir * 1.5, g1.position + dir * reach * 0.6, g1.normal, el, {
				width = 0.3,
				life = 1.8,
			})
		end
		Common.cleanup(handPart, 0.4)
		Common.cleanup(tipPart, 0.4)
		Common.sound("CastFizzle", at)
	end
	Kit.every(function(dt, t)
		if ended then
			return false
		end
		if not root.Parent or t > time + 0.12 then
			finish()
			return false
		end
		local hp, tp = hand(), tip()
		handPart.CFrame = CFrame.lookAt(hp, hp + dir)
		tipPart.CFrame = CFrame.lookAt(tp, tp + dir)
		if head and tpl then
			head.Size = tpl * (HEAD / tpl.Y)
			head.CFrame = along(tp + dir * (HEAD * 0.35), dir) * CFrame.Angles(0, t * 9, 0)
		end
		local lp = light and light.Parent
		if lp and lp:IsA("BasePart") then
			lp.CFrame = CFrame.new(root.Position)
		end
		-- thin rings peeling off the tip, left behind like a sonic cone
		nextRing -= dt
		if nextRing <= 0 then
			nextRing = if lod >= 1 then 0.045 else 0.09
			Arcane.ring(Mesh.along(tp, dir), 0.6, 2.4, 0.25, if math.random() < 0.5 then WHITE else el.Secondary, {
				alpha = 0.25,
			})
			-- streak sparks spraying forward off the tip
			Kit.sparks(tp, if lod >= 1 then 4 else 2, {
				el = el,
				color = el.Secondary,
				dir = dir,
				spread = 25,
				speed = { 40, 70 },
				life = { 0.12, 0.25 },
				budget = budget,
			})
		end
		return true
	end)
end

function Lance.hit(point: Vector3, el, data)
	TechniqueFx.bodyHit(point, el, data)
end

return Lance
