-- Documentação completa dentro do nvim (além do hover do LSP em `K` / signature help).
--
--   <leader>cK  DevDocs offline da linguagem atual (C, Go, PHP + Laravel, Ruby + Rails),
--               já buscando pela palavra sob o cursor
--   <leader>cM  man pages do sistema (C/POSIX: socket(2), printf(3)...), via Snacks picker
--
-- Requer: jq, curl e pandoc (sudo pacman -S pandoc-cli). Os docs baixam em background
-- na 1ª abertura; veja `:DevDocs install` para os nomes/versões disponíveis.
local docs_by_ft = {
  c = { "c" },
  cpp = { "c" },
  go = { "go" },
  php = { "php", "laravel~11" },
  blade = { "php", "laravel~11" },
  ruby = { "ruby~3.4", "rails~8.1" },
  eruby = { "ruby~3.4", "rails~8.1" },
}

local function search_docs()
  local devdocs = require("devdocs")
  local installed = devdocs.GetInstalledDocs()
  local wanted = docs_by_ft[vim.bo.filetype] or {}
  local available = vim.tbl_filter(function(d)
    return vim.tbl_contains(installed, d)
  end, wanted)
  if #available == 0 then
    available = installed -- linguagem sem mapeamento: escolhe entre tudo que está instalado
  end
  if #available == 0 then
    return vim.notify("DevDocs: nada instalado ainda (aguarde o download ou rode :DevDocs install)", vim.log.levels.WARN)
  end
  local word = vim.fn.expand("<cword>")
  local function open(doc)
    if doc then
      Snacks.picker.files({ cwd = devdocs.GetDocDir(doc), pattern = word, title = "DevDocs: " .. doc })
    end
  end
  if #available == 1 then
    open(available[1])
  else
    vim.ui.select(available, { prompt = "Documentação" }, open)
  end
end

return {
  {
    "maskudo/devdocs.nvim",
    lazy = false,
    dependencies = { "folke/snacks.nvim" },
    cmd = { "DevDocs" },
    keys = {
      { "<leader>cK", search_docs, desc = "Documentação (DevDocs)" },
      {
        "<leader>cM",
        function() Snacks.picker.man() end,
        desc = "Man pages",
      },
    },
    opts = {
      ensure_installed = { "c", "go", "php", "laravel~11", "ruby~3.4", "rails~8.1" },
    },
  },
  -- Renderiza markdown no próprio buffer (tabelas, títulos, blocos de código com destaque):
  -- é o que deixa as páginas do DevDocs legíveis dentro do nvim.
  {
    "MeanderingProgrammer/render-markdown.nvim",
    ft = { "markdown" },
    dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-tree/nvim-web-devicons" },
    opts = {
      code = { sign = false, width = "block", right_pad = 1 },
      heading = { sign = false },
    },
  },
}
