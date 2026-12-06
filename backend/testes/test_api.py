"""A API inteira, chamada direto (sem rede): login, estado, comandos, estatisticas e agente."""
import json

from conftest import RAIZ, SENHA, Relogio, chama, chama_bruto, mensagens_do_firmware

from g6.alertas import Alertas
from g6.app import cria_app

HORA = 1764640000
PAGINA = RAIZ.parent / "app" / "index.html"


class Pub:
    def __init__(self):
        self.enviados = []

    def __call__(self, feed, texto):
        self.enviados.append((feed, json.loads(texto)))


def monta(cfg, banco, rel=None, post_llm=None):
    rel = rel or Relogio(HORA + 60)
    pub = Pub()
    app = cria_app(cfg, banco=banco, publica=pub, post_llm=post_llm, iniciar=False, agora=rel,
                   alertas=Alertas(cfg, em_thread=False, email=lambda c, t: True, whatsapp=lambda c, t: 0))
    return app, pub, rel


def entra(app):
    st, r = chama(app, "POST", "/api/login", {"usuario": "bruno", "senha": SENHA})
    assert st == 200
    return r["token"]


def test_saude_e_login(cfg, banco):
    app, _, _ = monta(cfg, banco)
    st, r = chama(app, "GET", "/api/saude")
    assert st == 200 and r["ok"] and r["mqtt"] is False
    assert chama(app, "POST", "/api/login", {"usuario": "bruno", "senha": "errada"})[0] == 401
    assert chama(app, "POST", "/api/login", {"usuario": "ninguem", "senha": SENHA})[0] == 401
    assert chama(app, "GET", "/api/estado")[0] == 401
    assert chama(app, "GET", "/api/estado", token="lixo")[0] == 401
    assert chama(app, "GET", "/api/estado", token=entra(app))[0] == 200


def test_painel_em_raiz_sem_mudar_a_api(cfg, banco):
    """O backend serve a pasta app/ em / (#28), e as rotas /api continuam iguais e protegidas."""
    app, _, _ = monta(cfg, banco)
    st, cab, corpo = chama_bruto(app, "GET", "/")
    assert st == 200 and cab["content-type"].startswith("text/html")
    assert corpo == PAGINA.read_bytes()
    st, r = chama(app, "GET", "/api/saude")
    assert st == 200 and r["ok"] is True and set(r) == {"ok", "versao", "mqtt", "problemas"}
    assert chama(app, "GET", "/api/estado")[0] == 401
    # a pasta app/ nao entrega arquivo de fora dela, como o .env do backend
    st, _, corpo = chama_bruto(app, "GET", "/../backend/.env.exemplo")
    assert st == 404 and b"G6_SEGREDO" not in corpo


def test_sem_a_pasta_app_a_api_continua(cfg, banco, tmp_path):
    app = cria_app(cfg, banco=banco, publica=Pub(), iniciar=False, pasta_app=tmp_path / "nao_existe")
    assert chama(app, "GET", "/api/saude")[0] == 200
    assert chama_bruto(app, "GET", "/")[0] == 404


def test_estado_com_as_mensagens_do_firmware(cfg, banco):
    app, _, rel = monta(cfg, banco)
    col = app.state.coletor
    for i, (feed, texto) in enumerate(mensagens_do_firmware()):
        col.processa(feed, texto, recebido_em=HORA + i * 0.1)
    rel.t = HORA + 30
    st, r = chama(app, "GET", "/api/estado", token=entra(app))
    assert st == 200 and r["conexao"]["online"] is True
    assert len(r["zonas"]) == 4 and r["zonas"][0]["nome"] == "hall"
    rel.t = HORA + 600
    assert chama(app, "GET", "/api/estado", token=entra(app))[1]["conexao"]["online"] is False
    st, inc = chama(app, "GET", "/api/incidentes?dias=3650", token=entra(app))
    assert st == 200 and inc[0]["incident_id"] == "b1-i1"
    st, ev = chama(app, "GET", "/api/eventos?zona=1&dias=3650&limite=5", token=entra(app))
    assert st == 200 and 0 < len(ev) <= 5 and all(e["zona"] == 1 for e in ev)
    st, es = chama(app, "GET", "/api/estatisticas?dias=3650", token=entra(app))
    assert st == 200 and es["disparos"] == 1 and es["zonas"][0]["confirmados"] == 1
    assert chama(app, "GET", "/api/eventos?zona=um", token=entra(app))[0] == 400
    # periodo por datas, na hora de Brasilia: o disparo foi em 01/12/2025 as 22:46 (02/12 01:46 UTC)
    q = "/api/estatisticas?desde=2025-12-01&ate=2025-12-01"
    assert chama(app, "GET", q, token=entra(app))[1]["disparos"] == 1
    assert chama(app, "GET", "/api/estatisticas?desde=2025-12-02&ate=2025-12-03", token=entra(app))[1]["disparos"] == 0
    assert chama(app, "GET", "/api/incidentes?desde=2025-12-01&ate=2025-12-01", token=entra(app))[1][0]["zonas"] == [1]
    assert chama(app, "GET", "/api/estatisticas?desde=01/12/2025", token=entra(app))[0] == 400


