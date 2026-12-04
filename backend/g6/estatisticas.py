"""Consultas e estatisticas: quem calcula e o backend, nunca o modelo de linguagem.

calcula() devolve, para um periodo e uma zona (ou todas): alarmes, confirmados, degradados,
proporcao de degradados, tempo em falha, disparos (contados por incidente) e quedas de conexao.
"""
import time
from datetime import datetime

from .config import FUSO, hora_local

TIPOS = ("sincronizou", "armou", "desarmou", "atraso", "disparo", "zona_alarme", "zona_confirmou", "zona_degradou",
         "zona_falha", "zona_recuperou", "zona_isolada", "zona_habilitada", "deg_reconhecido", "teste_ligado",
         "teste_desligado", "fpga_mudo", "fpga_voltou")


def instante(valor, fim=False):
    """Segundos desde 1970, ou data 'AAAA-MM-DD' / 'AAAA-MM-DD HH:MM' na hora de Brasilia.

    fim=True com uma data sem hora = o fim daquele dia (para 'ate 30/11' incluir o dia 30)."""
    if valor in (None, ""):
        return None
    try:
        return float(valor)
    except (TypeError, ValueError):
        pass
    texto = str(valor).strip()
    try:
        d = datetime.fromisoformat(texto)
    except ValueError:
        raise ValueError(f"data invalida: {valor} (use AAAA-MM-DD)") from None
    d = d.replace(tzinfo=FUSO) if d.tzinfo is None else d
    return d.timestamp() + (86399.999 if fim and len(texto) == 10 else 0)


def periodo(desde=None, ate=None, dias=None, agora=None):
    """(desde, ate) em segundos. Sem desde: os ultimos 'dias' (padrao 7) ate 'ate' (padrao agora)."""
    agora = time.time() if agora is None else agora
    desde, ate = instante(desde), instante(ate, fim=True)
    ate = agora if ate is None else ate
    if desde is None:
        desde = ate - 86400 * (float(dias) if dias else 7)
    if desde > ate:
        raise ValueError("o inicio do periodo vem depois do fim")
    return desde, ate


def consulta_eventos(banco, zona=None, desde=None, ate=None, tipo=None, incluir_teste=True, limite=100):
    sql, args = "SELECT * FROM eventos WHERE 1 = 1", []
    if zona is not None:
        sql += " AND zona = ?"
        args.append(int(zona))
    if desde is not None:
        sql += " AND hora_evento >= ?"
        args.append(float(desde))
    if ate is not None:
        sql += " AND hora_evento <= ?"
        args.append(float(ate))
    if tipo:
        sql += " AND tipo = ?"
        args.append(tipo)
    if not incluir_teste:
        sql += " AND teste = 0"
    sql += " ORDER BY hora_evento DESC, event_id DESC LIMIT ?"
    args.append(max(1, min(int(limite), 1000)))
    linhas = banco.varios(sql, args)
    for e in linhas:
        e.pop("json", None)
        e["deg"], e["teste"] = bool(e["deg"]), bool(e["teste"])
        e["hora_txt"] = hora_local(e["hora_evento"])          # o modelo de linguagem nao converte hora sozinho
    return linhas


def consulta_incidentes(banco, desde=None, ate=None, incluir_teste=True, limite=50):
    sql, args = "SELECT * FROM incidentes WHERE 1 = 1", []
    if desde is not None:
        sql += " AND inicio >= ?"
        args.append(float(desde))
    if ate is not None:
        sql += " AND inicio <= ?"
        args.append(float(ate))
    if not incluir_teste:
        sql += " AND teste = 0"
    sql += " ORDER BY inicio DESC LIMIT ?"
    args.append(max(1, min(int(limite), 500)))
    linhas = banco.varios(sql, args)
    for i in linhas:
        i["zonas"] = [int(z) for z in i["zonas"].split(",") if z]
        for campo in ("disparou", "confirmado", "degradado", "teste", "alertado", "alertado_fim"):
            i[campo] = bool(i[campo])
        i["inicio_txt"] = hora_local(i["inicio"])
        i["hora_disparo_txt"] = hora_local(i["hora_disparo"]) if i["hora_disparo"] else None
    return linhas


