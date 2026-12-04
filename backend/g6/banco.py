"""Banco do historico: um arquivo SQLite.

Quatro tabelas: eventos (o que a ESP32 publicou, sem repeticao), incidentes (um por
disparo, montado a partir dos eventos), comandos (pedidos de arme e desarme) e conexoes
(o feed conexao, para medir quedas). A tabela ultimo guarda o ultimo estado recebido.
"""
import json
import sqlite3
import threading
from contextlib import contextmanager

ESQUEMA = """
CREATE TABLE IF NOT EXISTS eventos (
    event_id     TEXT PRIMARY KEY,      -- b<boot>-<n>: nunca se repete
    incident_id  TEXT,
    boot         INTEGER,
    ordem        INTEGER,               -- o <n> do event_id: ordem exata dentro do boot
    seq          INTEGER,
    hora_evento  REAL,                  -- segundos desde 1970, hora em que aconteceu
    recebido_em  REAL,                  -- hora em que o backend (ou o Adafruit IO) recebeu
    espera_ms    INTEGER,
    zona         INTEGER,               -- 0 = central
    tipo         TEXT,
    estado       TEXT,
    deg          INTEGER,
    motivo       TEXT,
    teste        INTEGER,
    json         TEXT
);
CREATE INDEX IF NOT EXISTS eventos_hora ON eventos (hora_evento);
CREATE INDEX IF NOT EXISTS eventos_incidente ON eventos (incident_id);

CREATE TABLE IF NOT EXISTS incidentes (
    incident_id   TEXT PRIMARY KEY,
    inicio        REAL,
    fim           REAL,
    zonas         TEXT,                 -- "1,4": zonas que alarmaram
    primeira_zona INTEGER,
    disparou      INTEGER DEFAULT 0,
    hora_disparo  REAL,
    confirmado    INTEGER DEFAULT 0,    -- alguma zona confirmou com os dois sensores
    degradado     INTEGER DEFAULT 0,    -- alguma zona terminou degradada
    teste         INTEGER DEFAULT 0,
    alertado      INTEGER DEFAULT 0,    -- alerta do disparo ja saiu
    alertado_fim  INTEGER DEFAULT 0     -- alerta da confirmacao ou degradacao ja saiu
);

CREATE TABLE IF NOT EXISTS comandos (
    cmd_id        TEXT PRIMARY KEY,
    pedido_id     TEXT UNIQUE,          -- chave do app: o mesmo pedido nao vira dois comandos
    acao          TEXT,
    usuario       TEXT,
    origem        TEXT,                 -- painel ou voz
    criado_em     REAL,
    expira        REAL,
    status        TEXT,                 -- pendente, aceito, recusado, sem_confirmacao, ...
    via           TEXT,                 -- mqtt (normal) ou http (reserva, com o MQTT do backend caido)
    central       TEXT,
    repetido      INTEGER,
    respondido_em REAL,
    erro          TEXT
);

CREATE TABLE IF NOT EXISTS conexoes (
    recebido_em REAL,
    boot        INTEGER,
    ligada_s    INTEGER,                -- boot + ligada_s identificam a mensagem: o historico nao duplica
    reset       TEXT,
    json        TEXT
);
CREATE INDEX IF NOT EXISTS conexoes_hora ON conexoes (recebido_em);
CREATE UNIQUE INDEX IF NOT EXISTS conexoes_unica ON conexoes (boot, ligada_s);

CREATE TABLE IF NOT EXISTS ultimo (
    chave       TEXT PRIMARY KEY,       -- estado ou conexao
    json        TEXT,
    recebido_em REAL
);
"""


class Banco:
    """Uma conexao so, protegida por uma trava: o coletor (thread do MQTT) e a API usam juntos."""

    def __init__(self, caminho):
        self.con = sqlite3.connect(caminho, check_same_thread=False, isolation_level=None)
        self.con.row_factory = sqlite3.Row
        self.trava = threading.RLock()
        with self.trava:
            if caminho != ":memory:":
                self.con.execute("PRAGMA journal_mode=WAL")
            self.con.executescript(ESQUEMA)

    def executa(self, sql, args=()):
        """INSERT/UPDATE/DELETE; devolve quantas linhas mudaram."""
        with self.trava:
            return self.con.execute(sql, args).rowcount

    def um(self, sql, args=()):
        with self.trava:
            linha = self.con.execute(sql, args).fetchone()
        return dict(linha) if linha else None

    def varios(self, sql, args=()):
        with self.trava:
            return [dict(linha) for linha in self.con.execute(sql, args).fetchall()]

    @contextmanager
    def transacao(self):
        with self.trava:
            self.con.execute("BEGIN")
            try:
                yield self.con
            except Exception:
                self.con.execute("ROLLBACK")
                raise
            self.con.execute("COMMIT")

    # ---- atalhos da tabela ultimo
    def guarda_ultimo(self, chave, dados, recebido_em):
        """Guarda se for mais novo que o que ja esta la. Devolve True se guardou."""
        mudou = self.executa("INSERT INTO ultimo (chave, json, recebido_em) VALUES (?, ?, ?) "
                             "ON CONFLICT (chave) DO UPDATE SET json = excluded.json, "
                             "recebido_em = excluded.recebido_em WHERE excluded.recebido_em >= ultimo.recebido_em",
                             (chave, json.dumps(dados, ensure_ascii=False), recebido_em))
        return mudou == 1

    def le_ultimo(self, chave):
        linha = self.um("SELECT json, recebido_em FROM ultimo WHERE chave = ?", (chave,))
        if not linha:
            return None, None
        return json.loads(linha["json"]), linha["recebido_em"]
