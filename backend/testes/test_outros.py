"""Login (hash e token), historico do Adafruit IO, alertas e o servidor de verdade (uvicorn)."""
import json
import socket
import threading
import time

import requests
from conftest import HASH, SENHA, Relogio, mensagens_do_firmware

from g6 import alertas as al
from g6.adafruit import recupera_historico
from g6.app import cria_app
from g6.auth import confere, cria_hash, emite_token, usuario_do_token
from g6.coletor import Coletor


def test_senha_e_token():
    assert confere(SENHA, HASH) and not confere("outra", HASH) and not confere(SENHA, "lixo")
    assert cria_hash("a") != cria_hash("a")                       # sal diferente a cada vez
    t = emite_token("bruno", "s" * 40, horas=1)
    assert usuario_do_token(t, "s" * 40) == "bruno"
    assert usuario_do_token(t, "outro segredo" * 4) is None
    velho = emite_token("bruno", "s" * 40, horas=1, agora=time.time() - 7200)
    assert usuario_do_token(velho, "s" * 40) is None


def test_historico_do_adafruit(banco, cfg):
    eventos = [t for f, t in mensagens_do_firmware() if f == "eventos"]
    registros = [{"value": t, "created_epoch": 1764640000 + i} for i, t in enumerate(eventos)][::-1]  # mais novo primeiro
    pedidos = []

    class R:
        def __init__(self, corpo, status=200):
            self.corpo, self.status_code = corpo, status

        def json(self):
            return self.corpo

    def get(url, headers, timeout, params=None):
        pedidos.append((url, params))
        if url.endswith("/eventos/data"):
            return R(registros)
        if url.endswith("/estado/data/last"):
            return R({"value": json.dumps({"central": "armada", "z": []}), "created_at": "2025-12-02T01:46:40Z"})
        return R({}, 404)
    c = Coletor(banco, cfg, agora=Relogio(1764640000 + 100))
    assert recupera_historico(cfg, c, get=get, agora=1764640000 + 100) == 70      # 75 mensagens, 70 event_id
    assert recupera_historico(cfg, c, get=get, agora=1764640000 + 100) == 0      # de novo: nada novo
    assert pedidos[0][0] == "https://io.adafruit.com/api/v2/usuario_teste/feeds/eventos/data"
    assert pedidos[0][1]["limit"] == 1000 and pedidos[0][1]["start_time"].endswith("Z")
    est, quando = banco.le_ultimo("estado")
    assert est["central"] == "armada" and quando == 1764640000.0
    # processados em ordem: o incidente abriu no zona_alarme, antes do disparo
    assert banco.um("SELECT inicio, hora_disparo FROM incidentes")["inicio"] <= 1764640000 + 75


def test_alertas_email_e_whatsapp(cfg):
    enviados = []

    class SMTP:
        def __init__(self, host, porta, timeout):
            enviados.append(("conecta", host, porta))

        def __enter__(self):
            return self

        def __exit__(self, *a):
            return False

        def starttls(self):
            enviados.append(("tls",))

        def login(self, u, s):
            enviados.append(("login", u))

        def send_message(self, m):
            enviados.append(("envia", m["To"], m["Subject"]))

    class Mod:
        pass
    Mod.SMTP_SSL = Mod.SMTP = SMTP
    cfg.email_smtp, cfg.email_usuario = "smtp.exemplo.com:465", "central@exemplo.com"
    assert al.envia_email(cfg, "ALARME G6 DISPAROU às 10:00. Resto.", smtp=Mod)
    assert ("conecta", "smtp.exemplo.com", 465) in enviados
    assert ("envia", "grupo@exemplo.com", "ALARME G6 DISPAROU às 10:00") in enviados
    cfg.email_smtp = "smtp.exemplo.com:587"
    al.envia_email(cfg, "x", smtp=Mod)
    assert ("tls",) in enviados
    chamadas = []

    class R:
        status_code = 200

    def get(url, params, timeout):
        chamadas.append(params)
        return R()
    cfg.whatsapp = ["+5511999990000:abc", "+5511988887777:def"]
    assert al.envia_whatsapp(cfg, "texto", get=get) == 2
    assert chamadas[0] == {"phone": "+5511999990000", "text": "texto", "apikey": "abc"}
    falhou = al.Alertas(cfg, em_thread=False, email=lambda c, t: 1 / 0, whatsapp=lambda c, t: 2)
    falhou.envia("oi")
    assert falhou.registro[0][1]["email"].startswith("erro") and falhou.registro[0][1]["whatsapp"] == 2


