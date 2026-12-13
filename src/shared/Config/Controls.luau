-- Keys for casting (Q-W01, placeholder W-025). Spells cast toward the mouse on PC,
-- toward the centre of the screen on phones.

return {
	Slots = {
		[1] = { Key = Enum.KeyCode.One, Pad = Enum.KeyCode.ButtonX },
		[2] = { Key = Enum.KeyCode.Two, Pad = Enum.KeyCode.ButtonY },
		[3] = { Key = Enum.KeyCode.Three, Pad = Enum.KeyCode.ButtonB },
		[4] = { Key = Enum.KeyCode.Four, Pad = Enum.KeyCode.DPadUp },
	},
	Block = { Key = Enum.KeyCode.F, Pad = Enum.KeyCode.ButtonL1 },
	Punch = { Mouse = Enum.UserInputType.MouseButton1, Pad = Enum.KeyCode.ButtonR2 }, -- W-054 left click
	MaxAimDistance = 400, -- studs; aim point when the mouse points at the sky
}
