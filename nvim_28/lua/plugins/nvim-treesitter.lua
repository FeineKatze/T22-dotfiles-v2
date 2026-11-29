return {
	"nvim-treesitter/nvim-treesitter",
	lazy = false,
	build = ":TSUpdate",
	config = function()
		require("nvim-treesitter").setup({
			installer_dir = vim.fn.stdpath("data") .. "/site",
		})
		require("nvim-treesitter").install({
			"markdown",
			"qmljs",
			"bash",
			"css",
			"desktop",
			"fish",
			"hyprlang",
			"java",
			"javascript",
			"json",
			"kitty",
			"lua",
			"python",
			"regex",
			"vim",
			"vimdoc",
			"xml",
			"yaml",
			"json5",
			"yuck",
			"markdown_inline",
			"html",
			"latex",
			"c",
			"c_sharp",
			"cpp",
		})
	end,
}