def test_servidor_de_verdade_com_uvicorn(cfg, banco):
    import uvicorn
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0))
        porta = s.getsockname()[1]
    app = cria_app(cfg, banco=banco, publica=lambda f, t: None, iniciar=False)
    servidor = uvicorn.Server(uvicorn.Config(app, host="127.0.0.1", port=porta, log_level="warning"))
    th = threading.Thread(target=servidor.run, daemon=True)
    th.start()
    try:
        for _ in range(100):
            if servidor.started:
                break
            time.sleep(0.05)
        r = requests.get(f"http://127.0.0.1:{porta}/api/saude", timeout=5)
        assert r.status_code == 200 and r.json()["ok"]
        tk = requests.post(f"http://127.0.0.1:{porta}/api/login", json={"usuario": "bruno", "senha": SENHA},
                           timeout=5).json()["token"]
        r = requests.get(f"http://127.0.0.1:{porta}/api/estado", headers={"Authorization": f"Bearer {tk}"}, timeout=5)
        assert r.status_code == 200 and r.json()["conexao"]["online"] is False
        r = requests.options(f"http://127.0.0.1:{porta}/api/estado", timeout=5,
                             headers={"Origin": "http://app", "Access-Control-Request-Method": "GET"})
        assert r.headers.get("access-control-allow-origin") in ("*", "http://app")
    finally:
        servidor.should_exit = True
        th.join(timeout=5)


def test_mqtt_busca_o_historico_so_quando_reconecta(cfg):
    from g6.adafruit import ClienteMqtt
    buscas, assinados = [], []

    class Cliente:
        def subscribe(self, topicos):
            assinados.append(topicos)
    m = ClienteMqtt(cfg, coletor=None, ao_reconectar=lambda: buscas.append(1))
    m._ao_conectar(Cliente(), None, {}, 0, None)
    time.sleep(0.1)
    assert m.conectado and buscas == [] and assinados[0][0] == ("usuario_teste/feeds/eventos", 1)
    m._ao_desconectar(Cliente(), None, {}, 7, None)
    assert not m.conectado
    m._ao_conectar(Cliente(), None, {}, 0, None)                 # voltou depois de cair
    for _ in range(50):
        if buscas:
            break
        time.sleep(0.02)
    assert buscas == [1]
    m._ao_conectar(Cliente(), None, {}, 5, None)                 # recusada: nada muda
    assert m.conexoes == 2


def test_mqtt_publica_com_qos1_e_espera_o_puback(cfg):
    import pytest

    from g6.adafruit import ClienteMqtt
    enviados = []

    class Info:
        def __init__(self, ok):
            self.ok, self.esperou = ok, None

        def wait_for_publish(self, timeout):
            self.esperou = timeout

        def is_published(self):
            return self.ok

    class Cliente:
        ok = True

        def publish(self, topico, texto, qos):
            enviados.append((topico, texto, qos))
            return Info(self.ok)
    m = ClienteMqtt(cfg, coletor=None)
    with pytest.raises(RuntimeError):                       # ainda nao conectou
        m.publica("comando", "{}")
    m.cliente, m.conectado = Cliente(), True
    assert m.publica("comando", '{"cmd_id":"c-1"}') == "mqtt"
    assert enviados == [("usuario_teste/feeds/comando", '{"cmd_id":"c-1"}', 1)]
    m.cliente.ok = False                                    # o broker nao confirmou
    with pytest.raises(RuntimeError):
        m.publica("comando", "{}")


def test_comando_vai_pelo_mqtt_e_cai_para_o_http(cfg, banco, monkeypatch):
    import json as js

    from conftest import chama

    import g6.app as app_mod
    pelo_http = []
    monkeypatch.setattr(app_mod, "publica_rest", lambda c, feed, texto: pelo_http.append(feed) or "http")
    rel = Relogio(1000)
    app = cria_app(cfg, banco=banco, iniciar=False, agora=rel)
    app.state.coletor.processa("conexao", js.dumps({"on": 1, "boot": 1, "ligada_s": 5}), recebido_em=1000)
    tk = chama(app, "POST", "/api/login", {"usuario": "bruno", "senha": SENHA})[1]["token"]
    st, c = chama(app, "POST", "/api/comandos", {"acao": "armar"}, token=tk)     # MQTT do backend caido
    assert st == 201 and c["via"] == "http" and pelo_http == ["comando"]
    app.state.mqtt.conectado = True
    app.state.mqtt.publica = lambda feed, texto: "mqtt"
    st, c = chama(app, "POST", "/api/comandos", {"acao": "armar"}, token=tk)
    assert st == 201 and c["via"] == "mqtt" and pelo_http == ["comando"]
