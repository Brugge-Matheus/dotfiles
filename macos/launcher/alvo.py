"""Alvo de um clique na barra, para os scripts de bin/ (programa, bluetooth).

Um clique na barra so consegue chamar um comando fixo, sem argumentos. Entao o widget grava o alvo no omniwm.store, na forma
"alvo numero" (o numero so muda o valor, para o arquivo ser sempre regravado), e o script le do arquivo dele.
"""
import glob, os, re, struct, time

STORE = os.path.expanduser("~/.local/state/omniwm/shell/*.store")


def read(key, pattern, since):
    for path in glob.glob(STORE):
        if os.path.getmtime(path) < since:
            continue
        data, mark = open(path, "rb").read(), key.encode() + b"\x04"     # chave, tipo texto, tamanho (4 bytes), texto
        at = data.find(mark)
        if at >= 0:
            at += len(mark)
            size, = struct.unpack_from("<I", data, at)
            m = re.fullmatch("(" + pattern + r") \d+", data[at + 4:at + 4 + size].decode("utf-8", "replace"))
            if m:
                return m[1]


def chosen(key, pattern):
    """espera ate 2 s: o OmniWM grava em segundo plano, um pouco depois do clique"""
    start = time.time()
    while time.time() - start < 2:
        found = read(key, pattern, start - 1.5)
        if found:
            return found
        time.sleep(0.05)
    raise SystemExit("nenhum alvo escolhido na barra")
