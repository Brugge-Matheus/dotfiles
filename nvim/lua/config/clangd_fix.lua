-- Conserta duas falhas das respostas do clangd em C (instalado por config/c_posix.lua, so fora de projetos Arduino):
--   1. Ao aceitar pthread_mutex_t, sigset_t, struct timeval, EINTR... ele insere o cabecalho INTERNO (glibc ou Apple) onde o nome
--      foi declarado (<bits/pthreadtypes.h>), que nao pode ser incluido direto. Aqui vira o publico (<pthread.h>), e nada
--      e inserido se o arquivo ja o inclui. Vale tambem para a acao de codigo "Include <...>".
--   2. Ele nao sugere varias palavras-chave do C (_Thread_local, _Atomic, _Static_assert, typeof...).
local M = {}

-- Internos que nao dizem no proprio texto qual e o publico; os demais trazem "use <x.h> instead" (ver public_header).
local PUBLIC = {
  ["bits/pthreadtypes.h"] = "pthread.h", ["bits/sigthread.h"] = "signal.h", ["bits/sigstack.h"] = "signal.h",
  ["bits/ss_flags.h"] = "signal.h", ["bits/getopt_core.h"] = "unistd.h", ["bits/getopt_ext.h"] = "getopt.h",
  ["bits/local_lim.h"] = "limits.h", ["bits/pthread_stack_min-dynamic.h"] = "limits.h", ["bits/timex.h"] = "sys/timex.h",
  ["bits/poll.h"] = "poll.h", ["bits/wctype-wchar.h"] = "wctype.h", ["bits/stdint-intn.h"] = "stdint.h",
  ["bits/stdint-uintn.h"] = "stdint.h", ["bits/stdint-least.h"] = "stdint.h",
  ["bits/types/FILE.h"] = "stdio.h", ["bits/types/struct_FILE.h"] = "stdio.h",
  ["bits/types/cookie_io_functions_t.h"] = "stdio.h", ["bits/types/error_t.h"] = "errno.h",
  ["bits/types/idtype_t.h"] = "sys/wait.h", ["bits/types/locale_t.h"] = "locale.h", ["bits/types/mbstate_t.h"] = "wchar.h",
  ["bits/types/wint_t.h"] = "wchar.h", ["bits/types/once_flag.h"] = "threads.h", ["bits/types/struct_iovec.h"] = "sys/uio.h",
  ["bits/types/struct_osockaddr.h"] = "sys/socket.h", ["bits/types/struct_rusage.h"] = "sys/resource.h",
  ["bits/types/struct_sched_param.h"] = "sched.h", ["bits/types/struct_timeval.h"] = "sys/time.h",
  ["asm-generic/errno-base.h"] = "errno.h", ["asm-generic/errno.h"] = "errno.h",
  ["asm-generic/ioctl.h"] = "sys/ioctl.h", ["asm-generic/ioctls.h"] = "sys/ioctl.h",
  ["asm-generic/sockios.h"] = "sys/ioctl.h", ["asm-generic/socket.h"] = "sys/socket.h",
  ["linux/prctl.h"] = "sys/prctl.h", ["linux/limits.h"] = "limits.h", ["linux/mount.h"] = "sys/mount.h",
  ["linux/sysinfo.h"] = "sys/sysinfo.h", ["linux/stat.h"] = "sys/stat.h", ["linux/falloc.h"] = "fcntl.h",
  ["linux/close_range.h"] = "unistd.h", ["sys/ucontext.h"] = "ucontext.h", ["sys/syslog.h"] = "syslog.h",
  ["sys/poll.h"] = "poll.h",
}
for _, t in ipairs({ "sigset_t", "sigval_t", "__sigval_t", "__sigset_t", "sigevent_t", "siginfo_t", "sig_atomic_t", "stack_t", "struct_sigstack" }) do
  PUBLIC["bits/types/" .. t .. ".h"] = "signal.h"
end
for _, t in ipairs({ "clock_t", "clockid_t", "time_t", "timer_t", "struct_tm", "struct_timespec", "struct_itimerspec" }) do
  PUBLIC["bits/types/" .. t .. ".h"] = "time.h"
