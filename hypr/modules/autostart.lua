-------------------
---- AUTOSTART ----
-------------------

-- See https://wiki.hypr.land/Configuring/Basics/Autostart/

hl.on("hyprland.start", function()
	hl.exec_cmd("floorp")
	hl.exec_cmd(
		"sh -c 'until busctl --user list | grep -q org.kde.StatusNotifierWatcher; do sleep 0.5; done; exec vesktop'"
	)
	hl.exec_cmd(
		"sh -c 'until busctl --user list | grep -q org.kde.StatusNotifierWatcher; do sleep 0.5; done; exec companion'"
	)
	hl.exec_cmd(
		"sh -c 'until busctl --user list | grep -q org.kde.StatusNotifierWatcher; do sleep 0.5; done; exec easyeffects --service-mode -w'"
	)
	hl.exec_cmd(
		"sh -c 'until busctl --user list | grep -q org.kde.StatusNotifierWatcher; do sleep 0.5; done; exec gsr-ui'"
	)
	hl.exec_cmd(
		"sh -c 'until busctl --user list | grep -q org.kde.StatusNotifierWatcher; do sleep 0.5; done; exec ferdium'"
	)
end)
