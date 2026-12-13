-- Run in Studio's Edit mode (command bar or MCP execute_luau): adds the overhaul look-kit meshes
-- (VfxKitOverhaul1.fbx, asset 108915496805522, built by vfxkit_overhaul1.py) to ReplicatedStorage.Assets.VfxMeshes,
-- sized /100 like the rest of the kit, with the same settings as an existing kit MeshPart.
-- Pivots (from VfxKitOverhaul1.json): arc centre for the slashes, ground level for Gouge / GougeCracks, the base
-- for the crystals (checked with an EditableMesh read: the importer turns meshes 180 degrees about Y). Set as PivotOffset, and as attribute PivotFrac (= pivot / Size) so code can recompute the
-- pivot after resizing (PivotOffset does not scale with Size).
-- Crystals also get a sibling SurfaceAppearance template <Mesh>_Look with the CrystalLook colour texture.
local ASSET = 108915496805522
local CRYSTAL_TEX = "rbxassetid://95880762032759"
local PIVOTS = {
	SlashThinA = Vector3.new(0.8536, 0, 0),
	SlashThinB = Vector3.new(0.5868, 0, 0),
	SlashThinC = Vector3.new(0.1464, 0, -0.0003),
	Gouge = Vector3.new(0, 0.1469, 0),
	GougeCracks = Vector3.new(-0.0699, 0.1309, -0.0035),
	CrystalArm = Vector3.new(-0.0039, -1.975, -0.0039),
	CrystalSpireB = Vector3.new(0.0554, -1.9485, 0.1614),
	CrystalShardC = Vector3.new(0.0245, -1.0756, -0.0591),
}
local CRYSTALS = { CrystalArm = true, CrystalSpireB = true, CrystalShardC = true }

local folder = game.ReplicatedStorage.Assets.VfxMeshes
local ref = folder:FindFirstChild("IceShard") or folder:FindFirstChildWhichIsA("MeshPart")
local m = game:GetService("InsertService"):LoadAsset(ASSET)
local added = {}
for _, d in ipairs(m:GetDescendants()) do
	if d:IsA("MeshPart") then
		local old = folder:FindFirstChild(d.Name)
		if old then
			old:Destroy()
		end
		d.Size = d.Size / 100
		d.CFrame = CFrame.identity
		d.Anchored = true
		d.CanCollide = false
		d.CanQuery = false
		d.CanTouch = false
		d.CastShadow = false
		if ref then
			d.Material = ref.Material
			d.Color = ref.Color
			d.DoubleSided = ref.DoubleSided
			d.RenderFidelity = ref.RenderFidelity
			d.CollisionFidelity = ref.CollisionFidelity
		end
		local p = PIVOTS[d.Name]
		if p then
			d.PivotOffset = CFrame.new(p)
			d:SetAttribute("PivotFrac", p / d.Size)
		end
		d.Parent = folder
		table.insert(added, d.Name .. " " .. tostring(d.Size))
		if CRYSTALS[d.Name] then
			local lookName = d.Name .. "_Look"
			local oldLook = folder:FindFirstChild(lookName)
			if oldLook then
				oldLook:Destroy()
			end
			local sa = Instance.new("SurfaceAppearance")
			sa.Name = lookName
			sa.ColorMapContent = Content.fromUri(CRYSTAL_TEX)
			sa.Parent = folder
		end
	end
end
m:Destroy()
return table.concat(added, "\n")