end

-- macOS: os internos da Apple seguem outro padrao (sys/_types/_pid_t.h, _stdio.h, sys/signal.h...)
local MAC = {
  ["sys/signal.h"] = "signal.h", ["sys/errno.h"] = "errno.h", ["sys/fcntl.h"] = "fcntl.h", ["sys/semaphore.h"] = "semaphore.h",
  ["sys/dirent.h"] = "dirent.h", ["sys/spawn.h"] = "spawn.h", ["sys/aio.h"] = "aio.h", ["sys/unistd.h"] = "unistd.h",
  ["sys/stdio.h"] = "stdio.h", ["sys/termios.h"] = "termios.h", ["sys/ttycom.h"] = "sys/ioctl.h", ["sys/filio.h"] = "sys/ioctl.h",
  ["sys/sockio.h"] = "sys/ioctl.h", ["sys/ioccom.h"] = "sys/ioctl.h", ["sys/_select.h"] = "sys/select.h",
  ["sys/_endian.h"] = "arpa/inet.h", ["sys/syslimits.h"] = "limits.h", ["machine/limits.h"] = "limits.h",
  ["net/if_var.h"] = "net/if.h", ["netinet6/in6.h"] = "netinet/in.h", ["arm/_mcontext.h"] = "signal.h", ["arm/types.h"] = "sys/types.h",
  ["pthread/sched.h"] = "sched.h", ["pthread/pthread_impl.h"] = "pthread.h", ["pthread/qos.h"] = "pthread.h",
  ["malloc/_malloc.h"] = "stdlib.h", ["malloc/_malloc_type.h"] = "stdlib.h",
  ["_abort.h"] = "stdlib.h", ["_ctermid.h"] = "unistd.h", ["_locale_posix2008.h"] = "locale.h",
  ["__float_float.h"] = "float.h", ["__stddef_unreachable.h"] = "stddef.h",
  ["_types/_locale_t.h"] = "locale.h", ["_types/_nl_item.h"] = "langinfo.h",
}
-- sys/_types/_NOME.h; os que faltam aqui (pid_t, mode_t, size_t...) saem de <sys/types.h>
local MAC_TYPES = {
  sigset_t = "signal.h", sigaltstack = "signal.h", ucontext = "signal.h", timeval = "sys/time.h", timespec = "time.h",
  time_t = "time.h", clock_t = "time.h", socklen_t = "sys/socket.h", sa_family_t = "sys/socket.h", iovec_t = "sys/uio.h",
  in_addr_t = "netinet/in.h", in_port_t = "netinet/in.h", fd_def = "sys/select.h", fd_set = "sys/select.h",
  s_ifmt = "sys/stat.h", filesec_t = "sys/stat.h", seek_set = "unistd.h", va_list = "stdarg.h", errno_t = "errno.h",
  mbstate_t = "wchar.h", wint_t = "wchar.h", uuid_t = "uuid/uuid.h", mach_port_t = "mach/mach.h", null = "stddef.h",
  offsetof = "stddef.h", ptrdiff_t = "stddef.h", wchar_t = "stddef.h", posix_vdisable = "unistd.h",
  fsblkcnt_t = "sys/statvfs.h", fsfilcnt_t = "sys/statvfs.h", graftdmg_un = "sys/mount.h", mount_t = "sys/mount.h",
}

local function mac_header(h)
  local t = h:match("^sys/_types/_(.+)%.h$")
  return MAC[h] or (t and (MAC_TYPES[t] or "sys/types.h")) or (h:match("^sys/_pthread/") and "pthread.h")
    or h:match("^_([%w]+%.h)$") -- _stdio.h -> stdio.h
end

local KEYWORDS = {
  "_Alignas", "_Alignof", "_Atomic", "_BitInt", "_Bool", "_Complex", "_Generic", "_Noreturn", "_Static_assert",
  "_Thread_local", "alignas", "alignof", "constexpr", "nullptr", "static_assert", "thread_local", "typeof", "typeof_unqual",
}

