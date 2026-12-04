"""Enche o banco com as 157 mensagens do teste de rede do firmware, como se tivessem chegado agora.

Serve para desenvolver o app sem a central ligada:  python3 ferramentas/carrega_exemplo.py
"""
import json
import pathlib
import sys
import time

RAIZ = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ))

from g6.banco import Banco  # noqa: E402
from g6.coletor import Coletor  # noqa: E402
from g6.config import Config  # noqa: E402


def main():
    cfg = Config.do_ambiente()
    banco = Banco(cfg.banco)
    agora = time.time()
    coletor = Coletor(banco, cfg, agora=lambda: agora)
    linhas = (RAIZ / "testes" / "publicados_firmware.txt").read_text().splitlines()
    novos = 0
    for i, linha in enumerate(linhas):
        topico, texto = linha.split("\t")
        d = json.loads(texto)
        if d.get("hora"):
            d["hora"] = int(agora - 600 + i)         # traz a hora falsa do teste para os ultimos 10 minutos
        r = coletor.processa(topico.rsplit("/", 1)[-1], json.dumps(d), recebido_em=agora - 600 + i)
        novos += r["novo"]
    print(f"{len(linhas)} mensagens, {novos} novas, no banco {cfg.banco}")


if __name__ == "__main__":
    main()
