return {
	"mason-org/mason-lspconfig.nvim",
	opts = {
		ensure_installed = {
			"html",
			"cssls",
			"lua_ls",
			"bashls",
			"docker_compose_language_service",
			"docker_language_server",
			"dockerls",
			"fish_lsp",
			"hyprls",
			"jsonls",
			"qmlls",
			"yamlls",
			-- "cmake",
			-- "csharp_ls",
		},
	},
	dependencies = {
		{
			"mason-org/mason.nvim",
			opts = {},
		},
		{
			"neovim/nvim-lspconfig",
		},
	},
}
