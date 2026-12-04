"""Comandos de arme e desarme: o backend autoriza, cria o cmd_id e a validade e publica.

Caminho: app -> backend (aqui) -> MQTT, feed comando do Adafruit IO -> ESP32 -> FPGA.
O backend publica pelo MQTT com QoS 1; se o MQTT dele estiver caido, usa o HTTP do Adafruit IO,
que entrega a ESP32 do mesmo jeito (ela assina o feed por MQTT).
A volta vem pelo feed resposta, com o mesmo cmd_id. Ate ela chegar o comando fica
"pendente"; se a validade passar sem resposta, vira "sem_confirmacao".
"""
import json
import secrets
import sqlite3
import time

ACOES = ("armar", "desarmar")
FINAIS = ("aceito", "recusado", "sem_resposta", "vencido", "sem_relogio", "invalido", "ocupado")


def publica_rest(cfg, feed, texto, post=None):
    """Cria um ponto no feed pelo HTTP do Adafruit IO. O valor vai como texto, do jeito que a ESP32 le."""
    if post is None:
        import requests
        post = requests.post
    url = f"{cfg.aio_base}/{cfg.aio_usuario}/feeds/{feed}/data"
    r = post(url, json={"value": texto}, headers={"X-AIO-Key": cfg.aio_chave}, timeout=10)
    if r.status_code >= 300:
        raise RuntimeError(f"Adafruit IO recusou: HTTP {r.status_code}")
    return "http"


class Comandos:
    def __init__(self, banco, cfg, publica=None, agora=time.time):
        self.banco = banco
        self.cfg = cfg
        self.publica = publica if publica else (lambda feed, texto: publica_rest(cfg, feed, texto))
        self.agora = agora

    def cria(self, acao, usuario, origem="painel", pedido_id=None):
        if acao not in ACOES:
            raise ValueError("acao tem que ser armar ou desarmar")
        pedido_id = str(pedido_id)[:64] if pedido_id else None
        agora = self.agora()
        cmd_id = "c-" + secrets.token_hex(6)                # 14 caracteres; o firmware aceita ate 27
        expira = int(agora) + self.cfg.validade_cmd_s
        try:
            self.banco.executa("INSERT INTO comandos (cmd_id, pedido_id, acao, usuario, origem, criado_em, expira, "
                               "status) VALUES (?, ?, ?, ?, ?, ?, ?, 'pendente')",
                               (cmd_id, pedido_id, acao, usuario, origem, agora, expira))
        except sqlite3.IntegrityError:                      # o app repetiu o pedido: devolve o mesmo comando
            existente = self.banco.um("SELECT cmd_id FROM comandos WHERE pedido_id = ?", (pedido_id,))
            if not existente:
                raise
            return self.consulta(existente["cmd_id"])
        texto = json.dumps({"cmd_id": cmd_id, "acao": acao, "expira": expira}, separators=(",", ":"))
        try:
            via = self.publica("comando", texto)
            self.banco.executa("UPDATE comandos SET via = ? WHERE cmd_id = ?", (via, cmd_id))
        except Exception as e:                              # sem internet, chave errada, limite do plano...
            self.banco.executa("UPDATE comandos SET status = 'erro_envio', erro = ? WHERE cmd_id = ?",
                               (str(e)[:200], cmd_id))
        return self.consulta(cmd_id)

    def consulta(self, cmd_id):
        c = self.banco.um("SELECT * FROM comandos WHERE cmd_id = ?", (cmd_id,))
        if not c:
            return None
        if c["status"] == "pendente" and self.agora() > c["expira"] + self.cfg.folga_resposta_s:
            self.banco.executa("UPDATE comandos SET status = 'sem_confirmacao' WHERE cmd_id = ? AND status = 'pendente'",
                               (cmd_id,))
            c["status"] = "sem_confirmacao"
        return c

    def lista(self, limite=20):
        return [self.consulta(c["cmd_id"]) for c in
                self.banco.varios("SELECT cmd_id FROM comandos ORDER BY criado_em DESC, rowid DESC LIMIT ?",
                                  (max(1, min(int(limite), 200)),))]

    def recebe_resposta(self, d, recebido_em):
        """Chamado pelo coletor. Devolve True se a resposta era de um comando nosso.

        Vale tambem para erro_envio: se o HTTP caiu depois de o Adafruit IO receber, a central
        executa e responde, e o que conta e o que a central fez."""
        cmd_id, resultado = d.get("cmd_id"), d.get("resultado")
        if not cmd_id or resultado not in FINAIS:
            return False
        return self.banco.executa(
            "UPDATE comandos SET status = ?, central = ?, repetido = ?, respondido_em = ? "
            "WHERE cmd_id = ? AND status IN ('pendente', 'sem_confirmacao', 'erro_envio')",
            (resultado, d.get("central"), int(bool(d.get("repetido"))), recebido_em, cmd_id)) == 1
