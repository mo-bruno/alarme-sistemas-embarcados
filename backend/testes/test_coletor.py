"""Coletor contra as mensagens reais do firmware e contra incidentes montados a mao."""
import json

from conftest import Relogio, mensagens_do_firmware

from g6.coletor import Coletor

HORA = 1764640000          # a hora falsa que o teste do firmware usa


def evento(n, tipo, zona=0, inc="", estado="-", deg=0, motivo="-", teste=0, hora=HORA, espera=100):
    return json.dumps({"event_id": f"b2-{n}", "incident_id": inc, "seq": n, "hora": hora, "espera_ms": espera,
                       "zona": zona, "tipo": tipo, "estado": estado, "deg": deg, "motivo": motivo, "teste": teste})


def test_mensagens_do_firmware_entram_todas(banco, cfg):
    alertas = []
    c = Coletor(banco, cfg, alerta=alertas.append, agora=Relogio(HORA + 30))
    msgs = mensagens_do_firmware()
    resultados = [c.processa(feed, texto, recebido_em=HORA + i) for i, (feed, texto) in enumerate(msgs)]
    assert all(r["ok"] for r in resultados), [r for r in resultados if not r["ok"]]
    # 75 mensagens e 70 event_id: o firmware reenviou o b1-30 seis vezes no teste de queda de rede
    assert banco.um("SELECT COUNT(*) AS n FROM eventos")["n"] == 70
    assert banco.um("SELECT COUNT(*) AS n FROM conexoes")["n"] == 55
    est, _ = banco.le_ultimo("estado")
    assert est["central"] in ("desarmada", "armada", "atraso", "disparo") and len(est["z"]) == 4
    inc = banco.um("SELECT * FROM incidentes WHERE incident_id = 'b1-i1'")
    assert inc["zonas"] == "1" and inc["primeira_zona"] == 1
    assert inc["disparou"] == 1 and inc["confirmado"] == 1 and inc["degradado"] == 0
    assert inc["fim"] is not None                     # o desarme fechou o incidente
    assert len(alertas) == 1 and "confirmado pelos dois sensores" in alertas[0]


def test_reenvio_nao_duplica(banco, cfg):
    c = Coletor(banco, cfg, agora=Relogio(HORA))
    msgs = [m for m in mensagens_do_firmware() if m[0] == "eventos"]
    for feed, texto in msgs:
        c.processa(feed, texto)
    segunda = [c.processa(feed, texto)["novo"] for feed, texto in msgs]
    assert not any(segunda)
    assert banco.um("SELECT COUNT(*) AS n FROM eventos")["n"] == 70


def test_hora_sem_relogio_usa_a_espera(banco, cfg):
    c = Coletor(banco, cfg, agora=Relogio(5000))
    c.processa("eventos", evento(1, "sincronizou", hora=0, espera=2500), recebido_em=5000)
    assert banco.um("SELECT hora_evento FROM eventos")["hora_evento"] == 4997.5


def test_disparo_degradado_avisa_duas_vezes_e_conta_um(banco, cfg):
    alertas = []
    c = Coletor(banco, cfg, alerta=alertas.append, agora=Relogio(HORA + 5))
    c.processa("eventos", evento(1, "zona_alarme", 4, "b2-i1", "confirma", motivo="sensor_b"))
    c.processa("eventos", evento(2, "disparo", 4, "b2-i1", "disparo"))
    assert len(alertas) == 1 and "aguardando" in alertas[0] and "zona 4 (escritório)" in alertas[0]
    c.processa("eventos", evento(3, "zona_degradou", 4, "b2-i1", "alarme_deg", deg=1, motivo="sem_confirmacao"))
    assert len(alertas) == 2 and "DEGRADADA" in alertas[1]
    c.processa("eventos", evento(4, "zona_alarme", 1, "b2-i1", "confirma"))
    c.processa("eventos", evento(5, "zona_confirmou", 1, "b2-i1", "alarme"))
    assert len(alertas) == 2                           # o incidente ja avisou o fim
    inc = banco.um("SELECT * FROM incidentes")
    assert inc["zonas"] == "1,4" and inc["disparou"] == 1 and inc["degradado"] == 1 and inc["confirmado"] == 1
    assert banco.um("SELECT COUNT(*) AS n FROM incidentes")["n"] == 1


def test_evento_velho_nao_gera_alerta(banco, cfg):
    alertas = []
    c = Coletor(banco, cfg, alerta=alertas.append, agora=Relogio(HORA + 3600))
    c.processa("eventos", evento(1, "zona_alarme", 2, "b2-i1"))
    c.processa("eventos", evento(2, "disparo", 2, "b2-i1"))
    assert alertas == []
    assert banco.um("SELECT disparou FROM incidentes")["disparou"] == 1


def test_teste_vai_marcado(banco, cfg):
    alertas = []
    c = Coletor(banco, cfg, alerta=alertas.append, agora=Relogio(HORA))
    c.processa("eventos", evento(1, "zona_alarme", 3, "b2-i1", teste=1, motivo="teste_so_a"))
    c.processa("eventos", evento(2, "disparo", 3, "b2-i1", teste=1))
    assert alertas[0].startswith("[TESTE]")


def test_mensagens_ruins(banco, cfg):
    c = Coletor(banco, cfg, agora=Relogio(HORA))
    assert not c.processa("eventos", "{nao e json")["ok"]
    assert not c.processa("eventos", "[1, 2]")["ok"]
    r = c.processa("eventos", json.dumps({"event_id": "b1-1"}))
    assert not r["ok"] and "faltam campos" in r["erro"]
    assert not c.processa("outro", "{}")["ok"]
    assert banco.um("SELECT COUNT(*) AS n FROM eventos")["n"] == 0


def test_estado_mais_velho_nao_sobrescreve(banco, cfg):
    c = Coletor(banco, cfg, agora=Relogio(HORA))
    c.processa("estado", json.dumps({"central": "armada"}), recebido_em=200)
    c.processa("estado", json.dumps({"central": "desarmada"}), recebido_em=100)   # chegou atrasado
    assert banco.le_ultimo("estado")[0]["central"] == "armada"


def test_primeira_zona_vale_mesmo_fora_de_ordem(banco, cfg):
    """O historico e o MQTT podem entregar fora de ordem: vale o primeiro pelo event_id."""
    c = Coletor(banco, cfg, agora=Relogio(HORA))
    c.processa("eventos", evento(7, "disparo", 3, "b2-i1", "disparo"))
    c.processa("eventos", evento(5, "atraso", 1, "b2-i1", "atraso"))
    inc = banco.um("SELECT * FROM incidentes")
    assert inc["primeira_zona"] == 1 and inc["disparou"] == 1


def test_conexao_repetida_nao_duplica(banco, cfg):
    c = Coletor(banco, cfg, agora=Relogio(HORA))
    msg = json.dumps({"on": 1, "boot": 4, "ligada_s": 120, "central": "armada"})
    assert c.processa("conexao", msg, recebido_em=HORA)["novo"]
    assert not c.processa("conexao", msg, recebido_em=HORA + 1)["novo"]      # o historico trouxe de novo
    assert banco.um("SELECT COUNT(*) AS n FROM conexoes")["n"] == 1


def test_texto_do_alerta_na_hora_de_brasilia(banco, cfg):
    alertas = []
    c = Coletor(banco, cfg, alerta=alertas.append, agora=Relogio(HORA))
    c.processa("eventos", evento(1, "disparo", 2, "b2-i1", "disparo"))
    assert "às 22:46:40 de 01/12" in alertas[0]                  # 1764640000 = 02/12/2025 01:46:40 UTC
