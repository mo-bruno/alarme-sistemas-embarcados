#!/usr/bin/env python3
# manda_comando.py
# Pede ARME ou DESARME pelo Adafruit IO, do jeito que o backend vai fazer, e espera
# a resposta da ESP32. Serve para testar a ponta a ponta sem backend e sem app.
#
#   python3 manda_comando.py armar
#   python3 manda_comando.py desarmar
#
# O usuario e a chave sao lidos do alarme_esp32/segredos.h (nada de chave aqui dentro).
# So usa a biblioteca padrao do Python.
import json
import os
import pathlib
import re
import sys
import time
import urllib.error
import urllib.request

BASE = os.environ.get("AIO_BASE", "https://io.adafruit.com/api/v2")   # da para trocar num teste


def segredos():
    arq = pathlib.Path(__file__).resolve().parent.parent / "alarme_esp32" / "segredos.h"
    if not arq.exists():
        sys.exit("Nao achei o %s. Copie o segredos_exemplo.h e preencha." % arq)
    txt = arq.read_text(encoding="utf-8", errors="replace")

    def pega(nome):
        m = re.search(r'^\s*#define\s+%s\s+"([^"]*)"' % nome, txt, re.M)
        return m.group(1) if m else ""

    return pega("AIO_USUARIO"), pega("AIO_CHAVE")


def chama(metodo, url, chave, corpo=None):
    dados = json.dumps(corpo).encode() if corpo is not None else None
    req = urllib.request.Request(url, data=dados, method=metodo,
                                 headers={"X-AIO-Key": chave, "Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=10) as r:
        return json.loads(r.read().decode())


def main():
    if len(sys.argv) != 2 or sys.argv[1] not in ("armar", "desarmar"):
        sys.exit("uso: python3 manda_comando.py armar|desarmar")
    usuario, chave = segredos()
    if not usuario or not chave:
        sys.exit("O segredos.h esta sem AIO_USUARIO ou AIO_CHAVE.")

    agora = int(time.time())
    pedido = {"cmd_id": "t-%d" % agora, "acao": sys.argv[1], "expira": agora + 30}
    texto = json.dumps(pedido, separators=(",", ":"))
    try:
        # o valor vai como texto: o Adafruit IO guarda e repassa do jeito que chegou
        chama("POST", "%s/%s/feeds/comando/data" % (BASE, usuario), chave, {"value": texto})
    except urllib.error.HTTPError as e:
        sys.exit("O Adafruit IO recusou o pedido: HTTP %d %s" % (e.code, e.reason))
    print("pedido enviado: ", texto)

    for _ in range(10):                       # espera a resposta da ESP32 por 10 s
        time.sleep(1)
        try:
            ultimo = chama("GET", "%s/%s/feeds/resposta/data/last" % (BASE, usuario), chave)
            resposta = json.loads(ultimo["value"])
        except (urllib.error.HTTPError, ValueError, KeyError, TypeError):
            continue
        if isinstance(resposta, dict) and resposta.get("cmd_id") == pedido["cmd_id"]:
            print("resposta:       ", json.dumps(resposta, separators=(",", ":")))
            print("RESULTADO:", resposta.get("resultado"), "| central:", resposta.get("central"))
            return
    print("Sem resposta em 10 s. A ESP32 esta conectada? Veja o feed conexao.")
    sys.exit(1)


if __name__ == "__main__":
    main()
