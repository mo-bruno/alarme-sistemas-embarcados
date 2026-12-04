"""Configuracao do backend, lida do ambiente.

Tudo que e segredo (chave do Adafruit IO, senhas, chave do modelo) vem do arquivo .env,
que fica fora do GitHub. O .env.exemplo mostra cada variavel.
"""
import os
from dataclasses import dataclass, field
from datetime import datetime, timedelta, timezone

try:                                    # o .env e opcional: as variaveis tambem podem vir do sistema
    from dotenv import load_dotenv
    load_dotenv()
except ImportError:
    pass


# Hora de Brasilia (sem horario de verao desde 2019). Os textos de alerta e do agente usam
# este fuso mesmo quando o servidor roda em UTC (o que e comum na nuvem).
FUSO = timezone(timedelta(hours=-3), "BRT")


def hora_local(t, formato="%d/%m/%Y %H:%M:%S"):
    return datetime.fromtimestamp(t, FUSO).strftime(formato)


def _lista(valor):
    return [x.strip() for x in (valor or "").split(",") if x.strip()]


def _usuarios(valor):
    """'bruno:pbkdf2_sha256$...;caue:pbkdf2_sha256$...' -> {'bruno': 'pbkdf2...', ...}"""
    saida = {}
    for item in (valor or "").split(";"):
        if ":" in item:
            nome, hash_ = item.split(":", 1)
            if nome.strip() and hash_.strip():
                saida[nome.strip()] = hash_.strip()
    return saida


@dataclass
class Config:
    # Adafruit IO: o mesmo usuario e a mesma chave da ESP32
    aio_usuario: str = ""
    aio_chave: str = ""
    aio_base: str = "https://io.adafruit.com/api/v2"
    mqtt_host: str = "io.adafruit.com"
    mqtt_porta: int = 8883
    # banco: um arquivo SQLite
    banco: str = "g6.sqlite3"
    # login do app
    segredo_jwt: str = ""
    usuarios: dict = field(default_factory=dict)
    horas_token: int = 12
    # comandos e conexao
    validade_cmd_s: int = 30            # o firmware aceita ate 300 s
    folga_resposta_s: int = 5           # depois da validade, mais isso sem resposta = sem_confirmacao
    online_s: int = 50                  # conexao sem mensagem por 50 s = central fora do ar
    # alertas
    alerta_max_atraso_s: int = 600      # evento mais velho que isso (recuperado depois) nao gera alerta
    email_smtp: str = ""                # host:porta, ex. smtp.gmail.com:465
    email_usuario: str = ""
    email_senha: str = ""
    email_para: list = field(default_factory=list)
    whatsapp: list = field(default_factory=list)   # ["+5511999999999:chave_callmebot", ...]
    # agente: qualquer API compativel com a da OpenAI (Ollama em /v1, Azure, ...)
    llm_url: str = ""                   # URL completa do chat/completions
    llm_modelo: str = ""
    llm_chave: str = ""

    @classmethod
    def do_ambiente(cls):
        e = os.environ.get
        return cls(
            aio_usuario=e("G6_AIO_USUARIO", ""),
            aio_chave=e("G6_AIO_CHAVE", ""),
            aio_base=e("G6_AIO_BASE", "https://io.adafruit.com/api/v2"),
            mqtt_host=e("G6_MQTT_HOST", "io.adafruit.com"),
            mqtt_porta=int(e("G6_MQTT_PORTA", "8883")),
            banco=e("G6_BANCO", "g6.sqlite3"),
            segredo_jwt=e("G6_SEGREDO", ""),
            usuarios=_usuarios(e("G6_USUARIOS", "")),
            email_smtp=e("G6_EMAIL_SMTP", ""),
            email_usuario=e("G6_EMAIL_USUARIO", ""),
            email_senha=e("G6_EMAIL_SENHA", ""),
            email_para=_lista(e("G6_EMAIL_PARA", "")),
            whatsapp=_lista(e("G6_WHATSAPP", "")),
            llm_url=e("G6_LLM_URL", ""),
            llm_modelo=e("G6_LLM_MODELO", ""),
            llm_chave=e("G6_LLM_CHAVE", ""),
        )

    def problemas(self):
        """O que falta para o backend funcionar inteiro (o resto liga mesmo assim)."""
        p = []
        if not (self.aio_usuario and self.aio_chave):
            p.append("sem G6_AIO_USUARIO ou G6_AIO_CHAVE: nao recebe da central nem manda comando")
        if not self.segredo_jwt or len(self.segredo_jwt) < 32:
            p.append("G6_SEGREDO ausente ou curto (minimo 32 caracteres): login desligado")
        if not self.usuarios:
            p.append("sem G6_USUARIOS: ninguem consegue entrar no app")
        if not (self.email_para or self.whatsapp):
            p.append("sem G6_EMAIL_PARA nem G6_WHATSAPP: o disparo nao gera alerta")
        if not (self.llm_url and self.llm_modelo):
            p.append("sem G6_LLM_URL ou G6_LLM_MODELO: o agente fica desligado")
        return p
