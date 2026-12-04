"""Comandos: cmd_id, validade, pedido repetido, resposta, prazo vencido e falha no envio."""
import json

import pytest
from conftest import Relogio

from g6.coletor import Coletor
from g6.comandos import Comandos, publica_rest


class Publicador:
    def __init__(self, falha=None):
        self.enviados, self.falha = [], falha

    def __call__(self, feed, texto):
        if self.falha:
            raise RuntimeError(self.falha)
        self.enviados.append((feed, json.loads(texto)))


def test_cria_e_publica(banco, cfg):
    pub, rel = Publicador(), Relogio(1000.4)
    c = Comandos(banco, cfg, publica=pub, agora=rel).cria("armar", "bruno")
    feed, d = pub.enviados[0]
    assert feed == "comando" and d["acao"] == "armar" and d["expira"] == 1030
    assert d["cmd_id"] == c["cmd_id"] and len(d["cmd_id"]) <= 27 and c["status"] == "pendente"


def test_acao_invalida(banco, cfg):
    with pytest.raises(ValueError):
        Comandos(banco, cfg, publica=Publicador()).cria("abrir", "bruno")


def test_pedido_repetido_vira_o_mesmo_comando(banco, cfg):
    pub = Publicador()
    cmds = Comandos(banco, cfg, publica=pub, agora=Relogio(1000))
    a = cmds.cria("desarmar", "bruno", pedido_id="app-7")
    b = cmds.cria("desarmar", "bruno", pedido_id="app-7")
    assert a["cmd_id"] == b["cmd_id"] and len(pub.enviados) == 1


def test_resposta_pelo_coletor(banco, cfg):
    rel = Relogio(1000)
    cmds = Comandos(banco, cfg, publica=Publicador(), agora=rel)
    col = Coletor(banco, cfg, comandos=cmds, agora=rel)
    c = cmds.cria("armar", "bruno")
    r = col.processa("resposta", json.dumps({"cmd_id": c["cmd_id"], "resultado": "recusado", "central": "desarmada",
                                             "repetido": 0, "hora": 1001}))
    assert r["novo"]
    c2 = cmds.consulta(c["cmd_id"])
    assert c2["status"] == "recusado" and c2["central"] == "desarmada"
    # a mesma resposta de novo (repetido = 1) nao muda nada
    assert not col.processa("resposta", json.dumps({"cmd_id": c["cmd_id"], "resultado": "recusado",
                                                    "central": "desarmada", "repetido": 1}))["novo"]
    # resposta de um comando que nao e nosso (manda_comando.py) e ignorada
    assert not col.processa("resposta", json.dumps({"cmd_id": "t-1", "resultado": "aceito"}))["novo"]


def test_sem_resposta_vira_sem_confirmacao_e_resposta_tardia_corrige(banco, cfg):
    rel = Relogio(1000)
    cmds = Comandos(banco, cfg, publica=Publicador(), agora=rel)
    c = cmds.cria("armar", "bruno")
    rel.t = 1000 + 30 + 4
    assert cmds.consulta(c["cmd_id"])["status"] == "pendente"
    rel.t = 1000 + 30 + 6
    assert cmds.consulta(c["cmd_id"])["status"] == "sem_confirmacao"
    assert cmds.recebe_resposta({"cmd_id": c["cmd_id"], "resultado": "aceito", "central": "armada"}, rel.t)
    assert cmds.consulta(c["cmd_id"])["status"] == "aceito"


def test_falha_no_envio(banco, cfg):
    c = Comandos(banco, cfg, publica=Publicador(falha="HTTP 429"), agora=Relogio(1000)).cria("armar", "bruno")
    assert c["status"] == "erro_envio" and "429" in c["erro"]


def test_publica_rest_monta_o_pedido_do_adafruit(cfg):
    pedidos = []

    class Resp:
        status_code = 200

    def post(url, json, headers, timeout):
        pedidos.append((url, json, headers))
        return Resp()
    publica_rest(cfg, "comando", '{"cmd_id":"c-1"}', post=post)
    url, corpo, cab = pedidos[0]
    assert url == "https://io.adafruit.com/api/v2/usuario_teste/feeds/comando/data"
    assert corpo == {"value": '{"cmd_id":"c-1"}'} and cab == {"X-AIO-Key": "chave"}
    Resp.status_code = 429
    with pytest.raises(RuntimeError):
        publica_rest(cfg, "comando", "{}", post=post)


def test_resposta_depois_de_erro_no_envio(banco, cfg):
    """O HTTP caiu depois de o Adafruit IO receber: a central executa e o status segue a central."""
    cmds = Comandos(banco, cfg, publica=Publicador(falha="tempo esgotado"), agora=Relogio(1000))
    c = cmds.cria("armar", "bruno")
    assert c["status"] == "erro_envio"
    assert cmds.recebe_resposta({"cmd_id": c["cmd_id"], "resultado": "aceito", "central": "armada"}, 1002)
    assert cmds.consulta(c["cmd_id"])["status"] == "aceito"


def test_lista_do_mais_novo(banco, cfg):
    rel = Relogio(1000)
    cmds = Comandos(banco, cfg, publica=Publicador(), agora=rel)
    a = cmds.cria("armar", "bruno")
    rel.t = 2000
    b = cmds.cria("desarmar", "bruno")
    lista = cmds.lista()
    assert [x["cmd_id"] for x in lista] == [b["cmd_id"], a["cmd_id"]]
    assert lista[1]["status"] == "sem_confirmacao"                  # o velho venceu sem resposta


def test_guarda_por_onde_saiu(banco, cfg):
    c = Comandos(banco, cfg, publica=lambda feed, texto: "mqtt", agora=Relogio(1000)).cria("armar", "bruno")
    assert c["via"] == "mqtt" and c["status"] == "pendente"