def _tempo_em_falha(banco, zona, desde, ate, incluir_teste):
    """Soma dos intervalos zona_falha -> zona_recuperou dentro do periodo, em segundos."""
    filtro = "" if incluir_teste else " AND teste = 0"
    antes = banco.um("SELECT tipo FROM eventos WHERE zona = ? AND tipo IN ('zona_falha', 'zona_recuperou') "
                     "AND hora_evento < ?" + filtro + " ORDER BY hora_evento DESC LIMIT 1", (zona, desde))
    aberto = desde if antes and antes["tipo"] == "zona_falha" else None
    total = 0.0
    for e in banco.varios("SELECT tipo, hora_evento FROM eventos WHERE zona = ? AND tipo IN ('zona_falha', "
                          "'zona_recuperou') AND hora_evento >= ? AND hora_evento <= ?" + filtro +
                          " ORDER BY hora_evento", (zona, desde, ate)):
        if e["tipo"] == "zona_falha" and aberto is None:
            aberto = e["hora_evento"]
        elif e["tipo"] == "zona_recuperou" and aberto is not None:
            total += e["hora_evento"] - aberto
            aberto = None
    if aberto is not None:
        total += ate - aberto
    return round(total, 1)


def _quedas_de_conexao(banco, desde, ate, limite_s):
    """Buracos maiores que limite_s entre duas mensagens do feed conexao, e reinicios da ESP32."""
    linhas = banco.varios("SELECT recebido_em, boot FROM conexoes WHERE recebido_em >= ? AND recebido_em <= ? "
                          "ORDER BY recebido_em", (desde, ate))
    quedas, fora, reinicios = 0, 0.0, 0
    for a, b in zip(linhas, linhas[1:]):
        buraco = b["recebido_em"] - a["recebido_em"]
        if buraco > limite_s:
            quedas += 1
            fora += buraco
        if b["boot"] is not None and a["boot"] is not None and b["boot"] != a["boot"]:
            reinicios += 1
    # queda que nao acabou dentro do periodo (com o periodo terminando agora: a central esta fora agora)
    fim = ate - linhas[-1]["recebido_em"] if linhas else 0
    return {"quedas": quedas, "tempo_fora_s": round(fora, 1), "reinicios_esp32": reinicios,
            "mensagens": len(linhas), "fora_no_fim_s": round(fim, 1) if fim > limite_s else 0}


def calcula(banco, zona=None, desde=None, ate=None, dias=None, incluir_teste=False, online_s=50, agora=None):
    desde, ate = periodo(desde, ate, dias, agora)
    filtro = "" if incluir_teste else " AND teste = 0"
    zonas = [int(zona)] if zona else [1, 2, 3, 4]
    por_zona = []
    for z in zonas:
        cont = {t: 0 for t in ("zona_alarme", "zona_confirmou", "zona_degradou", "zona_falha", "zona_isolada")}
        for linha in banco.varios("SELECT tipo, COUNT(*) AS n FROM eventos WHERE zona = ? AND hora_evento >= ? "
                                  "AND hora_evento <= ?" + filtro + " GROUP BY tipo", (z, desde, ate)):
            if linha["tipo"] in cont:
                cont[linha["tipo"]] = linha["n"]
        concluidos = cont["zona_confirmou"] + cont["zona_degradou"]
        por_zona.append({
            "zona": z,
            "alarmes": cont["zona_alarme"],
            "confirmados": cont["zona_confirmou"],
            "degradados": cont["zona_degradou"],
            "proporcao_degradados": round(cont["zona_degradou"] / concluidos, 3) if concluidos else None,
            "falhas": cont["zona_falha"],
            "tempo_em_falha_s": _tempo_em_falha(banco, z, desde, ate, incluir_teste),
            "isolamentos": cont["zona_isolada"],
        })
    # disparos contam por incidente: o segundo sensor nao vira um segundo disparo
    sql = "SELECT * FROM incidentes WHERE disparou = 1 AND hora_disparo >= ? AND hora_disparo <= ?" + filtro
    args = [desde, ate]
    incs = banco.varios(sql, args)
    if zona:
        incs = [i for i in incs if str(zona) in i["zonas"].split(",") or i["primeira_zona"] == int(zona)]
    degradados = sum(1 for i in incs if i["degradado"])
    pior = max(por_zona, key=lambda r: r["degradados"]) if por_zona else None
    return {
        "periodo": {"desde": desde, "ate": ate, "desde_txt": hora_local(desde, "%d/%m/%Y %H:%M"),
                    "ate_txt": hora_local(ate, "%d/%m/%Y %H:%M")},
        "incluir_teste": bool(incluir_teste),
        "disparos": len(incs),
        "disparos_degradados": degradados,
        "proporcao_disparos_degradados": round(degradados / len(incs), 3) if incs else None,
        "zona_mais_degradada": pior["zona"] if pior and pior["degradados"] > 0 else None,
        "zonas": por_zona,
        "conexao": _quedas_de_conexao(banco, desde, ate, online_s),
    }
