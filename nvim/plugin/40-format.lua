-- ~/.config/nvim/plugin/40-format.lua
vim.pack.add({
	{ src = "https://github.com/stevearc/conform.nvim" },
})

require("conform").setup({
	formatters_by_ft = {
		lua = { "stylua" },
		javascript = { "prettier" },
		typescript = { "prettier" },
		typescriptreact = { "prettier" },
		css = { "prettier" },
		html = { "prettier" },
		json = { "prettier" },
		yaml = { "prettier" },
		sh = { "shfmt" },
		bash = { "shfmt" },
		fish = { "fish_indent" },
		-- python, rust, c/cpp, markdown intentionally omitted:
		-- ruff/rust_analyzer/clangd/rumdl already format via LSP below
	},
	-- dart is skipped: `dart format` (also what dartls uses) hardcodes
	-- 2-space indentation and ignores shiftwidth, which would undo the
	-- 4-space indent that <CR> produces.
	format_on_save = function(buf)
		if vim.bo[buf].filetype == "dart" then
			return nil
		end
		return {
			timeout_ms = 1000,
			lsp_format = "fallback", -- use the attached LSP formatter if no entry above
		}
	end,
})

vim.keymap.set({ "n", "v" }, "<leader>f", function()
	if vim.bo.filetype == "dart" then
		vim.notify("Dart formatting disabled (dart format forces 2 spaces)")
		return
	end
	require("conform").format({ async = true, lsp_format = "fallback" })
end, { desc = "Format buffer" })
