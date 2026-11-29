-- ~/.config/nvim/plugin/64-nvim-tree.lua
-- IntelliJ-style project sidebar. oil.nvim (60-oil.lua) stays in charge of
-- `nvim .`, `:e dir/` and the `-` key; nvim-tree is only the toggleable
-- side panel.

-- nvim-tree's README strongly advises disabling netrw. It says to do this
-- at the very start of init.lua, so consider moving these two lines there.
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

vim.pack.add({
	{ src = "https://github.com/nvim-tree/nvim-web-devicons" }, -- optional, file icons (needs a Nerd Font)
	{ src = "https://github.com/nvim-tree/nvim-tree.lua" },
})

require("nvim-tree").setup({
	-- Both default to true. Turned off so nvim-tree doesn't compete with
	-- oil.nvim (default_file_explorer = true) for directory buffers.
	hijack_netrw = false,
	hijack_directories = { enable = false, auto_open = false },

	-- Like IntelliJ's "always select opened file": the tree follows
	-- whatever buffer you're in.
	update_focused_file = { enable = true },

	renderer = {
		-- Collapse single-child directory chains onto one line (a/b/c), like
		-- IntelliJ's compact middle packages. Known quirk: :NvimTreeFindFile
		-- may not focus a grouped directory node (nvim-tree issue #2154).
		group_empty = true,
	},

	view = { width = 35 },
})

local map = vim.keymap.set
map("n", "<leader>n", "<cmd>NvimTreeToggle<cr>", { desc = "Toggle file tree" })
map("n", "<leader>N", "<cmd>NvimTreeFindFile<cr>", { desc = "Reveal current file in tree" })
