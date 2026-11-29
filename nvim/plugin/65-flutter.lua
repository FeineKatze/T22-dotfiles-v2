-- ~/.config/nvim/plugin/65-flutter.lua
-- Flutter/Dart: flutter-tools.nvim (run/hot reload/devices/widget outline).
-- It starts the Dart language server (dartls) itself, so "dartls" is
-- deliberately NOT in vim.lsp.enable() in 20-lsp.lua (would start it twice).
-- Needs `dart` + `flutter` on PATH (pacman: flutter).

vim.pack.add({
	{ src = "https://github.com/nvim-lua/plenary.nvim" },
	{ src = "https://github.com/nvim-flutter/flutter-tools.nvim" },
})

require("flutter-tools").setup({
	widget_guides = { enabled = true },
	lsp = {
		settings = {
			showTodos = true,
			completeFunctionCalls = true,
			renameFilesWithClasses = "prompt",
			enableSnippets = true,
		},
	},
})

-- Flutter keys, only in dart buffers
vim.api.nvim_create_autocmd("FileType", {
	pattern = "dart",
	callback = function(ev)
		-- Neovim's dart ftplugin may set 2 spaces; use the global 4-space style
		vim.bo[ev.buf].shiftwidth = 4
		vim.bo[ev.buf].tabstop = 4
		vim.bo[ev.buf].softtabstop = 4
		vim.bo[ev.buf].expandtab = true

		local map = function(lhs, cmd, desc)
			vim.keymap.set("n", lhs, "<cmd>" .. cmd .. "<cr>", { buffer = ev.buf, desc = desc })
		end
		map("<leader>Fr", "FlutterRun", "Flutter run")
		map("<leader>Fq", "FlutterQuit", "Flutter quit")
		map("<leader>Fh", "FlutterReload", "Flutter hot reload")
		map("<leader>FR", "FlutterRestart", "Flutter hot restart")
		map("<leader>Fd", "FlutterDevices", "Flutter devices")
		map("<leader>Fo", "FlutterOutlineToggle", "Flutter outline")
		map("<leader>Fl", "FlutterLogToggle", "Flutter log")
	end,
})