def test_comando_completo(cfg, banco):
    app, pub, rel = monta(cfg, banco)
    tk = entra(app)
    # sem noticia da central: recusa antes de mandar
    st, r = chama(app, "POST", "/api/comandos", {"acao": "armar"}, token=tk)
    assert st == 503 and pub.enviados == []
    app.state.coletor.processa("conexao", json.dumps({"on": 1, "boot": 1, "central": "desarmada"}), recebido_em=rel.t)
    st, c = chama(app, "POST", "/api/comandos", {"acao": "armar", "pedido_id": "app-1"}, token=tk)
    assert st == 201 and c["status"] == "pendente" and pub.enviados[0][1]["cmd_id"] == c["cmd_id"]
    # resposta da ESP32 pelo feed
    app.state.coletor.processa("resposta", json.dumps({"cmd_id": c["cmd_id"], "resultado": "aceito",
                                                       "central": "armada", "repetido": 0}))
    st, c2 = chama(app, "GET", f"/api/comandos/{c['cmd_id']}", token=tk)
    assert st == 200 and c2["status"] == "aceito" and c2["central"] == "armada"
    assert chama(app, "GET", "/api/comandos/c-naoexiste", token=tk)[0] == 404
    # desarmar pede a senha de novo
    assert chama(app, "POST", "/api/comandos", {"acao": "desarmar"}, token=tk)[0] == 403
    assert chama(app, "POST", "/api/comandos", {"acao": "desarmar", "senha": "errada"}, token=tk)[0] == 403
    st, d = chama(app, "POST", "/api/comandos", {"acao": "desarmar", "senha": SENHA, "origem": "voz"}, token=tk)
    assert st == 201 and d["origem"] == "voz" and pub.enviados[-1][1]["acao"] == "desarmar"
    assert chama(app, "POST", "/api/comandos", {"acao": "abrir"}, token=tk)[0] == 400
    # historico de comandos, do mais novo para o mais velho
    st, lista = chama(app, "GET", "/api/comandos?limite=5", token=tk)
    assert st == 200 and [x["acao"] for x in lista] == ["desarmar", "armar"] and lista[1]["status"] == "aceito"
    assert chama(app, "GET", "/api/comandos")[0] == 401


def test_estado_tem_o_que_a_tela_estado_le(cfg, banco):
    """Contrato com app/estado.js (#30): os campos que a tela le de /api/estado."""
    app, _, _ = monta(cfg, banco)
    for i, (feed, texto) in enumerate(mensagens_do_firmware()):
        app.state.coletor.processa(feed, texto, recebido_em=HORA + i * 0.1)
    r = chama(app, "GET", "/api/estado", token=entra(app))[1]
    assert {"central", "resta_s", "primeira_zona", "modo_degradado", "teste", "zonas", "idade_estado_s",
            "conexao", "backend_mqtt"} <= set(r)
    assert {"online", "ultima_mensagem_s", "wifi_dbm", "fpga_respondendo", "fila"} <= set(r["conexao"])
    assert len(r["zonas"]) == 4 and all(
        {"zona", "nome", "estado", "deg", "falha", "habilitada", "sensor_a", "sensor_b", "modo_teste"} <= set(z)
        for z in r["zonas"])


def test_estado_recente_tambem_conta_como_no_ar(cfg, banco):
    """Sem a mensagem de conexao, um estado de agora mostra que a central esta no ar."""
    app, _, rel = monta(cfg, banco)
    app.state.coletor.processa("estado", json.dumps({"central": "armada", "z": []}), recebido_em=rel.t - 5)
    st, r = chama(app, "GET", "/api/estado", token=entra(app))
    assert r["central"] == "armada" and r["conexao"]["online"] is True and r["conexao"]["ultima_mensagem_s"] == 5


def test_agente_pela_api(cfg, banco):
    def post(url, headers, timeout, json):
        class R:
            status_code = 200

            def json(self):
                return {"choices": [{"message": {"role": "assistant", "content": "A central está desarmada."}}]}
        return R()
    app, _, _ = monta(cfg, banco, post_llm=post)
    tk = entra(app)
    st, r = chama(app, "POST", "/api/agente", {"pergunta": "como está a casa?", "origem": "voz"}, token=tk)
    assert st == 200 and r["resposta"] == "A central está desarmada." and r["origem"] == "voz"
    assert chama(app, "POST", "/api/agente", {"pergunta": " "}, token=tk)[0] == 400
    cfg.llm_url = ""
    assert chama(app, "POST", "/api/agente", {"pergunta": "oi"}, token=tk)[0] == 503


def test_disparo_gera_alerta_pela_api(cfg, banco):
    app, _, rel = monta(cfg, banco, rel=Relogio(HORA + 5))
    for feed, texto in mensagens_do_firmware():
        app.state.coletor.processa(feed, texto)
    reg = app.state.alertas.registro
    assert len(reg) == 1 and "DISPAROU" in reg[0][0] and reg[0][1] == {"email": True, "whatsapp": 0}
