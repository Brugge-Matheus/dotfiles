-- Busca de man pages (<leader>cM). Diferencas para o Snacks.picker.man():
--   * nao depende so do indice do man-db (`man -k`), que so se atualiza 1x/dia: paginas das secoes 2 e 3 que estao
--     no disco mas ainda fora do indice (ex.: logo apos instalar o man-pages) aparecem do mesmo jeito;
--   * ordena por NOME da pagina: igual > comeca com > contem > so na descricao (buscar "write" traz write(2) no topo);
--   * em C/C++, syscalls (2) e biblioteca (3) vem antes das outras secoes, e ja abre com a palavra sob o cursor.
local M = {}

--- Abre a pagina na janela ATUAL inteira (o :Man abriria um split). `q` fecha e volta ao arquivo.
---@param ref string ex.: "open(2)"
function M.open(ref)
  vim.cmd("edit " .. vim.fn.fnameescape("man://" .. ref))
  vim.keymap.set("n", "q", function() Snacks.bufdelete() end, { buffer = true, nowait = true, desc = "Fechar man" })
end

local C_FT = { c = true, cpp = true }

--- Pastas raiz do man. No macOS as secoes 2 e 3 ficam no SDK do Xcode CLT, nao em /usr/share/man.
local function man_roots()
  local out = vim.fn.executable("manpath") == 1 and vim.system({ "manpath" }, { text = true }):wait().stdout or ""
  local roots = vim.split(vim.trim(out), ":", { trimempty = true })
  return #roots > 0 and roots or { "/usr/share/man" }
end

local function collect()
  local items, seen = {}, {}
  local function add(page, section, desc)
    local ref = ("%s(%s)"):format(page, section)
    if seen[ref] then return end
    seen[ref] = true
    items[#items + 1] = { page = page, section = section, desc = desc, ref = ref, text = ref .. " " .. desc }
  end
  local out = vim.system({ "man", "-k", "." }, { text = true }):wait().stdout or ""
  for line in out:gmatch("[^\n]+") do
    -- Linux: "open (2) - desc" · macOS: "open(2), openat(2) - desc" (varios nomes por linha, as vezes com caminho)
    local names, desc = line:match("^(.-)%s+%-%s+(.+)$")
    for page, section in (names or ""):gmatch("([^%s,]+)%s*%(([^%s()]+)%)") do
      if not page:find("/", 1, true) then add((page:gsub("%(%)$", "")), section, desc) end
    end
  end
  for _, root in ipairs(man_roots()) do
    for _, s in ipairs({ "2", "3" }) do
      for name in vim.fs.dir(root .. "/man" .. s) do
        local page, section = name:gsub("%.gz$", ""):match("^(.+)%.(%d%w*)$")
        if page then add(page, section, "") end
      end
    end
  end
  return items
end

function M.pick()
  local is_c = C_FT[vim.bo.filetype]
  local word = is_c and vim.fn.expand("<cword>") or ""
  local picker
  local function rank(item, pat)
    local page = item.page:lower()
    local r = page == pat and 0 or vim.startswith(page, pat) and 1 or page:find(pat, 1, true) and 2 or 3
    local sec = item.section
    local s = is_c and (sec == "2" and 0 or sec == "3" and 1 or sec:match("^3") and 2 or 3) or 0
    return r * 10 + s
  end
  picker = Snacks.picker.pick({
    source = "man",
    title = "Man",
    pattern = word:match("^[%w_]+$") and word or "",
    finder = collect,
    confirm = function(p, item, action)
      p:close()
      if not item then return end
      vim.schedule(function()
        local cmd = action and action.cmd
        if cmd == "split" or cmd == "vsplit" then vim.cmd(cmd) elseif cmd == "tab" then vim.cmd("tab split") end
        M.open(item.ref)
      end)
    end,
    sort = function(a, b)
      local pat = picker and picker.input.filter.pattern:lower() or word:lower()
      if pat ~= "" then
        local ra, rb = rank(a, pat), rank(b, pat)
        if ra ~= rb then return ra < rb end
        if #a.page ~= #b.page then return #a.page < #b.page end
      end
      if a.score ~= b.score then return a.score > b.score end
      return a.idx < b.idx
    end,
  })
  return picker
end

--- A palavra e uma syscall com pagina no man (secao 2)?
function M.is_syscall(word)
  return word:match("^[%w_]+$") ~= nil and vim.system({ "man", "-w", "2", word }):wait().code == 0
end

return M
