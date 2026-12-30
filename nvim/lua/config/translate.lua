-- Traduz a seleção (ou a linha) para pt-BR ou en usando o `trans` (translate-shell), o mesmo do tradutor do rofi.
--   visual  <leader>tp / <leader>te   -> substitui a seleção pela tradução (pt-BR / en)  — charwise, linewise ou bloco
--   normal  <leader>tp / <leader>te   -> traduz a linha inteira (mantém a indentação)
--   <leader>tP / <leader>tE           -> só MOSTRA a tradução (não altera o texto); também copia pro clipboard
--   :Translate pt|en      (aceita range:  :'<,'>Translate en)  ·  :Translate! pt   só mostra
-- Desfazer: `u` (a troca é uma edição normal). Precisa de internet. A origem é detectada sozinha.
local M = {}

local LANG = { pt = "pt-BR", en = "en" }

local function notify(msg, level) vim.notify(msg, level or vim.log.levels.INFO, { title = "Tradução" }) end

-- Executa o trans de forma assíncrona; cb(texto_traduzido) no loop principal.
local function translate(text, lang, cb)
  if vim.fn.executable("trans") == 0 then return notify("`trans` não instalado (pacote translate-shell: pacman ou brew)", vim.log.levels.ERROR) end
  vim.system({ "trans", "-b", "-no-ansi", "-t", LANG[lang], "-i", "/dev/stdin" }, { stdin = text, text = true, timeout = 20000 }, function(r)
    vim.schedule(function()
      local out = vim.trim(r.stdout or "")
      if r.code ~= 0 or out == "" then
        return notify("falhou (sem internet?)\n" .. vim.trim(r.stderr or ""), vim.log.levels.ERROR)
      end
      cb(out)
    end)
  end)
end

-- Região: { kind = "char"|"line", s = {row,col}, e = {row,col} } (1-based rows, 0-based cols, e inclusivo)
local function region_visual()
  local mode = vim.fn.visualmode()
  local s, e = vim.fn.getpos("'<"), vim.fn.getpos("'>")
  local sr, sc, er, ec = s[2], s[3] - 1, e[2], e[3] - 1
  if sr > er or (sr == er and sc > ec) then sr, sc, er, ec = er, ec, sr, sc end
  if mode == "v" then
    local last = vim.api.nvim_buf_get_lines(0, er - 1, er, false)[1] or ""
    ec = math.min(ec, math.max(#last - 1, 0))
    -- o fim da seleção é o 1º byte do último caractere: soma os bytes dele (multibyte)
    if #last > 0 then ec = ec + #vim.fn.strcharpart(last:sub(ec + 1), 0, 1) - 1 end
    return { kind = "char", sr = sr, sc = sc, er = er, ec = ec }
  end
  return { kind = "line", sr = sr, er = er }
end

local function region_lines(l1, l2) return { kind = "line", sr = l1, er = l2 } end

local function get_text(r)
  if r.kind == "char" then
    return table.concat(vim.api.nvim_buf_get_text(0, r.sr - 1, r.sc, r.er - 1, r.ec + 1, {}), "\n")
  end
  return table.concat(vim.api.nvim_buf_get_lines(0, r.sr - 1, r.er, false), "\n")
end

local function apply(r, bufnr, out)
  local lines = vim.split(out, "\n", { plain = true })
  if r.kind == "char" then
    vim.api.nvim_buf_set_text(bufnr, r.sr - 1, r.sc, r.er - 1, r.ec + 1, lines)
  else
    -- mantém a indentação da 1ª linha original
    local first = vim.api.nvim_buf_get_lines(bufnr, r.sr - 1, r.sr, false)[1] or ""
    local indent = first:match("^%s*") or ""
    for i, l in ipairs(lines) do lines[i] = (i == 1 or indent ~= "") and (indent .. vim.trim(l)) or l end
    vim.api.nvim_buf_set_lines(bufnr, r.sr - 1, r.er, false, lines)
  end
end

function M.run(r, lang, preview)
  local bufnr = vim.api.nvim_get_current_buf()
  local text = get_text(r)
  if vim.trim(text) == "" then return notify("nada para traduzir", vim.log.levels.WARN) end
  local tick = vim.api.nvim_buf_get_changedtick(bufnr)
  notify("traduzindo para " .. LANG[lang] .. "…")
  translate(text, lang, function(out)
    if preview then
      local ok = pcall(vim.fn.setreg, "+", out)
      return notify(text .. "\n  →  " .. out .. (ok and "\n\n(copiado)" or ""))
    end
    if not vim.api.nvim_buf_is_valid(bufnr) or vim.api.nvim_buf_get_changedtick(bufnr) ~= tick then
      pcall(vim.fn.setreg, "+", out)
      return notify("o texto mudou durante a tradução — não substituí; tradução copiada:\n" .. out, vim.log.levels.WARN)
    end
    apply(r, bufnr, out)
  end)
end

function M.setup()
  vim.api.nvim_create_user_command("Translate", function(o)
    local lang = o.fargs[1]
    if not LANG[lang] then return notify("uso: :Translate pt|en", vim.log.levels.ERROR) end
    local r = region_lines(o.line1, o.line2)
    M.run(r, lang, o.bang)
  end, {
    nargs = 1, range = true, bang = true,
    complete = function() return { "pt", "en" } end,
    desc = "Traduz a(s) linha(s) para pt-BR ou en (! = só mostrar)",
  })

  local function map(lhs, lang, preview, desc)
    vim.keymap.set("n", lhs, function() local l = vim.fn.line("."); M.run(region_lines(l, l), lang, preview) end, { desc = desc .. " (linha)" })
    vim.keymap.set("x", lhs, function()
      vim.cmd("normal! \27") -- sai do visual p/ gravar as marcas '< '>
      M.run(region_visual(), lang, preview)
    end, { desc = desc })
  end
  map("<leader>tp", "pt", false, "Traduzir p/ pt-BR")
  map("<leader>te", "en", false, "Traduzir p/ en")
  map("<leader>tP", "pt", true, "Mostrar tradução pt-BR")
  map("<leader>tE", "en", true, "Mostrar tradução en")
  pcall(function() require("which-key").add({ { "<leader>t", group = "traduzir", mode = { "n", "x" } } }) end)
end

return M
