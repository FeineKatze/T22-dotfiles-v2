vim.opt.number = true
vim.opt.cursorline = true
vim.opt.relativenumber = true
vim.opt.shiftwidth = 4
vim.opt.scrolloff = 10 -- Keep 10 lines above/below cursor
vim.opt.sidescrolloff = 8 -- Keep 8 columns left/right of cursor
vim.opt.wrap = false -- Don't wrap lines
vim.opt.cmdheight = 1 -- Command line height

-- Search Settings
vim.opt.ignorecase = true -- Case-insensitive search
vim.opt.incsearch = true -- Show matches as you type

-- Visual Settings
vim.opt.termguicolors = true -- Enable 24-bit colors
vim.opt.showmatch = true -- Highlight matching brackets
vim.opt.showmode = false -- Don't show mode in command line

vim.opt.undofile = true -- Persistent undo

-- Set undo directory and ensure it exists
local undodir = "~/.local/share/nvim/undodir" -- Undo directory path
vim.opt.undodir = vim.fn.expand(undodir) -- Expand to full path
local undodir_path = vim.fn.expand(undodir)
if vim.fn.isdirectory(undodir_path) == 0 then
				vim.fn.mkdir(undodir_path, "p") -- Create if not exists
end

vim.opt.selection = "inclusive" -- Use inclusive selection
vim.opt.mouse = "a" -- Enable mouse support
vim.opt.clipboard:append("unnamedplus") -- Use system clipboard

-- Cursor Settings
vim.opt.guicursor = {
				"n-v-c:block", -- Normal, Visual, Command-line
				"i-ci-ve:ver25", -- Insert, Command-line Insert, Visual-exclusive
				"r-cr:hor20", -- Replace, Command-line Replace
				"o:hor50", -- Operator-pending
}

vim.opt.tabstop = 4 -- Tab width
vim.opt.softtabstop = 4 -- Soft tab stop
vim.opt.expandtab = true -- Use spaces instead of tabs
vim.opt.smartindent = true -- Smart auto-indenting
vim.opt.autoindent = true -- Copy indent from current line
vim.opt.grepprg = "rg --vimgrep" -- Use ripgrep if available
vim.opt.grepformat = "%f:%l:%c:%m" -- filename, line number, column, content
vim.opt.breakindent = true
