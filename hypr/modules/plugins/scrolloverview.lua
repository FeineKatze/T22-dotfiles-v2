hl.config({
	plugin = {
		scrolloverview = {
			gesture_distance = 300,
			scale = 0.5,
			workspace_gap = 100,
			layout = "vertical",
			wallpaper = 2,
			blur = true,

			shadow = {
				enabled = true,
				range = 50,
			},
		},
	},
})

-- hl.bind("SUPER + g", function()
-- 	hl.plugin.scrolloverview.overview("toggle")
-- end)
