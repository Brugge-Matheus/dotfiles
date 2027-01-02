-- Sem foco (outra janela do tmux, outro app) os temporizadores dos plugins passam a 1x por segundo; com foco voltam ao normal na hora.
-- Parado, cada nvim acordava ~150x por segundo: lualine 60x, noice 30x, which-key, notificacoes e coluna de status do snacks 20x cada.
-- Com ~10 nvims abertos no tmux isso gastava CPU/bateria a toa. Nenhum deles tem opcao para isso.
local M = {}
local SLOW_MS = 1000
local is_slow = false
local saved = {} -- temporizador -> intervalo original
local noice_ms

local function upvalue(fn, name)
  for i = 1, 60 do
    local n, v = debug.getupvalue(fn, i)
    if not n then return end
    if n == name then return v, i end
  end
end

-- O noice nao usa um temporizador repetido: ele agenda o proximo a cada volta, com o intervalo guardado em "ms".
-- Se um update mudar os nomes internos, nada acontece.
local function noice(slow)
  local router = package.loaded["noice.message.router"]
  local updater = router and router._updater
  if type(updater) ~= "table" then return end
  local ms, index = upvalue(updater.fn, "ms")
  local timer = upvalue(updater.fn, "timer")
  if type(ms) ~= "number" or not timer then return end
  if slow and ms >= SLOW_MS or not slow and not noice_ms then return end
  if slow then noice_ms = ms end
  debug.setupvalue(updater.fn, index, slow and SLOW_MS or noice_ms)
  if not timer:is_closing() then timer:close() end
  updater() -- recomeca ja no intervalo novo
end

local function slow()
  is_slow = true
  vim.uv.walk(function(h)
    if h:get_type() ~= "timer" or h:is_closing() or not h:is_active() then return end
    local ms = h:get_repeat()
    if ms > 0 and ms < SLOW_MS then
      saved[h] = ms
      h:set_repeat(SLOW_MS)
      h:again()
    end
  end)
  pcall(noice, true)
end

local function normal()
  if not is_slow then return end
  is_slow = false
  for h, ms in pairs(saved) do
    if not h:is_closing() and h:get_repeat() == SLOW_MS then
      h:set_repeat(ms)
      if h:is_active() then h:again() end
    end
  end
  saved = {}
  pcall(noice, false)
end

function M.setup()
  local group = vim.api.nvim_create_augroup("IdleTimers", { clear = true })
  vim.api.nvim_create_autocmd("FocusLost", { group = group, callback = function() pcall(slow) end })
  -- CursorMoved/InsertEnter/CmdlineEnter: garantia, se voce esta usando o nvim ele nunca fica no modo lento
  vim.api.nvim_create_autocmd({ "FocusGained", "VimResume", "CursorMoved", "InsertEnter", "CmdlineEnter" }, {
    group = group,
    callback = function() pcall(normal) end,
  })
  -- Aberto ja escondido (sessoes restauradas pelo tmux no boot) nao recebe FocusLost: pergunta ao tmux, depois que os plugins carregam
  local pane = vim.env.TMUX_PANE
  if not (vim.env.TMUX and pane and vim.fn.executable("tmux") == 1) then return end
  local fmt = "#{focus-events} #{&&:#{pane_active},#{&&:#{window_active},#{session_attached}}}"
  vim.defer_fn(function()
    vim.system({ "tmux", "display-message", "-p", "-t", pane, fmt }, { text = true }, vim.schedule_wrap(function(r)
      if r.code == 0 and vim.trim(r.stdout or "") == "1 0" then pcall(slow) end
    end))
  end, 3000)
end

return M
