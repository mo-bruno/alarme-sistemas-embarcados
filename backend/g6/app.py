"""API do backend G6 (Starlette). Rodar:  uvicorn g6.app:cria_app --factory --host 0.0.0.0 --port 8000

Tudo em /api exige o token do login, menos /api/saude e /api/login.
O app (painel no celular ou no PC) so conversa com esta API: nunca com o Adafruit IO direto.
O proprio backend serve o app (a pasta app/ na raiz do repositorio) em /.
"""
import asyncio
import json
import time
from contextlib import asynccontextmanager
from pathlib import Path

from starlette.applications import Starlette
from starlette.concurrency import run_in_threadpool
from starlette.middleware import Middleware
from starlette.middleware.cors import CORSMiddleware
from starlette.responses import JSONResponse
from starlette.routing import Mount, Route
from starlette.staticfiles import StaticFiles

from . import estatisticas
from .adafruit import ClienteMqtt, recupera_historico
from .agente import Agente
from .alertas import Alertas
from .auth import confere, emite_token, usuario_do_token
from .banco import Banco
from .coletor import ZONAS, Coletor
from .comandos import Comandos, publica_rest
from .config import Config, hora_local

VERSAO = "0.1"
PASTA_APP = Path(__file__).resolve().parents[2] / "app"


def estado_atual(banco, cfg, agora, mqtt_conectado=None):
    est, t_est = banco.le_ultimo("estado")
    con, t_con = banco.le_ultimo("conexao")
    # a central esta no ar se mandou qualquer coisa (conexao a cada 20 s, ou um estado) ha pouco
    t_vivo = max((t for t in (t_con, t_est) if t is not None), default=None)
    online = t_vivo is not None and agora - t_vivo <= cfg.online_s
    saida = {"central": None, "fonte": None, "resta_s": None, "primeira_zona": None, "modo_degradado": None,
             "teste": None, "zonas": [], "estado_recebido_em": t_est,
             "idade_estado_s": round(agora - t_est, 1) if t_est else None}
    if est:
        saida.update({"central": est.get("central"), "fonte": "estado", "resta_s": est.get("resta"),
                      "primeira_zona": est.get("primeira") or None, "modo_degradado": bool(est.get("deg")),
                      "teste": bool(est.get("teste"))})
        for i, z in enumerate(est.get("z", [])[:4]):
            saida["zonas"].append({"zona": i + 1, "nome": ZONAS[i + 1], "estado": z.get("e"), "deg": bool(z.get("deg")),
                                   "falha": bool(z.get("f")), "habilitada": bool(z.get("hab")),
                                   "sensor_a": bool(z.get("a")), "sensor_b": bool(z.get("b")), "modo_teste": z.get("t", 0)})
    # o feed conexao chega a cada 20 s com a central: se for mais novo que o ultimo estado, ele manda
    if con and con.get("central") and (t_est is None or t_con > t_est):
        saida["central"], saida["fonte"] = con["central"], "conexao"
    saida["conexao"] = {
        "online": online,
        "ultima_mensagem_s": round(agora - t_vivo, 1) if t_vivo else None,
        "wifi_dbm": con.get("wifi_dbm") if con else None,
        "fpga_respondendo": bool(con.get("fpga")) if con else None,
        "boot": con.get("boot") if con else None,
        "ultimo_reset": con.get("reset") if con else None,
        "fila": con.get("fila") if con else None,
        "perdidos": con.get("perdidos") if con else None,
        "recuperacao_s": con.get("recuperacao_s") if con else None,
    }
    saida["backend_mqtt"] = mqtt_conectado
    return saida


def _num(valor, tipo=float, padrao=None):
    if valor in (None, ""):
        return padrao
    try:
        return tipo(valor)
    except ValueError:
        raise ValueError(f"valor invalido: {valor}")


def _sim(valor):
    return str(valor).lower() in ("1", "true", "sim", "s")


