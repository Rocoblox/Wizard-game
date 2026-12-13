-- Where a spell comes out of the body (W-042: no wands). Each spell names its Source in Config.Spells
-- (see the rule at the top of Config/Spells.luau): the right palm, both hands, the right fist, the chest, the feet,
-- the ground in front, or a conjured weapon.
--
-- Two ways to ask, used on both server and client:
--   CastPoint.origin(root, aim, spellId)  the point the spell is fired FROM (server hits, client bolt/beam
--                                         prediction). A fixed offset from the body turned toward the aim
--                                         (Config.Spells.SourceOffsets), because the cast poses are only drawn on
--                                         each screen (client/CastPose.luau) and the server never sees the arm move.
--                                         The offsets were measured at each pose's release, so they sit where the
--                                         hand really is when the spell leaves it.
--   CastPoint.live(char, spellId)         the point on the body right now (the posed hand, fist, chest...). For
--                                         effects only (the charge, beam starts, hook chains); clients only.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)

local CastPoint = {}

-- When a spell has no Source, its Form decides (same rule as written in Config/Spells.luau).
local BY_FORM = {
	Bolt = "RightHand",
	Beam = "RightHand",
	Zap = "RightHand",
	Cloud = "RightHand",
	Rain = "RightHand",
	Stream = "RightHand",
	Push = "BothHands",
	Deflect = "BothHands",
	Flash = "Chest",
	Slam = "Ground",
	Wall = "Ground",
	Pillar = "Ground",
	Dash = "Feet",
}

-- The spell's Source name ("RightHand" when the spell is unknown or not given).
function CastPoint.sourceOf(spellId: string?): string
	local spell = spellId and Config.Spells.List[spellId]
	if not spell then
		return "RightHand"
	end
	return spell.Source or BY_FORM[spell.Form] or "RightHand"
end

local function offsetOf(spellId: string?): CFrame
	local offsets = Config.Spells.SourceOffsets
	return offsets[CastPoint.sourceOf(spellId)] or offsets.RightHand
end

-- The fire point for a body facing `facing` (a CFrame at the root, already turned toward the aim).
function CastPoint.fromFacing(facing: CFrame, spellId: string?): Vector3
	return (facing * offsetOf(spellId)).Position
end

-- The fire point with the body turned toward aim (the caster's computer turns the body the same way).
function CastPoint.origin(root: BasePart, aim: Vector3, spellId: string?): Vector3
	local flatAim = Vector3.new(aim.X, root.Position.Y, aim.Z)
	local facing = if (flatAim - root.Position).Magnitude > 0.5
		then CFrame.lookAt(root.Position, flatAim)
		else root.CFrame
	return CastPoint.fromFacing(facing, spellId)
end

-- ===== the live body point (effects) =====

local PALM_OUT = 0.4 -- studs in front of the palm, along the fingers
local FIST_OUT = 0.25
local GROUND_UP = 0.5 -- ground sources sit this far above the floor, so effects are not buried

local function hand(char: Model, side: string): (BasePart?, Attachment?)
	local part = (char:FindFirstChild(side .. "Hand") or char:FindFirstChild(side .. " Arm")) :: BasePart?
	if not part or not part:IsA("BasePart") then
		return nil, nil
	end
	return part, part:FindFirstChild(side .. "GripAttachment") :: Attachment?
end

-- A point just past the palm (R15 hand or R6 arm): the grip, pushed out along the fingers.
local function palm(char: Model, side: string, out: number): Vector3?
	local part, grip = hand(char, side)
	if not part then
		return nil
	end
	local at = if grip then grip.WorldPosition else part.Position
	return at - part.CFrame.UpVector * out
end

local function floorY(char: Model, root: BasePart): number
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hip = hum and hum.HipHeight or 0
	if hip <= 0 then
		hip = 2 -- R6: the legs are 2 studs long
	end
	return root.Position.Y - root.Size.Y / 2 - hip
end

-- Where the spell's source is on this body right now. Falls back to the fixed offset from the root.
function CastPoint.live(char: Model, spellId: string?): Vector3?
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local source = CastPoint.sourceOf(spellId)
	local p: Vector3?
	if source == "Weapon" then
		-- a conjured weapon (later): its "Tip" part or attachment; until then the right palm
		local weapon = char:FindFirstChild("ConjuredWeapon")
		local tip = weapon and weapon:FindFirstChild("Tip", true)
		if tip and tip:IsA("BasePart") then
			p = tip.Position
		elseif tip and tip:IsA("Attachment") then
			p = tip.WorldPosition
		else
			p = palm(char, "Right", PALM_OUT)
		end
	elseif source == "RightFist" then
		p = palm(char, "Right", FIST_OUT)
	elseif source == "BothHands" then
		local r, l = palm(char, "Right", PALM_OUT), palm(char, "Left", PALM_OUT)
		if r and l then
			p = (r + l) / 2
			if root then
				p += root.CFrame.LookVector * 0.3
			end
		else
			p = r or l
		end
	elseif source == "Chest" then
		local torso = (char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")) :: BasePart?
		if torso and torso:IsA("BasePart") then
			p = (torso.CFrame * CFrame.new(0, 0.2, -(torso.Size.Z / 2 + 0.6))).Position
		end
	elseif source == "Ground" or source == "Feet" then
		if root then
			local ahead = if source == "Ground" then 2 else 0
			local flat = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			flat = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.zAxis
			local at = root.Position + flat * ahead
			p = Vector3.new(at.X, floorY(char, root) + GROUND_UP, at.Z)
		end
	else -- RightHand
		p = palm(char, "Right", PALM_OUT)
	end
	if p then
		return p
	end
	return root and CastPoint.fromFacing(root.CFrame, spellId)
end

return CastPoint
