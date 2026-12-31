-- Faz o clangd sugerir as funcoes do sistema (fork, waitpid, open, write, socket, pthread_create...) e inserir o
-- #include certo ao aceitar, mesmo que o arquivo ainda nao inclua o cabecalho.
--
-- Por que precisa: o clangd so sugere com auto-include o que esta no indice dele, e o indice embutido cobre apenas a
-- biblioteca padrao de C (printf, malloc...), nao o POSIX/Linux. Os simbolos dos cabecalhos incluidos por qualquer
-- arquivo ABERTO entram no indice; entao abrimos, so na memoria do clangd, um arquivo que inclui todos eles.
-- Nada e gravado em disco e nenhum buffer e criado no nvim.
local M = {}

local HEADERS = {
  "aio.h", "arpa/inet.h", "dirent.h", "dlfcn.h", "fcntl.h", "fnmatch.h", "ftw.h", "getopt.h", "glob.h", "grp.h",
  "ifaddrs.h", "langinfo.h", "libgen.h", "mqueue.h", "net/if.h", "netdb.h", "netinet/in.h", "netinet/tcp.h", "poll.h",
  "pthread.h", "pwd.h", "regex.h", "sched.h", "semaphore.h", "signal.h", "spawn.h", "string.h", "strings.h",
  "sys/epoll.h", "sys/eventfd.h", "sys/file.h", "sys/inotify.h", "sys/ioctl.h", "sys/ipc.h", "sys/mman.h",
  "sys/mount.h", "sys/msg.h", "sys/prctl.h", "sys/ptrace.h", "sys/random.h", "sys/resource.h", "sys/select.h",
  "sys/sem.h", "sys/sendfile.h", "sys/shm.h", "sys/signalfd.h", "sys/socket.h", "sys/stat.h", "sys/statvfs.h",
  "sys/syscall.h", "sys/sysinfo.h", "sys/time.h", "sys/timerfd.h", "sys/times.h", "sys/types.h", "sys/uio.h",
  "sys/un.h", "sys/utsname.h", "sys/wait.h", "sys/xattr.h", "syslog.h", "termios.h", "ucontext.h", "unistd.h", "utime.h",
  "sys/event.h", "sys/sysctl.h", -- so no macOS/BSD (kqueue...); cabecalho que nao existe no sistema e ignorado
}

local sdk -- cache

--- macOS: caminho REAL do SDK do Xcode CLT (nil no Linux). O xcrun devolve um link (MacOSX.sdk -> MacOSX27.2.sdk); com o
--- link o clangd nao reconhece os cabecalhos como do sistema e sugere fork() sem inserir o #include (ver plugins/c.lua).
function M.sdk_path()
  if vim.fn.has("mac") == 0 then return nil end
  if not sdk then
    local out = vim.trim(vim.system({ "xcrun", "--show-sdk-path" }, { text = true }):wait().stdout or "")
    sdk = vim.uv.fs_realpath(out) or out
  end
  return sdk ~= "" and sdk or nil
end

--- Onde ficam os cabecalhos do sistema: no macOS nao existe /usr/include, eles vem no SDK.
local function include_dir()
  return (M.sdk_path() or "") .. "/usr/include/"
end

local primed = {} -- id do cliente -> true

local function prime(client, buf)
  if primed[client.id] or not vim.tbl_contains({ "c", "cpp" }, vim.bo[buf].filetype) then return end
  -- sketch Arduino/ESP32: la o sistema nao e Linux
  local dir = vim.fs.dirname(vim.api.nvim_buf_get_name(buf))
  for _, d in ipairs({ dir, client.root_dir }) do
    if #vim.fn.glob(d .. "/*.ino", true, true) > 0 then return end
  end
  local lines, inc = { "#define _GNU_SOURCE" }, include_dir()
  for _, h in ipairs(HEADERS) do
    if vim.uv.fs_stat(inc .. h) then
      lines[#lines + 1] = ("#include <%s> // IWYU pragma: keep"):format(h)
    end
  end
  if #lines == 1 then return end
  primed[client.id] = true
  require("config.clangd_fix").install(client)
  client:notify("textDocument/didOpen", {
    textDocument = {
      uri = vim.uri_from_fname(vim.fn.stdpath("cache") .. "/clangd-posix.c"),
      languageId = "c",
      version = 1,
      text = table.concat(lines, "\n") .. "\n",
    },
  })
end

function M.setup()
  vim.api.nvim_create_autocmd("LspAttach", {
    group = vim.api.nvim_create_augroup("ClangdPosix", { clear = true }),
    callback = function(ev)
      local client = vim.lsp.get_client_by_id(ev.data.client_id)
      if client and client.name == "clangd" then prime(client, ev.buf) end
    end,
  })
end

return M
