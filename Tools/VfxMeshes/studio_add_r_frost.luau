-- Run in Studio's Edit mode (command bar or MCP execute_luau): adds the Frost Reaction meshes (VfxKitRFrost.fbx,
-- built by vfxkit_r_frost.py) to ReplicatedStorage.Assets.VfxMeshes, sized /100 like the rest of the kit, with the
-- same settings as an existing kit MeshPart. Base pivots (from VfxKitRFrost.json, already in Roblox axes, as
-- studio_add_overhaul1.luau) are set as PivotOffset and attribute PivotFrac
-- (= pivot / Size) so Fx/Frost.luau can scale them about their foot. Every mesh gets a <Name>_Look
-- SurfaceAppearance template with the CrystalLook colour texture.
local ASSET = 136451992071702 -- VfxKitRFrost (asset_ids.json)
local CRYSTAL_TEX = "rbxassetid://95880762032759"
local PIVOTS = {
	GlacierSpike = Vector3.new(0.1466, -2.2634, -0.094),
	ShockCrystal = Vector3.new(-0.1949, -1.3328, 0.1196),
	-- PrismCrystal: centre pivot (it hovers)
}

local folder = game.ReplicatedStorage.Assets.VfxMeshes
local ref = folder:FindFirstChild("CrystalShardC") or folder:FindFirstChildWhichIsA("MeshPart")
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
m:Destroy()
return table.concat(added, "\n")
