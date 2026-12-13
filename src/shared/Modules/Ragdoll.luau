-- Ragdoll for R15 bodies (W-006, W-009).
-- In plain words: every body joint (shoulder, elbow, hip, knee...) normally is a stiff "motor".
-- To ragdoll we switch those motors off and switch on loose ball joints with limits, so the
-- body flops like a doll. To get up we switch the motors back on.
-- The server runs setup/start/stop so every player sees the floppy body; the body's owner
-- (the player's own computer, or the server for dummies) sets the Humanoid state.

local Ragdoll = {}

-- How far each ball joint may bend (degrees): {cone, twist}
local LIMITS = {
	Neck = { 35, 30 },
	Waist = { 25, 20 },
	LeftShoulder = { 85, 45 },
	RightShoulder = { 85, 45 },
	LeftElbow = { 70, 10 },
	RightElbow = { 70, 10 },
	LeftWrist = { 30, 10 },
	RightWrist = { 30, 10 },
	LeftHip = { 60, 25 },
	RightHip = { 60, 25 },
	LeftKnee = { 70, 10 },
	RightKnee = { 70, 10 },
	LeftAnkle = { 25, 10 },
	RightAnkle = { 25, 10 },
}

local FOLDER = "RagdollJoints"

-- Build the (switched off) ball joints once per body.
function Ragdoll.setup(character: Model)
	if character:FindFirstChild(FOLDER) then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = FOLDER
	for _, motor in ipairs(character:GetDescendants()) do
		if motor:IsA("Motor6D") and LIMITS[motor.Name] and motor.Part0 and motor.Part1 then
			local limit = LIMITS[motor.Name]
			local a0 = Instance.new("Attachment")
			a0.Name = "RagA0_" .. motor.Name
			a0.CFrame = motor.C0
			a0.Parent = motor.Part0
			local a1 = Instance.new("Attachment")
			a1.Name = "RagA1_" .. motor.Name
			a1.CFrame = motor.C1
			a1.Parent = motor.Part1

			local socket = Instance.new("BallSocketConstraint")
			socket.Name = motor.Name
			socket.Attachment0 = a0
			socket.Attachment1 = a1
			socket.LimitsEnabled = true
			socket.UpperAngle = limit[1]
			socket.TwistLimitsEnabled = true
			socket.TwistLowerAngle = -limit[2]
			socket.TwistUpperAngle = limit[2]
			socket.MaxFrictionTorque = 8
			socket.Enabled = false
			socket.Parent = folder

			local noCollide = Instance.new("NoCollisionConstraint")
			noCollide.Part0 = motor.Part0
			noCollide.Part1 = motor.Part1
			noCollide.Parent = folder
		end
	end
	folder.Parent = character
end

local function setLimbCollision(character: Model, on: boolean)
	-- While floppy, the limbs touch the ground (so they don't sink in) and the invisible root
	-- box doesn't. Afterwards each part gets its own original setting back.
	for _, part in ipairs(character:GetChildren()) do
		if part:IsA("BasePart") then
			if part.Name == "HumanoidRootPart" then
				part.CanCollide = not on
			elseif on then
				if part:GetAttribute("RagCollide") == nil then
					part:SetAttribute("RagCollide", part.CanCollide)
				end
				part.CanCollide = true
			elseif part:GetAttribute("RagCollide") ~= nil then
				part.CanCollide = part:GetAttribute("RagCollide")
			end
		end
	end
end

-- Go floppy. Safe to call again while already ragdolled.
function Ragdoll.start(character: Model)
	Ragdoll.setup(character)
	local folder = character:FindFirstChild(FOLDER)
	for _, socket in ipairs(folder:GetChildren()) do
		if socket:IsA("BallSocketConstraint") then
			socket.Enabled = true
		end
	end
	for _, motor in ipairs(character:GetDescendants()) do
		if motor:IsA("Motor6D") and LIMITS[motor.Name] then
			motor.Enabled = false
		end
	end
	setLimbCollision(character, true)
	character:SetAttribute("Ragdolled", true)
end

-- A limp body carried by something (Wind Orb, wind spells): a limp body is loose pieces, so setting the root's
-- velocity once only moves the torso core and the limbs drag it back down. A short-lived LinearVelocity on the
-- root holds the whole body on the path instead; each call renews it (it lets go 0.25 s after the last one).
local steerTokens: { [BasePart]: number } = setmetatable({}, { __mode = "k" }) :: any
function Ragdoll.steer(root: BasePart, velocity: Vector3, spin: Vector3?)
	local att = root:FindFirstChild("RootAttachment") :: Attachment?
	if not att then
		root.AssemblyLinearVelocity = velocity
		return
	end
	local lv = root:FindFirstChild("RagdollSteer") :: LinearVelocity?
	if not lv then
		local new = Instance.new("LinearVelocity")
		new.Name = "RagdollSteer"
		new.Attachment0 = att
		new.MaxForce = 60000
		new.RelativeTo = Enum.ActuatorRelativeTo.World
		new.Parent = root
		lv = new
	end
	(lv :: LinearVelocity).VectorVelocity = velocity
	if spin then
		root.AssemblyAngularVelocity = spin
	end
	local token = (steerTokens[root] or 0) + 1
	steerTokens[root] = token
	task.delay(0.25, function()
		if steerTokens[root] == token and lv then
			lv:Destroy()
		end
	end)
end

-- Stiffen up again.
function Ragdoll.stop(character: Model)
	local folder = character:FindFirstChild(FOLDER)
	if folder then
		for _, socket in ipairs(folder:GetChildren()) do
			if socket:IsA("BallSocketConstraint") then
				socket.Enabled = false
			end
		end
	end
	for _, motor in ipairs(character:GetDescendants()) do
		if motor:IsA("Motor6D") and LIMITS[motor.Name] then
			motor.Enabled = true
		end
	end
	setLimbCollision(character, false)
	character:SetAttribute("Ragdolled", false)
end

-- Humanoid side, run by whoever owns the body's physics.
function Ragdoll.enterPhysics(humanoid: Humanoid)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
	humanoid:ChangeState(Enum.HumanoidStateType.Physics)
end

function Ragdoll.exitPhysics(humanoid: Humanoid, lift: number)
	local root = humanoid.Parent and humanoid.Parent:FindFirstChild("HumanoidRootPart")
	if root then
		-- stand upright where the body lies, keep facing the same way
		local look = root.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude < 0.1 then
			flat = Vector3.new(0, 0, -1)
		end
		local pos = root.Position + Vector3.new(0, lift, 0)
		root.CFrame = CFrame.lookAt(pos, pos + flat.Unit)
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end
	humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, true)
	humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
end

return Ragdoll
