vim.treesitter.start()

vim.cmd("compiler dotnet")

local map = function(lhs, rhs, desc)
    vim.keymap.set("n", lhs, rhs, { buffer = true, desc = desc })
end

map("<leader>db", "<cmd>make<cr>", "C#: build solution")
map("<leader>dt", "<cmd>botright split | terminal dotnet test<cr>", "C#: run tests")
map("<leader>dr", "<cmd>botright split | terminal dotnet run<cr>", "C#: run project")
