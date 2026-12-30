-- Traduz para pt-BR a documentação aberta, usando o Claude (`claude -p`, modelo haiku). Aceita:
--   * páginas do DevDocs (<leader>cK): stdpath("data")/devdocs/docs/<doc>/<pagina>.md
--   * man pages (<leader>cM): a fonte é convertida para markdown pelo pandoc antes de traduzir
-- Cada página é traduzida UMA vez; o resultado fica em ~/.cache/devdocs-ptbr/ (<doc>/<pagina>.md ou man/<pagina>.<secao>.md)
-- e as próximas aberturas leem do cache (sem custo e sem internet).
--   <leader>cT  traduz / abre a tradução em cache; na página traduzida, volta ao original
--   q           fecha a página traduzida
--   :DevDocsTranslate!  força retraduzir (ignora o cache)
-- Troque o modelo com vim.g.devdocs_translate_model = "sonnet" se quiser mais qualidade.
local M = {}

local DOCS_DIR = vim.fn.stdpath("data") .. "/devdocs/docs/"
local CACHE_DIR = vim.fn.expand("~/.cache/devdocs-ptbr/")
local MAX_CHARS = 7000 -- por chamada (páginas grandes são quebradas em títulos ou entre parágrafos)
local MAX_PARALLEL = 6

local SYSTEM = table.concat({
  "Você é tradutor técnico EN→pt-BR de documentação de programação.",
  "Traduza o markdown recebido na entrada de forma natural e fluente (não literal).",
  "Mantenha INTACTOS: blocos de código, código inline entre crases, nomes de funções/variáveis/tipos/constantes,",
  "tags HTML (e seus atributos), URLs e destinos de links.",
  "Mantenha em inglês os termos que programadores brasileiros não traduzem (callback, buffer, thread, socket, stream,",
  "string, array, hash, middleware, request, response, framework, etc.).",
  "Em man pages, traduza os títulos das seções (NAME → NOME, SYNOPSIS → SINOPSE...) e mantenha intactos os nomes em negrito",
  "ou itálico que forem funções, flags, constantes, parâmetros ou referências como **read**(2).",
  "A entrada pode ser só um trecho de uma página maior: traduza-o do começo ao fim, sem completar nem resumir.",
  "Preserve a estrutura markdown exatamente (títulos, listas, tabelas, linhas em branco).",
  "Responda SOMENTE com o markdown traduzido, sem comentários nem cercas de código ao redor.",
}, " ")

local function notify(msg, level) vim.notify(msg, level or vim.log.levels.INFO, { title = "DevDocs pt-BR" }) end

