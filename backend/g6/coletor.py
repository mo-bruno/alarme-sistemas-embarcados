"""Coletor: recebe as mensagens dos feeds do Adafruit IO e guarda no banco.

Cada mensagem passa por processa(feed, texto). A funcao nao sabe de onde a mensagem veio
(MQTT ao vivo, historico do Adafruit IO ou teste), por isso e a mesma nos tres casos.

Regras do enunciado que moram aqui:
- evento repetido (mesmo event_id) e ignorado: o reenvio da ESP32 nao duplica nada;
- o segundo sensor que confirma atualiza o MESMO incidente, e o disparo conta uma vez so;
- o disparo gera um alerta (e-mail ou WhatsApp), uma vez por incidente.
"""
import json
import time

from .config import hora_local

ZONAS = {1: "hall", 2: "sala", 3: "quarto", 4: "escritório"}
TIPOS_DE_ZONA = ("zona_alarme", "zona_confirmou", "zona_degradou")
CAMPOS_EVENTO = ("event_id", "incident_id", "seq", "hora", "espera_ms", "zona", "tipo", "estado", "deg", "motivo",
                 "teste")


def hora_do_evento(d, recebido_em):
    """A ESP32 manda a hora do evento; sem relogio (hora 0), vale a chegada menos a espera na fila."""
    if d.get("hora"):
        return float(d["hora"])
    return recebido_em - d.get("espera_ms", 0) / 1000.0


def partes_do_id(event_id):
    """'b3-17' -> (3, 17): o boot da ESP32 e a ordem do evento dentro dele."""
    try:
        boot, n = event_id.split("-")
        return int(boot[1:]), int(n)
    except (ValueError, AttributeError):
        return None, None


