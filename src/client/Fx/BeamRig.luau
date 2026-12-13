-- The timing every own beam look shares (Jet Stream, Water Jet, Spike Line): the charge for WindUp, then the
-- beam for BeamTime measured each frame from the wand tip along the cast direction (it stops at the first thing
-- in its way, like the server: Forms/Beam.luau), and the stop (time up, or the caster hit / downed / gone).
-- A look gives callbacks; the rig calls them:
--   look.charge(t, k, s)             each frame of the charge (k = 0..1 through WindUp, s = wand tip)
--   look.start(s, e, n, hit)         once, when it fires
--   look.step(dt, t, s, e, n, hit)   each frame while it fires (t = seconds since it fired)
--   look.stop(s, e, n)               once at the end (fade everything out here)

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)

local BeamRig = {}

function BeamRig.run(data, look)
	local _, spell = Common.element(data.spell)
	local char: Model = data.caster
	local dir: Vector3 = data.dir
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char, Common.Folder }

	local function tip(): Vector3
		return Common.castPoint(char, data.spell) or root.Position
	end
	local function measure(s: Vector3)
		local hit = workspace:Spherecast(s, spell.Radius * 0.5, dir * spell.Range, params)
		local e = if hit then hit.Position else s + dir * spell.Range
		local n = if hit then hit.Normal else -dir
		return e, n, hit
	end

	local t0 = os.clock()
	local firing = false
	local lastS, lastE, lastN = tip(), tip() + dir, -dir
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - t0
		local hum = char:FindFirstChildOfClass("Humanoid")
		local stopped = char.Parent == nil
			or not hum
			or hum.Health <= 0
			or char:GetAttribute("Ragdolled")
			or Common.cancelledSince(char, t0) -- hit while charging (W-037)
		local s = tip()
		if not firing then
			if look.charge then
				look.charge(t, math.clamp(t / spell.WindUp, 0, 1), s)
			end
			if t >= spell.WindUp and not stopped then
				firing = true
				local e, n, hit = measure(s)
				lastS, lastE, lastN = s, e, n
				look.start(s, e, n, hit)
			end
		end
		if firing and not stopped then
			local e, n, hit = measure(s)
			lastS, lastE, lastN = s, e, n
			look.step(dt, t - spell.WindUp, s, e, n, hit)
		end
		if t >= spell.WindUp + spell.BeamTime or stopped then
			conn:Disconnect()
			look.stop(lastS, lastE, lastN, firing)
		end
	end)
	return spell
end

-- A beam frame: Y along the beam from s to e, centred halfway (for stretched cylinders / kit meshes).
function BeamRig.along(s: Vector3, e: Vector3, roll: number?): CFrame
	local len = (e - s).Magnitude
	return CFrame.lookAt(s, e)
		* CFrame.Angles(-math.pi / 2, 0, 0)
		* CFrame.new(0, len / 2, 0)
		* CFrame.Angles(0, roll or 0, 0)
end

return BeamRig
