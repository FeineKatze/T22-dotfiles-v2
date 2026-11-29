-- ~/.config/nvim/plugin/51-render-markdown.lua
-- Needs the markdown/markdown_inline treesitter parsers, already
-- installed via plugin/10-treesitter.lua.

local toggle = false

vim.pack.add({
	{ src = "https://github.com/MeanderingProgrammer/render-markdown.nvim" },
})

require("render-markdown").setup({
	enabled = !toggle,
	-- defaults are sane: headings, code blocks, bullets, checkboxes,
	-- tables all render live while editing. Rendering pauses in the
	-- window/mode where the cursor's line is being edited, so raw
	-- markdown is never hidden from you while typing it.
})

vim.pack.add({
	{ src = "https://github.com/OXY2DEV/markview.nvim" },
})

require("markview").setup({
	preview = {
		enable = toggle,
		debounce = 50,
		splitview_winopts = {
			split = "right",
		},
	},
})

vim.api.nvim_set_keymap("n", "<leader>m", "<CMD>Markview<CR>", { desc = "Toggles" })
vim.api.nvim_set_keymap(
	"n",
	"<leader>k",
	"<CMD>Markview splitToggle<CR>",
	{ desc = "Toggles `splitview` for current buffer." }
)

local enabled = false -- set to false to disable both autocmds
local ns = vim.api.nvim_create_namespace("markview_split_cursor")

vim.api.nvim_create_autocmd("User", {
	pattern = "MarkviewAttach",
	callback = function()
		if not enabled then
			return
		end
		vim.cmd("Markview")
		vim.cmd("Markview splitToggle")
	end,
})

local function vars()
	local ok, state = pcall(require, "markview.state")
	return ok and state.vars or nil
end

vim.api.nvim_create_autocmd("QuitPre", {
	callback = function(ev)
		if not enabled then
			return
		end
		local v = vars()
		if not v then
			return
		end
		local win = v.splitview_window
		if v.splitview_source == ev.buf and win and vim.api.nvim_win_is_valid(win) then
			vim.cmd("Markview splitToggle")
		end
	end,
})

vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI", "ModeChanged" }, {
	callback = function(ev)
		if not enabled then
			return
		end
		local v = vars()
		if not v then
			return
		end
		local pbuf, pwin = v.splitview_buffer, v.splitview_window
		if v.splitview_source ~= ev.buf or not pbuf or not vim.api.nvim_buf_is_valid(pbuf) then
			return
		end
		if not (pwin and vim.api.nvim_win_is_valid(pwin)) then
			return
		end

		vim.api.nvim_buf_clear_namespace(pbuf, ns, 0, -1)
		local row, c = unpack(vim.api.nvim_win_get_cursor(0))
		local line = vim.api.nvim_buf_get_lines(pbuf, row - 1, row, false)[1]
		if not line then
			return
		end

		if c < #line and line:sub(c + 1, c + 1) == "|" then
			if c == 0 then
				return
			end
			c = c - 1
			c = c + vim.str_utf_start(line, c + 1)
		end
		local ch = c < #line and vim.fn.strcharpart(line:sub(c + 1), 0, 1) or " "
		pcall(vim.api.nvim_buf_set_extmark, pbuf, ns, row - 1, math.min(c, #line), {
			virt_text = { { ch, "Cursor" } },
			virt_text_pos = "overlay",
		})
	end,
})