-- Divide em pedaços de ~MAX_CHARS: de preferência num título; numa seção longa, entre parágrafos. Nunca dentro de código.
local function split_chunks(lines)
  local chunks, cur, size, fence = {}, {}, 0, false
  local function cut()
    local text = table.concat(cur, "\n"):gsub("^\n+", ""):gsub("%s+$", "")
    if text ~= "" then chunks[#chunks + 1] = text end
    cur, size = {}, 0
  end
  for _, l in ipairs(lines) do
    if l:match("^%s*```") then fence = not fence end
    if not fence and ((l:match("^#+ ") and size > MAX_CHARS / 2) or (l == "" and size > MAX_CHARS)) then cut() end
    cur[#cur + 1] = l
    size = size + #l + 1
  end
  cut()
  return chunks
end

local function count_headings(text)
  local n, fence = 0, false
  for l in vim.gsplit(text, "\n") do
    if l:match("^%s*```") then fence = not fence elseif not fence and l:match("^#+ ") then n = n + 1 end
  end
  return n
end

-- Tira a cerca caso o modelo embrulhe tudo, e recusa resposta que perdeu título ou veio cortada.
local function clean(src, out)
  if not src:match("^```") then out = out:gsub("^%s*```%w*\n(.*)\n```%s*$", "%1") end
  out = out:gsub("^\n+", ""):gsub("%s+$", "")
  if count_headings(out) ~= count_headings(src) or #out < #src * 0.6 then return nil end
  return out
end

local function claude_translate(text, cb)
  local cmd = {
    "claude", "-p", "--model", vim.g.devdocs_translate_model or "haiku",
    "--no-session-persistence", "--tools", "", "--setting-sources", "", "--disable-slash-commands",
    "--system-prompt", SYSTEM,
  }
  -- cwd neutro: não carrega CLAUDE.md/memória de nenhum projeto
  vim.system(cmd, { stdin = text, text = true, timeout = 240000, cwd = vim.uv.os_tmpdir() }, function(r)
    vim.schedule(function()
      local out = r.stdout or ""
      if r.code ~= 0 or vim.trim(out) == "" then
        return cb(nil, vim.trim((r.stderr or "") .. " (código " .. tostring(r.code) .. ")"))
      end
      cb(out)
    end)
  end)
end

local function open_cached(path)
  vim.cmd("edit " .. vim.fn.fnameescape(path))
  vim.bo.modifiable = false
  vim.bo.readonly = true
  vim.bo.buflisted = false
  vim.opt_local.spell = false -- o corretor em inglês sublinharia a página inteira
  vim.keymap.set("n", "q", function() Snacks.bufdelete() end, { buffer = true, desc = "Fechar documentação" })
end

-- Fonte roff da man page -> linhas de markdown (nil, erro se falhar)
local function man_markdown(page, section)
  local path = vim.trim(vim.system({ "man", "-w", section, page }, { text = true }):wait().stdout or "")
  local roff
  for _ = 1, 3 do
    if path == "" then return nil, "página não encontrada" end
    local cmd = path:match("%.gz$") and { "gzip", "-dc", path } or { "cat", path }
    roff = vim.system(cmd, { text = true }):wait().stdout or ""
    local so = roff:match("^%.so%s+(%S+)") -- página que só aponta para outra
    if not so then break end
    -- relativo a raiz do man daquela pagina (no macOS nao e /usr/share/man)
    path = vim.fn.glob(vim.fs.dirname(vim.fs.dirname(path)) .. "/" .. so .. "*", true, true)[1] or ""
  end
  -- paginas do macOS/BSD usam mdoc (comecam com .Dd): o mandoc (nativo la) converte; o pandoc so le bem o man(7)
  local cmd = { "pandoc", "-f", "man", "-t", "gfm", "--wrap=none" }
  if ("\n" .. roff):match("\n%.Dd%s") and vim.fn.executable("mandoc") == 1 then cmd = { "mandoc", "-T", "markdown" } end
  local r = vim.system(cmd, { stdin = roff, text = true }):wait()
  if r.code ~= 0 or vim.trim(r.stdout) == "" then return nil, cmd[1] .. ": " .. vim.trim(r.stderr or "") end
  -- blocos indentados viram cercas ```c, para terem destaque de sintaxe
  local out, code, prev = { ("# %s(%s)"):format(page, section), "" }, false, ""
  for l in vim.gsplit(vim.trim(r.stdout), "\n") do
    if not code and prev == "" and l:match("^    %S") or (not code and prev == "" and l:match("^     ")) then
      out[#out + 1], code = "```c", true
    elseif code and l ~= "" and not l:match("^    ") then
      while out[#out] == "" do out[#out] = nil end
      vim.list_extend(out, { "```", "" })
      code = false
    end
    out[#out + 1] = code and l:sub(5) or (l:gsub("^#", "##"))
    prev = l
  end
  if code then out[#out + 1] = "```" end
  return out
end

---@return string? rel caminho no cache, (fun(): string[]?, string?)? leitor da fonte
local function source_of(name)
  local page, section = name:match("^man://(.+)%((%w+)%)$")
  if page then
    return ("man/%s.%s.md"):format(page:gsub("/", "_"), section), function() return man_markdown(page, section) end
  end
  if vim.startswith(name, DOCS_DIR) then
    local buf = vim.api.nvim_get_current_buf()
    return name:sub(#DOCS_DIR + 1), function() return vim.api.nvim_buf_get_lines(buf, 0, -1, false) end
  end
end

-- Da página traduzida de volta para a original
local function open_original(rel)
  local page, section = rel:match("^man/(.+)%.(%w+)%.md$")
  if page then return require("config.manpages").open(("%s(%s)"):format(page, section)) end
  vim.cmd("edit " .. vim.fn.fnameescape(DOCS_DIR .. rel))
end

local running = {} -- rel -> true enquanto traduz (evita pagar duas vezes)

---@param force boolean|nil retraduz mesmo com cache
function M.translate_current(force)
  local name = vim.api.nvim_buf_get_name(0)
  if vim.startswith(name, CACHE_DIR) then return open_original(name:sub(#CACHE_DIR + 1)) end
  local rel, read = source_of(name)
  if not rel then
    return notify("abra uma documentação primeiro (<leader>cK ou <leader>cM)", vim.log.levels.WARN)
  end
  local dst = CACHE_DIR .. rel
  if not force and vim.uv.fs_stat(dst) then return open_cached(dst) end
  if running[rel] then return notify("já estou traduzindo esta página…") end
  if vim.fn.executable("claude") == 0 then return notify("`claude` (Claude Code CLI) não encontrado", vim.log.levels.ERROR) end

  local lines, err = read()
  if not lines then return notify(err, vim.log.levels.ERROR) end
  local src_buf = vim.api.nvim_get_current_buf()
  local chunks = split_chunks(lines)
  local results, done, next_i, failed = {}, 0, 1, false
  running[rel] = true
  notify(("traduzindo %s (%d parte%s)… pode continuar trabalhando"):format(rel, #chunks, #chunks > 1 and "s" or ""))

  local function finish()
    running[rel] = nil
    vim.fn.mkdir(vim.fn.fnamemodify(dst, ":h"), "p")
    local f = assert(io.open(dst, "w"))
    f:write(table.concat(results, "\n\n") .. "\n")
    f:close()
    -- só troca a janela que ainda mostra o original; nunca por cima do código
    local win = vim.fn.bufwinid(src_buf)
    if win == -1 then return notify("tradução pronta: abra a página e use <leader>cT") end
    notify("tradução pronta — salva em cache")
    vim.api.nvim_win_call(win, function() open_cached(dst) end)
  end

  local function launch(retry)
    local i = retry
    if failed then return end
    if not i then
      if next_i > #chunks then return end
      i, next_i = next_i, next_i + 1
    end
    claude_translate(chunks[i], function(out, terr)
      if failed then return end
      local ok = out and clean(chunks[i], out)
      if not ok then
        if not retry then return launch(i) end
        failed, running[rel] = true, nil
        return notify(("falhou na parte %d: %s"):format(i, terr or "resposta incompleta"), vim.log.levels.ERROR)
      end
      results[i] = ok
      done = done + 1
      if done == #chunks then finish() else launch() end
    end)
  end
  for _ = 1, math.min(MAX_PARALLEL, #chunks) do launch() end
end

function M.setup()
  vim.api.nvim_create_user_command("DevDocsTranslate", function(o) M.translate_current(o.bang) end,
    { bang = true, desc = "Traduz a documentação aberta (DevDocs ou man) para pt-BR (cache em ~/.cache/devdocs-ptbr)" })
  vim.keymap.set("n", "<leader>cT", function() M.translate_current(false) end, { desc = "Traduzir doc (pt-BR)" })
end

return M
