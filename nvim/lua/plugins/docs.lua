-- Documentação completa dentro do nvim (além do hover do LSP em `K` / signature help).
--
--   <leader>cK  DevDocs offline da linguagem atual (C, Go, PHP + Laravel, Ruby + Rails),
--               já buscando pela palavra sob o cursor
--               (em C, se a palavra for uma syscall que o DevDocs nao tem, abre o man dela)
--   <leader>cM  man pages do sistema (C/POSIX: socket(2), printf(3)...), ver lua/config/manpages.lua
--               Arch: requer o pacote man-pages. macOS: ja vem com o Xcode CLT.
--
-- Requer: jq, curl e pandoc (Arch: pandoc-cli · macOS: brew install pandoc). Os docs baixam em background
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
  -- DevDocs de C (cppreference) so cobre a linguagem e a libc padrao: open/read/write/socket... sao do SO -> man(2)
  if wanted[1] == "c" and available[1] == "c" then
    local has_page = #vim.fs.find(word .. ".md", { path = devdocs.GetDocDir("c"), type = "file" }) > 0
    if not has_page and require("config.manpages").is_syscall(word) then
      return require("config.manpages").open(word .. "(2)")
    end
  end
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
        function() require("config.manpages").pick() end,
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
