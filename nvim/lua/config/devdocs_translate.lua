-- Traduz páginas do DevDocs (markdown em stdpath("data")/devdocs/docs/<doc>/<pagina>.md) para pt-BR
-- usando o Claude (`claude -p`, modelo haiku). Cada página é traduzida UMA vez: o resultado fica em
--   ~/.cache/devdocs-ptbr/<doc>/<pagina>.md
-- e as próximas aberturas leem do cache (sem custo e sem internet).
--   <leader>cT  (buffer de uma página do DevDocs)  traduz / abre a tradução em cache
--   :DevDocsTranslate!  força retraduzir (ignora o cache)
-- Troque o modelo com vim.g.devdocs_translate_model = "sonnet" se quiser mais qualidade.
local M = {}

local DOCS_DIR = vim.fn.stdpath("data") .. "/devdocs/docs/"
local CACHE_DIR = vim.fn.expand("~/.cache/devdocs-ptbr/")
local MAX_CHARS = 9000 -- por chamada (quebra em títulos para páginas grandes)
local MAX_PARALLEL = 3

local SYSTEM = table.concat({
  "Você é tradutor técnico EN→pt-BR de documentação de programação.",
  "Traduza o markdown recebido na entrada de forma natural e fluente (não literal).",
  "Mantenha INTACTOS: blocos de código, código inline entre crases, nomes de funções/variáveis/tipos/constantes,",
  "tags HTML (e seus atributos), URLs e destinos de links.",
  "Mantenha em inglês os termos que programadores brasileiros não traduzem (callback, buffer, thread, socket, stream,",
  "string, array, hash, middleware, request, response, framework, etc.).",
  "Preserve a estrutura markdown exatamente (títulos, listas, tabelas, linhas em branco).",
  "Responda SOMENTE com o markdown traduzido, sem comentários nem cercas de código ao redor.",
}, " ")

local function notify(msg, level) vim.notify(msg, level or vim.log.levels.INFO, { title = "DevDocs pt-BR" }) end

-- Divide em pedaços <= MAX_CHARS cortando só em linhas de título (fora de blocos de código).
local function split_chunks(lines)
  local chunks, cur, size, fence = {}, {}, 0, false
  for _, l in ipairs(lines) do
    if l:match("^```") then fence = not fence end
    if not fence and l:match("^#+ ") and size + #l > MAX_CHARS and #cur > 0 then
      chunks[#chunks + 1] = table.concat(cur, "\n")
      cur, size = {}, 0
    end
    cur[#cur + 1] = l
    size = size + #l + 1
  end
  if #cur > 0 then chunks[#chunks + 1] = table.concat(cur, "\n") end
  return chunks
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
end

---@param force boolean|nil retraduz mesmo com cache
function M.translate_current(force)
  local src = vim.api.nvim_buf_get_name(0)
  if src:sub(1, #DOCS_DIR) ~= DOCS_DIR then
    return notify("esta não é uma página do DevDocs (abra uma com <leader>cK)", vim.log.levels.WARN)
  end
  local rel = src:sub(#DOCS_DIR + 1)
  local dst = CACHE_DIR .. rel
  if not force and vim.uv.fs_stat(dst) then return open_cached(dst) end
  if vim.fn.executable("claude") == 0 then return notify("`claude` (Claude Code CLI) não encontrado", vim.log.levels.ERROR) end

  local chunks = split_chunks(vim.api.nvim_buf_get_lines(0, 0, -1, false))
  local results, done, next_i, failed = {}, 0, 1, false
  notify(("traduzindo %s (%d parte%s)…"):format(rel, #chunks, #chunks > 1 and "s" or ""))

  local function finish()
    vim.fn.mkdir(vim.fn.fnamemodify(dst, ":h"), "p")
    local f = assert(io.open(dst, "w"))
    f:write((table.concat(results, "\n"):gsub("\n*$", "\n")))
    f:close()
    notify("pronto — salvo em cache")
    open_cached(dst)
  end

  local function launch()
    if failed or next_i > #chunks then return end
    local i = next_i
    next_i = next_i + 1
    claude_translate(chunks[i], function(out, err)
      if failed then return end
      if not out then
        failed = true
        return notify("falhou na parte " .. i .. ": " .. (err or "?"), vim.log.levels.ERROR)
      end
      results[i] = (out:gsub("^```%w*\n", ""):gsub("\n```%s*$", "")) -- tira cerca caso o modelo embrulhe
      done = done + 1
      if done == #chunks then finish() else launch() end
    end)
  end
  for _ = 1, math.min(MAX_PARALLEL, #chunks) do launch() end
end

function M.setup()
  vim.api.nvim_create_user_command("DevDocsTranslate", function(o) M.translate_current(o.bang) end,
    { bang = true, desc = "Traduz a página do DevDocs aberta para pt-BR (cache em ~/.cache/devdocs-ptbr)" })
  vim.keymap.set("n", "<leader>cT", function() M.translate_current(false) end, { desc = "Traduzir doc (pt-BR)" })
end

return M
