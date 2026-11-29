-- ~/.config/nvim/plugin/30-statusline.lua
vim.pack.add({
	{ src = "https://github.com/nvim-lualine/lualine.nvim" },
})

local jdtls = {}
local frames = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" }

local function state(id)
	jdtls[id] = jdtls[id] or { ready = false, tasks = {} }
	return jdtls[id]
end

vim.api.nvim_create_autocmd("LspProgress", {
	callback = function(ev)
		local client = vim.lsp.get_client_by_id(ev.data.client_id)
		if not client or client.name ~= "jdtls" then
			return
		end
		local s, p = state(client.id), ev.data.params
		local v = p.value or {}
		if v.kind == "end" then
			s.tasks[p.token] = nil
		else
			local text = v.title or ""
			if v.message and v.message ~= "" then
				text = text .. ": " .. v.message
			end
			if v.percentage then
				text = text .. " " .. v.percentage .. "%"
			end
			s.tasks[p.token] = text
		end
		pcall(require("lualine").refresh)
	end,
})

vim.lsp.config("jdtls", {
	handlers = {
		["language/status"] = function(_, result, ctx)
			if result and result.type == "ServiceReady" then
				state(ctx.client_id).ready = true
				pcall(require("lualine").refresh)
			end
		end,
	},
})

local function jdtls_status()
	local c = vim.lsp.get_clients({ bufnr = 0, name = "jdtls" })[1]
	if not c then
		return ""
	end
	local s = state(c.id)
	local task = select(2, next(s.tasks))
	if s.ready and not task then
		return "󰄬 jdtls"
	end
	local spin = frames[math.floor(vim.uv.hrtime() / 1e8) % #frames + 1]
	local text = task or "starting"
	return spin .. " jdtls: " .. (#text > 45 and text:sub(1, 44) .. "…" or text)
end

require("lualine").setup({
	options = {
		icons_enabled = true,
		theme = "tokyonight",
		component_separators = { left = "", right = "" },
		section_separators = { left = "", right = "" },
		disabled_filetypes = {
			statusline = {},
			-- leave oil's own winbar (current dir, plugin/60-oil.lua) alone
			winbar = { "oil" },
		},
		ignore_focus = {},
		always_divide_middle = true,
		always_show_tabline = true,
		globalstatus = true,
		refresh = {
			statusline = 1000,
			tabline = 1000,
			winbar = 1000,
			refresh_time = 16, -- ~60fps
			events = {
				"WinEnter",
				"BufEnter",
				"BufWritePost",
				"SessionLoadPost",
				"FileChangedShellPost",
				"VimResized",
				"Filetype",
				"CursorMoved",
				"CursorMovedI",
				"ModeChanged",
			},
		},
	},
	sections = {
		lualine_x = { jdtls_status, "encoding", "fileformat", "filetype" },
	},
})