def cria_app(cfg=None, banco=None, publica=None, post_llm=None, alertas=None, iniciar=True, agora=time.time,
             pasta_app=PASTA_APP):
    cfg = cfg or Config.do_ambiente()
    banco = banco or Banco(cfg.banco)
    alertas = alertas or Alertas(cfg)

    def publica_padrao(feed, texto):
        """O comando sai pelo MQTT com QoS 1; com o MQTT do backend caido, pelo HTTP do Adafruit IO."""
        if mqtt.conectado:
            try:
                return mqtt.publica(feed, texto)
            except RuntimeError as e:
                print("MQTT: nao publicou, vai pelo HTTP:", e, flush=True)
        return publica_rest(cfg, feed, texto)

    comandos = Comandos(banco, cfg, publica=publica or publica_padrao, agora=agora)
    coletor = Coletor(banco, cfg, alerta=alertas.envia if (cfg.email_para or cfg.whatsapp) else None,
                      comandos=comandos, agora=agora)

    def historico():
        try:
            n = recupera_historico(cfg, coletor)
            print(f"historico: {n} eventos novos recuperados do Adafruit IO", flush=True)
        except Exception as e:                              # sem internet ou chave errada: segue sem
            print("historico: nao consegui buscar:", e, flush=True)

    mqtt = ClienteMqtt(cfg, coletor, ao_reconectar=historico)

    def ferramentas():
        return {
            "estado_atual": lambda: estado_atual(banco, cfg, agora(), mqtt.conectado),
            "consultar_eventos": lambda zona=None, dias=7, desde=None, ate=None, tipo=None, limite=20:
                estatisticas.consulta_eventos(banco, zona, *estatisticas.periodo(desde, ate, dias, agora()), tipo=tipo,
                                              limite=min(int(limite), 50)),
            "consultar_comandos": lambda limite=10: [
                dict(c, criado_txt=hora_local(c["criado_em"])) for c in comandos.lista(min(int(limite), 30))],
            "calcular_estatisticas": lambda zona=None, dias=7, desde=None, ate=None, incluir_teste=False:
                estatisticas.calcula(banco, zona=zona, desde=desde, ate=ate, dias=dias,
                                     incluir_teste=_sim(incluir_teste), online_s=cfg.online_s, agora=agora()),
        }

    agente = Agente(cfg, ferramentas(), post=post_llm, agora=agora)

    def erro(msg, status):
        return JSONResponse({"erro": msg}, status_code=status)

    def usuario(request):
        h = request.headers.get("authorization", "")
        if not (cfg.segredo_jwt and h.lower().startswith("bearer ")):
            return None
        u = usuario_do_token(h[7:].strip(), cfg.segredo_jwt)
        return u if u in cfg.usuarios else None

    def protegido(f):
        async def envolve(request):
            u = usuario(request)
            if not u:
                return erro("faça login: falta o token ou ele venceu", 401)
            try:
                return await f(request, u)
            except ValueError as e:
                return erro(str(e), 400)
        return envolve

    async def corpo(request):
        try:
            d = await request.json()
        except (ValueError, json.JSONDecodeError):
            raise ValueError("o corpo tem que ser JSON")
        if not isinstance(d, dict):
            raise ValueError("o corpo tem que ser um objeto JSON")
        return d

    # ------------------------------------------------------------------ rotas
    async def saude(request):
        return JSONResponse({"ok": True, "versao": VERSAO, "mqtt": mqtt.conectado, "problemas": cfg.problemas()})

    async def login(request):
        if not cfg.segredo_jwt:
            return erro("login desligado: falta G6_SEGREDO no .env", 503)
        try:
            d = await corpo(request)
        except ValueError as e:
            return erro(str(e), 400)
        nome, senha = str(d.get("usuario", "")), str(d.get("senha", ""))
        if nome not in cfg.usuarios or not confere(senha, cfg.usuarios[nome]):
            await asyncio.sleep(0.5)                    # atrasa quem tenta adivinhar senha
            return erro("usuario ou senha errados", 401)
        return JSONResponse({"token": emite_token(nome, cfg.segredo_jwt, cfg.horas_token),
                             "usuario": nome, "valido_por_s": cfg.horas_token * 3600})

    @protegido
    async def estado(request, u):
        return JSONResponse(estado_atual(banco, cfg, agora(), mqtt.conectado))

    def periodo_da(q):
        """?dias=7 ou ?desde=2026-11-01&ate=2026-11-30 (datas na hora de Brasilia)."""
        return estatisticas.periodo(q.get("desde"), q.get("ate"), _num(q.get("dias"), float, 7), agora())

    @protegido
    async def eventos(request, u):
        q = request.query_params
        desde, ate = periodo_da(q)
        return JSONResponse(estatisticas.consulta_eventos(
            banco, zona=_num(q.get("zona"), int), desde=desde, ate=ate, tipo=q.get("tipo") or None,
            incluir_teste=_sim(q.get("incluir_teste", "1")), limite=_num(q.get("limite"), int, 100)))

    @protegido
    async def incidentes(request, u):
        q = request.query_params
        desde, ate = periodo_da(q)
        return JSONResponse(estatisticas.consulta_incidentes(
            banco, desde=desde, ate=ate, incluir_teste=_sim(q.get("incluir_teste", "1")),
            limite=_num(q.get("limite"), int, 50)))

    @protegido
    async def estat(request, u):
        q = request.query_params
        desde, ate = periodo_da(q)
        return JSONResponse(estatisticas.calcula(
            banco, zona=_num(q.get("zona"), int), desde=desde, ate=ate,
            incluir_teste=_sim(q.get("incluir_teste", "0")), online_s=cfg.online_s, agora=agora()))

    @protegido
    async def novo_comando(request, u):
        d = await corpo(request)
        acao = d.get("acao")
        if acao not in ("armar", "desarmar"):
            return erro("acao tem que ser armar ou desarmar", 400)
        if acao == "desarmar" and not confere(str(d.get("senha", "")), cfg.usuarios.get(u, "")):
            return erro("para desarmar, confirme com a sua senha", 403)
        est = estado_atual(banco, cfg, agora(), mqtt.conectado)
        if not est["conexao"]["online"]:
            return erro("central fora do ar: a ESP32 não manda notícia há mais de "
                        f"{cfg.online_s} s; o comando não chegaria", 503)
        origem = d.get("origem") if d.get("origem") in ("painel", "voz") else "painel"
        c = await run_in_threadpool(comandos.cria, acao, u, origem, d.get("pedido_id") or None)
        return JSONResponse(c, status_code=201 if c["status"] != "erro_envio" else 502)

    @protegido
    async def lista_comandos(request, u):
        return JSONResponse(comandos.lista(_num(request.query_params.get("limite"), int, 20)))

    @protegido
    async def ve_comando(request, u):
        c = comandos.consulta(request.path_params["cmd_id"])
        return JSONResponse(c) if c else erro("comando nao encontrado", 404)

    @protegido
    async def pergunta(request, u):
        d = await corpo(request)
        texto = str(d.get("pergunta", "")).strip()
        if not texto:
            return erro("falta a pergunta", 400)
        if not agente.ligado():
            return erro("agente desligado: falta G6_LLM_URL ou G6_LLM_MODELO no .env", 503)
        try:
            r = await run_in_threadpool(agente.pergunta, texto[:1000], "voz" if d.get("origem") == "voz" else "texto")
        except Exception as e:
            return erro(f"o modelo não respondeu: {e}", 502)
        return JSONResponse(r)

    @asynccontextmanager
    async def ciclo(app):
        for p in cfg.problemas():
            print("AVISO:", p, flush=True)
        if iniciar and cfg.aio_usuario and cfg.aio_chave:
            await run_in_threadpool(historico)
            mqtt.inicia()
        yield
        if iniciar:
            mqtt.para()

    rotas = [
        Route("/api/saude", saude, methods=["GET"]),
        Route("/api/login", login, methods=["POST"]),
        Route("/api/estado", estado, methods=["GET"]),
        Route("/api/eventos", eventos, methods=["GET"]),
        Route("/api/incidentes", incidentes, methods=["GET"]),
        Route("/api/estatisticas", estat, methods=["GET"]),
        Route("/api/comandos", novo_comando, methods=["POST"]),
        Route("/api/comandos", lista_comandos, methods=["GET"]),
        Route("/api/comandos/{cmd_id}", ve_comando, methods=["GET"]),
        Route("/api/agente", pergunta, methods=["POST"]),
    ]
    if Path(pasta_app).is_dir():                    # o app fica em /, depois das rotas da API
        rotas.append(Mount("/", app=StaticFiles(directory=pasta_app, html=True)))

    app = Starlette(
        routes=rotas,
        middleware=[Middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])],
        lifespan=ciclo,
    )
    app.state.banco, app.state.coletor, app.state.comandos, app.state.alertas = banco, coletor, comandos, alertas
    app.state.mqtt, app.state.agente = mqtt, agente
    return app
