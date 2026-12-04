"""Pecas comuns dos testes: configuracao falsa, banco em memoria e chamada direta da API (ASGI)."""
import asyncio
import json
import pathlib
import sys

import pytest

RAIZ = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ))

from g6.auth import cria_hash  # noqa: E402
from g6.banco import Banco  # noqa: E402
from g6.config import Config  # noqa: E402

SENHA = "senha-de-teste-123"
HASH = cria_hash(SENHA)


def mensagens_do_firmware():
    """As 157 mensagens que o firmware publicou no teste de rede dele (topico, texto)."""
    saida = []
    for linha in (RAIZ / "testes" / "publicados_firmware.txt").read_text().splitlines():
        topico, texto = linha.split("\t")
        saida.append((topico.rsplit("/", 1)[-1], texto))
    return saida


class Relogio:
    def __init__(self, t):
        self.t = float(t)

    def __call__(self):
        return self.t


@pytest.fixture
def cfg():
    return Config(aio_usuario="usuario_teste", aio_chave="chave", banco=":memory:",
                  segredo_jwt="x" * 40, usuarios={"bruno": HASH},
                  email_para=["grupo@exemplo.com"], llm_url="http://modelo/v1/chat/completions", llm_modelo="m")


@pytest.fixture
def banco():
    return Banco(":memory:")


def chama(app, metodo, caminho, corpo=None, token=None):
    """Faz uma requisicao HTTP direto na aplicacao ASGI, sem rede. Devolve (status, json)."""
    async def roda():
        path, _, qs = caminho.partition("?")
        cab = [(b"host", b"teste")]
        dados = b""
        if corpo is not None:
            dados = json.dumps(corpo).encode()
            cab.append((b"content-type", b"application/json"))
        if token:
            cab.append((b"authorization", f"Bearer {token}".encode()))
        escopo = {"type": "http", "asgi": {"version": "3.0"}, "http_version": "1.1", "method": metodo,
                  "scheme": "http", "path": path, "raw_path": path.encode(), "query_string": qs.encode(),
                  "root_path": "", "headers": cab, "client": ("127.0.0.1", 5000), "server": ("teste", 80)}
        lido = False

        async def recebe():
            nonlocal lido
            if not lido:
                lido = True
                return {"type": "http.request", "body": dados, "more_body": False}
            await asyncio.sleep(3600)

        resp = {"corpo": b""}

        async def envia(msg):
            if msg["type"] == "http.response.start":
                resp["status"] = msg["status"]
            elif msg["type"] == "http.response.body":
                resp["corpo"] += msg.get("body", b"")

        await app(escopo, recebe, envia)
        return resp["status"], (json.loads(resp["corpo"]) if resp["corpo"] else None)
    return asyncio.run(roda())