class Coletor:
    def __init__(self, banco, cfg, alerta=None, comandos=None, agora=time.time):
        self.banco = banco
        self.cfg = cfg
        self.alerta = alerta          # funcao alerta(texto); None = sem alerta
        self.comandos = comandos      # objeto Comandos, para as respostas
        self.agora = agora

    # ------------------------------------------------------------------ entrada
    def processa(self, feed, texto, recebido_em=None):
        """Devolve um resumo do que fez: {'feed', 'ok', 'novo', 'erro'}."""
        recebido_em = self.agora() if recebido_em is None else recebido_em
        try:
            d = json.loads(texto)
            if not isinstance(d, dict):
                raise ValueError("nao e um objeto JSON")
        except (ValueError, TypeError) as e:
            return {"feed": feed, "ok": False, "novo": False, "erro": f"JSON invalido: {e}"}
        if feed == "eventos":
            return self._evento(d, recebido_em)
        if feed == "estado":
            return {"feed": feed, "ok": True, "novo": self.banco.guarda_ultimo("estado", d, recebido_em)}
        if feed == "conexao":
            self.banco.guarda_ultimo("conexao", d, recebido_em)
            novo = self.banco.executa("INSERT OR IGNORE INTO conexoes (recebido_em, boot, ligada_s, reset, json) "
                                      "VALUES (?, ?, ?, ?, ?)", (recebido_em, d.get("boot"), d.get("ligada_s"),
                                                                 d.get("reset"), json.dumps(d))) == 1
            return {"feed": feed, "ok": True, "novo": novo}
        if feed == "resposta":
            mudou = self.comandos.recebe_resposta(d, recebido_em) if self.comandos else False
            return {"feed": feed, "ok": True, "novo": mudou}
        return {"feed": feed, "ok": False, "novo": False, "erro": "feed desconhecido"}

    # ------------------------------------------------------------------ eventos
    def _evento(self, d, recebido_em):
        falta = [c for c in CAMPOS_EVENTO if c not in d]
        if falta:
            return {"feed": "eventos", "ok": False, "novo": False, "erro": "faltam campos: " + ", ".join(falta)}
        hora = hora_do_evento(d, recebido_em)
        boot, ordem = partes_do_id(d["event_id"])
        aviso = None
        # evento e incidente na mesma transacao: ou entram os dois, ou nenhum
        with self.banco.transacao() as con:
            novo = con.execute(
                "INSERT OR IGNORE INTO eventos (event_id, incident_id, boot, ordem, seq, hora_evento, recebido_em, "
                "espera_ms, zona, tipo, estado, deg, motivo, teste, json) "
                "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
                (d["event_id"], d["incident_id"], boot, ordem, d["seq"], hora, recebido_em, d["espera_ms"],
                 d["zona"], d["tipo"], d["estado"], int(bool(d["deg"])), d["motivo"], int(bool(d["teste"])),
                 json.dumps(d, ensure_ascii=False))).rowcount == 1
            if novo and d["incident_id"]:
                aviso = self._atualiza_incidente(con, d, hora)
        # o alerta sai depois da transacao: o banco nunca espera pelo e-mail
        if aviso and self.alerta:
            self.alerta(aviso)
        return {"feed": "eventos", "ok": True, "novo": novo}

    def _atualiza_incidente(self, con, d, hora):
        """Junta o evento no incidente dele. Devolve o texto do alerta, se este evento gera um."""
        iid, tipo, zona = d["incident_id"], d["tipo"], d["zona"]
        con.execute("INSERT OR IGNORE INTO incidentes (incident_id, inicio, zonas) VALUES (?, ?, '')", (iid, hora))
        inc = dict(con.execute("SELECT * FROM incidentes WHERE incident_id = ?", (iid,)).fetchone())
        zonas = {int(z) for z in inc["zonas"].split(",") if z}
        if tipo in TIPOS_DE_ZONA and zona:
            zonas.add(zona)
        inc["zonas"] = ",".join(str(z) for z in sorted(zonas))
        inc["inicio"] = min(inc["inicio"], hora)
        if tipo in ("atraso", "disparo"):
            # a primeira zona e a do PRIMEIRO atraso ou disparo, mesmo que as mensagens cheguem fora de ordem
            primeiro = con.execute("SELECT zona FROM eventos WHERE incident_id = ? AND tipo IN ('atraso', 'disparo') "
                                   "AND zona > 0 ORDER BY ordem LIMIT 1", (iid,)).fetchone()
            inc["primeira_zona"] = primeiro["zona"] if primeiro else inc["primeira_zona"]
        if tipo == "disparo":
            inc["disparou"], inc["hora_disparo"] = 1, hora
        if tipo == "zona_confirmou":
            inc["confirmado"] = 1
        if tipo == "zona_degradou":
            inc["degradado"] = 1
        if tipo == "desarmou":
            inc["fim"] = hora
        if d["teste"]:
            inc["teste"] = 1
        aviso = None
        if inc["disparou"] and not inc["alertado"] and self._recente(inc["hora_disparo"]):
            inc["alertado"] = 1
            if inc["confirmado"] or inc["degradado"]:
                inc["alertado_fim"] = 1            # o alerta do disparo ja diz como terminou
            aviso = texto_disparo(inc)
        elif inc["alertado"] and not inc["alertado_fim"] and tipo in ("zona_confirmou", "zona_degradou"):
            inc["alertado_fim"] = 1
            aviso = texto_conclusao(inc, d)
        con.execute("UPDATE incidentes SET inicio = ?, fim = ?, zonas = ?, primeira_zona = ?, disparou = ?, "
                    "hora_disparo = ?, confirmado = ?, degradado = ?, teste = ?, alertado = ?, alertado_fim = ? "
                    "WHERE incident_id = ?",
                    (inc["inicio"], inc["fim"], inc["zonas"], inc["primeira_zona"], inc["disparou"],
                     inc["hora_disparo"], inc["confirmado"], inc["degradado"], inc["teste"], inc["alertado"],
                     inc["alertado_fim"], iid))
        return aviso

    def _recente(self, hora):
        return hora is not None and self.agora() - hora <= self.cfg.alerta_max_atraso_s


# ---------------------------------------------------------------------- textos dos alertas
def _nome(zona):
    return f"zona {zona} ({ZONAS.get(zona, '?')})" if zona else "central"


def texto_disparo(inc):
    marca = "[TESTE] " if inc["teste"] else ""
    zonas = ", ".join(_nome(int(z)) for z in inc["zonas"].split(",") if z) or _nome(inc["primeira_zona"])
    if inc["confirmado"]:
        situacao = "confirmado pelos dois sensores"
    elif inc["degradado"]:
        situacao = "DEGRADADO: só um sensor acusou (pode ser falha de sensor)"
    else:
        situacao = "aguardando a confirmação do segundo sensor"
    quando = hora_local(inc["hora_disparo"], "%H:%M:%S de %d/%m") if inc["hora_disparo"] else "?"
    return (f"{marca}ALARME G6 DISPAROU às {quando}. Primeira zona: {_nome(inc['primeira_zona'])}. "
            f"Zonas: {zonas}. Situação: {situacao}. Incidente {inc['incident_id']}.")


def texto_conclusao(inc, d):
    marca = "[TESTE] " if inc["teste"] else ""
    if d["tipo"] == "zona_confirmou":
        return f"{marca}Alarme G6, incidente {inc['incident_id']}: {_nome(d['zona'])} confirmada pelos dois sensores."
    return (f"{marca}Alarme G6, incidente {inc['incident_id']}: {_nome(d['zona'])} DEGRADADA, só um sensor acusou. "
            f"Vale conferir o sensor.")
