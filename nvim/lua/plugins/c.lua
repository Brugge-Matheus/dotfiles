-- C/C++: clangd (LSP + diagnósticos) + clang-format (formatter)
return {
  {
    "neovim/nvim-lspconfig",
    init = function() require("config.c_posix").setup() end, -- sugere fork/waitpid/open... ja com o #include
    opts = {
      servers = {
        clangd = {
          -- "arduino" = sketches .ino (ver lua/arduino/init.lua)
          filetypes = { "c", "cpp", "objc", "objcpp", "cuda", "arduino" },
          -- .ino só inicia com .clangd gerado (evita "invalid AST"); resto = padrão do lspconfig
          root_dir = function(bufnr, on_dir)
            require("arduino").clangd_root_dir(bufnr, on_dir)
          end,
          -- macOS: SDK sem link simbolico, senao o clangd nao insere o #include (nil no Linux)
          cmd_env = { SDKROOT = require("config.c_posix").sdk_path() },
          cmd = {
            "clangd",
            "--background-index",
            "--log=error", -- o padrao (info) grava cada acao no lsp.log, que passou de 160 MB
            "--clang-tidy", -- ativa clang-tidy automaticamente se estiver instalado no sistema
            "--completion-style=detailed",
            "--header-insertion=iwyu",
            -- padrão = 100 (alfabético): em sketches ESP32 as libs do usuário caíam fora do corte
            "--limit-results=300",
            -- deixa o clangd perguntar ao gcc cruzado (xtensa/avr) os includes do core
            "--query-driver=" .. require("arduino").query_driver(),
          },
        },
      },
    },
  },
  {
    "mason-org/mason.nvim",
    opts = function(_, opts)
      opts.ensure_installed = opts.ensure_installed or {}
      vim.list_extend(opts.ensure_installed, { "clangd", "clang-format" })
    end,
  },
  {
    "stevearc/conform.nvim",
    opts = function(_, opts)
      opts.formatters_by_ft = opts.formatters_by_ft or {}
      opts.formatters_by_ft.c = { "clang-format" }
      opts.formatters_by_ft.cpp = { "clang-format" }
    end,
  },
  {
    "nvim-treesitter/nvim-treesitter",
    opts = function(_, opts)
      opts.ensure_installed = opts.ensure_installed or {}
      vim.list_extend(opts.ensure_installed, { "c", "cpp", "arduino" })
    end,
  },
}
