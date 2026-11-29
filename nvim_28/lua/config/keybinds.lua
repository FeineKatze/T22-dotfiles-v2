vim.g.mapleader = " "
vim.keymap.set("n", "<leader>cd", vim.cmd.Ex)

-- Don't copy character on x-delete
vim.keymap.set("n", "x", '"_x')
vim.keymap.set("v", "x", '"_x')
vim.keymap.set("n", "dd", '"_dd')
vim.keymap.set("v", "d", '"_d')
vim.keymap.set("x", "p", '"_dP')
vim.keymap.set("n", "cw", '"_cw')

vim.keymap.set("n", "X", "dd")
vim.keymap.set("v", "X", "d")

-- Toggle line wrap
vim.keymap.set("n", "<leader>lw", "<cmd>set wrap! linebreak!<CR>", opts)

-- clear highlights
vim.keymap.set("n", "<Esc>", ":noh<CR>", opts)

vim.api.nvim_create_user_command("W", "w", {})
vim.api.nvim_create_user_command("Wq", "wq", {})
