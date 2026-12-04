"""Estatisticas: contagens, proporcao de degradados, tempo em falha, disparos por incidente e quedas."""
import json

from conftest import Relogio

from g6 import estatisticas
from g6.coletor import Coletor

T0 = 1_800_000_000.0


def carrega(banco, cfg, eventos, conexoes=()):
    c = Coletor(banco, cfg, agora=Relogio(T0))
    for i, (dt, tipo, zona, inc, teste) in enumerate(eventos):
        c.processa("eventos", json.dumps({"event_id": f"b1-{i + 1}", "incident_id": inc, "seq": i, "hora": T0 + dt,
                                          "espera_ms": 0, "zona": zona, "tipo": tipo, "estado": "-", "deg": 0,
                                          "motivo": "-", "teste": teste}))
    for dt, boot in conexoes:
        c.processa("conexao", json.dumps({"on": 1, "boot": boot, "central": "armada"}), recebido_em=T0 + dt)


def test_contagens_e_proporcao(banco, cfg):
    carrega(banco, cfg, [
        (10, "zona_alarme", 4, "b1-i1", 0), (11, "disparo", 4, "b1-i1", 0), (12, "zona_degradou", 4, "b1-i1", 0),
        (100, "zona_alarme", 4, "b1-i2", 0), (101, "disparo", 4, "b1-i2", 0), (102, "zona_confirmou", 4, "b1-i2", 0),
        (200, "zona_alarme", 1, "b1-i3", 0), (201, "disparo", 1, "b1-i3", 0), (202, "zona_confirmou", 1, "b1-i3", 0),
        (300, "zona_alarme", 4, "b1-i4", 1), (301, "disparo", 4, "b1-i4", 1), (302, "zona_degradou", 4, "b1-i4", 1),
    ])
    r = estatisticas.calcula(banco, dias=1, agora=T0 + 1000)
    z4 = r["zonas"][3]
    assert (z4["alarmes"], z4["confirmados"], z4["degradados"], z4["proporcao_degradados"]) == (2, 1, 1, 0.5)
    assert r["disparos"] == 3 and r["disparos_degradados"] == 1 and r["proporcao_disparos_degradados"] == 0.333
    assert r["zona_mais_degradada"] == 4
    com_teste = estatisticas.calcula(banco, dias=1, incluir_teste=True, agora=T0 + 1000)
    assert com_teste["disparos"] == 4 and com_teste["zonas"][3]["degradados"] == 2
    so_z1 = estatisticas.calcula(banco, zona=1, dias=1, agora=T0 + 1000)
    assert so_z1["disparos"] == 1 and len(so_z1["zonas"]) == 1 and so_z1["zona_mais_degradada"] is None


def test_confirmacao_tardia_nao_conta_segundo_disparo(banco, cfg):
    carrega(banco, cfg, [(1, "zona_alarme", 2, "b1-i1", 0), (2, "disparo", 2, "b1-i1", 0),
                         (3, "zona_alarme", 3, "b1-i1", 0), (4, "zona_confirmou", 2, "b1-i1", 0)])
    assert estatisticas.calcula(banco, dias=1, agora=T0 + 100)["disparos"] == 1


def test_tempo_em_falha(banco, cfg):
    carrega(banco, cfg, [(-500, "zona_falha", 2, "", 0),       # comecou antes do periodo
                         (100, "zona_recuperou", 2, "", 0),
                         (200, "zona_falha", 2, "", 0), (260, "zona_recuperou", 2, "", 0),
                         (900, "zona_falha", 2, "", 0)])        # ainda em falha no fim
    r = estatisticas.calcula(banco, zona=2, desde=T0, ate=T0 + 1000, agora=T0 + 1000)
    assert r["zonas"][0]["tempo_em_falha_s"] == 100 + 60 + 100
    assert r["zonas"][0]["falhas"] == 2


def test_quedas_de_conexao(banco, cfg):
    carrega(banco, cfg, [], conexoes=[(0, 1), (20, 1), (40, 1), (140, 2), (160, 2)])
    r = estatisticas.calcula(banco, desde=T0 - 1, ate=T0 + 200, agora=T0 + 200)
    assert r["conexao"] == {"quedas": 1, "tempo_fora_s": 100.0, "reinicios_esp32": 1, "mensagens": 5,
                            "fora_no_fim_s": 0}
    # a central parou de mandar em T0 + 160 e o periodo vai ate T0 + 400: esta fora ha 240 s
    assert estatisticas.calcula(banco, desde=T0 - 1, ate=T0 + 400)["conexao"]["fora_no_fim_s"] == 240
    assert r["periodo"]["ate_txt"] == "15/01/2027 05:03"          # hora de Brasilia, nao a do servidor


def test_consulta_eventos_filtra(banco, cfg):
    carrega(banco, cfg, [(1, "zona_alarme", 1, "b1-i1", 0), (2, "zona_alarme", 2, "b1-i2", 1),
                         (3, "zona_falha", 2, "", 0)])
    assert [e["event_id"] for e in estatisticas.consulta_eventos(banco, zona=2)] == ["b1-3", "b1-2"]
    assert [e["event_id"] for e in estatisticas.consulta_eventos(banco, incluir_teste=False)] == ["b1-3", "b1-1"]
    assert [e["tipo"] for e in estatisticas.consulta_eventos(banco, tipo="zona_falha")] == ["zona_falha"]
    assert "json" not in estatisticas.consulta_eventos(banco)[0]


def test_incidentes_e_eventos_prontos_para_o_app(banco, cfg):
    carrega(banco, cfg, [(1, "zona_alarme", 4, "b1-i1", 0), (2, "disparo", 4, "b1-i1", 0),
                         (3, "zona_alarme", 1, "b1-i1", 0)])
    inc = estatisticas.consulta_incidentes(banco)[0]
    assert inc["zonas"] == [1, 4] and inc["disparou"] is True and inc["confirmado"] is False
    assert inc["hora_disparo_txt"] == "15/01/2027 05:00:02"
    ev = estatisticas.consulta_eventos(banco, limite=1)[0]
    assert ev["teste"] is False and ev["hora_txt"] == "15/01/2027 05:00:03"


def test_periodo_por_datas_na_hora_de_brasilia():
    import pytest
    # 30/11/2026 00:00 em Brasilia = 03:00 UTC
    assert estatisticas.instante("2026-11-30") == 1796007600.0
    assert estatisticas.instante("2026-11-30", fim=True) == 1796007600.0 + 86399.999
    assert estatisticas.instante("2026-11-30 10:30") == 1796007600.0 + 10.5 * 3600
    assert estatisticas.instante(1234) == 1234.0 and estatisticas.instante("") is None
    assert estatisticas.periodo("2026-11-01", "2026-11-30", agora=T0)[1] == 1796007600.0 + 86399.999
    assert estatisticas.periodo(dias=2, agora=T0) == (T0 - 2 * 86400, T0)
    with pytest.raises(ValueError):
        estatisticas.instante("30/11/2026")
    with pytest.raises(ValueError):
        estatisticas.periodo("2026-12-01", "2026-11-01", agora=T0)
