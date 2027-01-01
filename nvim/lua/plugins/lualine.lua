-- Sem foco (outra janela do tmux, outro app) a barra atualiza 1x por segundo; com foco volta ao normal na hora.
-- O lualine confere a fila 60x por segundo mesmo parado: com ~10 nvims abertos no tmux isso gastava CPU/bateria a toa.
-- Ele nao tem opcao para isso, entao pegamos os temporizadores internos; se um update mudar os nomes, nada acontece.
local SLOW_MS = 1000

local function upvalue(fn, name)
  for i = 1, 60 do
    local n, v = debug.getupvalue(fn, i)
    if not n then return end
    if n == name then return v end
  end
end

local function slow_when_unfocused()
  local lualine = require("lualine")
  local checker = upvalue(lualine.setup, "set_refresh_checker")
  local timers = checker and upvalue(checker, "timers")
  if type(timers) ~= "table" then return end
  local is_slow = false
  local function set(slow)
    if slow == is_slow then return end
    is_slow = slow
    local r = lualine.get_config().options.refresh
    for name, ms in pairs({ refresh_check_timer = r.refresh_time, stl_timer = r.statusline }) do
      local t = timers[name]
      if t and t:is_active() then
        t:set_repeat(slow and SLOW_MS or ms)
        t:again()
      end
    end
  end
  local group = vim.api.nvim_create_augroup("LualineFocus", { clear = true })
  vim.api.nvim_create_autocmd("FocusLost", { group = group, callback = function() pcall(set, true) end })
  -- CursorMoved/InsertEnter/CmdlineEnter: garantia, se voce esta usando o nvim ele nunca fica no modo lento
  vim.api.nvim_create_autocmd({ "FocusGained", "VimResume", "CursorMoved", "InsertEnter", "CmdlineEnter" }, {
    group = group,
    callback = function() pcall(set, false) end,
  })
  -- Aberto ja escondido (sessoes restauradas pelo tmux no boot) nao recebe FocusLost: pergunta ao tmux
  local pane = vim.env.TMUX_PANE
  if vim.env.TMUX and pane and vim.fn.executable("tmux") == 1 then
    local fmt = "#{focus-events} #{&&:#{pane_active},#{&&:#{window_active},#{session_attached}}}"
    vim.defer_fn(function()
      vim.system({ "tmux", "display-message", "-p", "-t", pane, fmt }, { text = true }, vim.schedule_wrap(function(r)
        if r.code == 0 and vim.trim(r.stdout or "") == "1 0" then pcall(set, true) end
      end))
    end, 2000)
  end
end

return {
  "nvim-lualine/lualine.nvim",
  config = function(_, opts)
    require("lualine").setup(opts)
    pcall(slow_when_unfocused)
  end,
  opts = function(_, opts)
    -- Cores exatas do statusBar do Min Darker Theme
    local bg  = "#070707" -- statusBar.background
    local fg  = "#7E7E7E" -- statusBar.foreground
    local sel = "#303030" -- list.activeSelectionBackground (usado no bloco "a")

    opts.options = opts.options or {}
    opts.options.theme = {
      normal   = { a = { bg = sel, fg = "#FAFAFA", gui = "bold" }, b = { bg = bg, fg = fg }, c = { bg = bg, fg = fg } },
      insert   = { a = { bg = "#c74e39", fg = "#FAFAFA", gui = "bold" }, b = { bg = bg, fg = fg } },
      visual   = { a = { bg = "#b392f0", fg = "#0C0C0C", gui = "bold" }, b = { bg = bg, fg = fg } },
      replace  = { a = { bg = "#FF9800", fg = "#0C0C0C", gui = "bold" }, b = { bg = bg, fg = fg } },
      command  = { a = { bg = "#81b88b", fg = "#0C0C0C", gui = "bold" }, b = { bg = bg, fg = fg } },
      inactive = { a = { bg = bg, fg = fg }, b = { bg = bg, fg = fg }, c = { bg = bg, fg = fg } },
    }

    -- Indicador de encoding no canto inferior direito
    -- Aparece sempre; destaca em amarelo quando não é UTF-8
    local encoding_component = {
      function()
        local enc = (vim.bo.fileencoding ~= "" and vim.bo.fileencoding or vim.o.encoding):upper()
        -- Normaliza nomes comuns
        if enc == "LATIN1" then enc = "ISO-8859-1" end
        return enc
      end,
      color = function()
        local enc = vim.bo.fileencoding ~= "" and vim.bo.fileencoding or vim.o.encoding
        if enc ~= "utf-8" and enc ~= "utf8" then
          return { fg = "#e5c07b", gui = "bold" } -- amarelo para encodings não-UTF-8
        end
        return { fg = "#6c7086" } -- cinza sutil para UTF-8
      end,
      padding = { left = 1, right = 1 },
    }

    -- Insere antes do componente de progresso (lualine_y)
    opts.sections = opts.sections or {}
    opts.sections.lualine_y = opts.sections.lualine_y or {}
    table.insert(opts.sections.lualine_y, 1, encoding_component)
  end,
}
