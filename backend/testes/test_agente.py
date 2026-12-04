"""Agente com um modelo de mentira: chama a ferramenta certa, devolve o numero e nunca executa comando."""
import json

import pytest
from conftest import Relogio

from g6.agente import Agente


class Resp:
    def __init__(self, corpo, status=200):
        self.corpo, self.status_code = corpo, status

    def json(self):
        return self.corpo


def modelo(*mensagens):
    """Devolve um post() que responde, em ordem, as mensagens dadas e guarda o que recebeu."""
    fila, recebido = list(mensagens), []

    def post(url, headers, timeout, json):
        recebido.append(json)
        return Resp({"choices": [{"message": fila.pop(0)}]})
    post.recebido = recebido
    return post


def chamada(nome, args, i="1"):
    return {"role": "assistant", "content": "", "tool_calls": [
        {"id": i, "type": "function", "function": {"name": nome, "arguments": json.dumps(args)}}]}


def test_pergunta_com_estatistica(cfg):
    pedidos = []

    def calcula(zona=None, dias=7, incluir_teste=False):
        pedidos.append((zona, dias, incluir_teste))
        return {"zonas": [{"zona": 4, "degradados": 3}], "zona_mais_degradada": 4}
    post = modelo(chamada("calcular_estatisticas", {"dias": 30}),
                  {"role": "assistant", "content": "Nos últimos 30 dias, a zona 4 degradou 3 vezes."})
    a = Agente(cfg, {"calcular_estatisticas": calcula}, post=post, agora=Relogio(1_800_000_000))
    r = a.pergunta("Qual zona mais entrou em modo degradado no mês?", origem="voz")
    assert pedidos == [(None, 30, False)]
    assert r["resposta"].startswith("Nos últimos 30 dias") and r["ferramentas"] == ["calcular_estatisticas"]
    assert r["proposta"] is None and r["origem"] == "voz"
    volta = post.recebido[1]["messages"][-1]                 # o resultado voltou para o modelo
    assert volta["role"] == "tool" and json.loads(volta["content"])["zona_mais_degradada"] == 4
    assert set(volta) == {"role", "tool_call_id", "content"}  # formato padrao: a OpenAI recusa campo a mais
    assert post.recebido[0]["messages"][1]["content"] == "Agora: 15/01/2027 05:00"   # hora de Brasilia


def test_comando_so_vira_proposta(cfg):
    executou = []
    post = modelo(chamada("propor_comando", {"acao": "desarmar"}),
                  {"role": "assistant", "content": "Confirme o desarme no app."})
    a = Agente(cfg, {"estado_atual": lambda: executou.append(1)}, post=post)
    r = a.pergunta("desarma a casa")
    assert r["proposta"] == {"acao": "desarmar"} and executou == []


def test_ferramenta_desconhecida_e_argumento_errado(cfg):
    post = modelo(chamada("apaga_tudo", {}), chamada("calcular_estatisticas", {"periodo": "mes"}, "2"),
                  {"role": "assistant", "content": "Não consegui."})
    a = Agente(cfg, {"calcular_estatisticas": lambda zona=None, dias=7, incluir_teste=False: {}}, post=post)
    r = a.pergunta("?")
    erros = [json.loads(m["content"]) for m in post.recebido[2]["messages"] if m["role"] == "tool"]
    assert "desconhecida" in erros[0]["erro"] and "argumentos invalidos" in erros[1]["erro"]
    assert r["resposta"] == "Não consegui."


def test_valor_torto_do_modelo_volta_como_erro(cfg):
    post = modelo(chamada("consultar_eventos", {"zona": "todas"}), {"role": "assistant", "content": "ok"})
    a = Agente(cfg, {"consultar_eventos": lambda zona=None, dias=7, tipo=None, limite=20: int(zona)}, post=post)
    assert a.pergunta("?")["resposta"] == "ok"
    assert "argumentos invalidos" in json.loads(post.recebido[1]["messages"][-1]["content"])["erro"]


def test_para_depois_de_quatro_rodadas(cfg):
    post = modelo(*[chamada("estado_atual", {}, str(i)) for i in range(4)])
    r = Agente(cfg, {"estado_atual": lambda: {}}, post=post).pergunta("?")
    assert "Não consegui terminar" in r["resposta"] and len(r["ferramentas"]) == 4


def test_pedido_serve_para_claude_ollama_e_openai(cfg):
    """O Claude 5 recusa temperature abaixo de 1: o pedido leva so o que as tres APIs aceitam."""
    post = modelo({"role": "assistant", "content": "ok"})
    Agente(cfg, {}, post=post).pergunta("?")
    assert set(post.recebido[0]) == {"model", "messages", "tools"}


def test_desligado_sem_modelo(cfg):
    cfg.llm_url = ""
    with pytest.raises(RuntimeError):
        Agente(cfg, {}, post=modelo()).pergunta("?")


def test_erro_do_modelo(cfg):
    def post(url, headers, timeout, json):
        return Resp({}, status=500)
    with pytest.raises(RuntimeError):
        Agente(cfg, {}, post=post).pergunta("?")


def test_ferramentas_da_api_existem_todas(cfg, banco):
    """Toda ferramenta que o modelo conhece tem uma funcao de verdade no backend."""
    from g6.agente import FERRAMENTAS
    from g6.app import cria_app
    app = cria_app(cfg, banco=banco, publica=lambda f, t: None, iniciar=False, agora=Relogio(1_800_000_000))
    nomes = {f["function"]["name"] for f in FERRAMENTAS}
    assert nomes - {"propor_comando"} == set(app.state.agente.ferramentas)
    app.state.comandos.cria("armar", "bruno")
    r = app.state.agente.ferramentas["consultar_comandos"]()
    assert r[0]["usuario"] == "bruno" and r[0]["criado_txt"] == "15/01/2027 05:00:00"
    assert app.state.agente.ferramentas["calcular_estatisticas"](dias="2")["disparos"] == 0