-- Cabecalho publico de `h`; false = interno sem publico conhecido; nil = `h` nao e interno (nao mexer)
local function public_header(h)
  if PUBLIC[h] ~= nil then return PUBLIC[h] end
  if vim.fn.has("mac") == 1 then return mac_header(h) end
  if not h:match("^bits/") then return nil end
  local f = io.open("/usr/include/" .. h)
  if not f then return nil end -- ex.: os bits/ da libstdc++, que o clangd ja resolve
  local text = f:read("*a"):gsub('[%s"*]+', " ")
  f:close()
  local pub = text:match("[Uu]se <([^>]+)> instead") or text:match("directly;? ?use <([^>]+)>")
    or text:match("[Ii]nclude <([^>]+)> instead")
  PUBLIC[h] = pub or false
  return PUBLIC[h]
end

local function already_included(buf, header)
  for _, l in ipairs(vim.api.nvim_buf_get_lines(buf, 0, 300, false)) do
    if l:match("^%s*#%s*include%s*[<\"]([^>\"]+)") == header then return true end
  end
  return false
end

-- Percorre a resposta trocando os cabecalhos internos em edicoes, titulos e documentacao
local function fix_headers(node, buf)
  for k, v in pairs(node) do
    if type(v) == "table" then
      fix_headers(v, buf)
    elseif type(v) == "string" and (k == "newText" or k == "title" or k == "value") then
      local h = v:match("<([%w_/%-%.]+%.h)>")
      local pub = h and public_header(h)
      if pub ~= nil then
        if k == "newText" and v:match("^%s*#%s*include") then
          node[k] = (pub and not already_included(buf, pub)) and ("#include <%s>\n"):format(pub) or ""
        elseif pub then
          node[k] = v:gsub("<" .. vim.pesc(h) .. ">", "<" .. pub .. ">")
        end
      end
    end
  end
end

local function in_comment_or_string(buf, pos)
  local ok, node = pcall(vim.treesitter.get_node, { bufnr = buf, pos = { pos.line, math.max(pos.character - 1, 0) } })
  local t = ok and node and node:type() or ""
  return t:find("comment") ~= nil or t:find("string") ~= nil or t:find("char") ~= nil
end

local function add_keywords(result, buf, pos)
  local line = vim.api.nvim_buf_get_lines(buf, pos.line, pos.line + 1, false)[1] or ""
  local before, word = line:sub(1, pos.character):match("^(.-)([%a_][%w_]*)$")
  if not word or before:match("[%w%.]$") or before:match("%->%s*$") or before:match("^%s*#") then return result end
  if in_comment_or_string(buf, pos) then return result end
  result = result or { isIncomplete = false, items = {} }
  local items = result.items or result
  local have = {}
  for _, it in ipairs(items) do have[it.filterText or vim.trim(it.label)] = true end
  for _, kw in ipairs(KEYWORDS) do
    if not have[kw] and vim.startswith(kw, word) then
      items[#items + 1] = {
        label = kw, filterText = kw, insertText = kw, sortText = "40" .. kw,
        kind = vim.lsp.protocol.CompletionItemKind.Keyword,
      }
    end
  end
  return result
end

local FIX = { ["textDocument/completion"] = true, ["completionItem/resolve"] = true,
  ["textDocument/codeAction"] = true, ["codeAction/resolve"] = true }

---@param client vim.lsp.Client
function M.install(client)
  local request = client.request
  client.request = function(self, method, params, handler, bufnr)
    if not (handler and FIX[method]) then return request(self, method, params, handler, bufnr) end
    return request(self, method, params, function(err, result, ctx, ...)
      local buf = ctx and ctx.bufnr or vim.api.nvim_get_current_buf()
      -- um erro aqui nunca pode derrubar o autocompletar
      local ok, fixed = pcall(function()
        if err or not vim.api.nvim_buf_is_valid(buf) then return result end
        if type(result) == "table" then fix_headers(result, buf) end
        if method == "textDocument/completion" and vim.bo[buf].filetype == "c" then
          return add_keywords(result, buf, params.position)
        end
        return result
      end)
      return handler(err, ok and fixed or result, ctx, ...)
    end, bufnr)
  end
end

return M
