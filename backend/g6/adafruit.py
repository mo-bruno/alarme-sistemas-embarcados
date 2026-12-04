"""Ligacao com o Adafruit IO: MQTT com TLS ao vivo e o historico pelo HTTP.

- ClienteMqtt: assina os feeds eventos, estado, conexao e resposta e passa cada mensagem
  ao coletor. Reconecta sozinho (paho-mqtt), com espera crescente entre as tentativas.
- recupera_historico: busca no HTTP do Adafruit IO o que chegou enquanto o backend estava
  desligado ou sem MQTT (o plano gratuito guarda 30 dias). Roda ao ligar e a cada
  reconexao do MQTT. O event_id impede repeticao.
"""
import threading
import time
from datetime import datetime, timezone

FEEDS = ("eventos", "estado", "conexao", "resposta")


def _instante(registro):
    """Hora em que o Adafruit IO recebeu o ponto, em segundos desde 1970."""
    if registro.get("created_epoch") is not None:
        return float(registro["created_epoch"])
    return datetime.fromisoformat(registro["created_at"].replace("Z", "+00:00")).timestamp()


def recupera_historico(cfg, coletor, get=None, horas=24, agora=None):
    """Busca os eventos das ultimas horas e o ultimo estado e conexao. Devolve quantos eventos eram novos."""
    if get is None:
        import requests
        get = requests.get
    agora = time.time() if agora is None else agora
    base = f"{cfg.aio_base}/{cfg.aio_usuario}/feeds"
    cab = {"X-AIO-Key": cfg.aio_chave}
    desde = datetime.fromtimestamp(agora - horas * 3600, timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    # ate 1000 pontos por pedido (limite do Adafruit IO): sobra para um dia de alarme
    r = get(f"{base}/eventos/data", headers=cab, timeout=15, params={"start_time": desde, "limit": 1000})
    if r.status_code >= 300:
        raise RuntimeError(f"historico: HTTP {r.status_code}")
    novos = 0
    for reg in sorted(r.json(), key=_instante):          # o Adafruit IO manda do mais novo para o mais velho
        novos += bool(coletor.processa("eventos", reg["value"], recebido_em=_instante(reg))["novo"])
    for feed in ("estado", "conexao"):
        r = get(f"{base}/{feed}/data/last", headers=cab, timeout=15)
        if r.status_code < 300 and r.json():
            reg = r.json()
            coletor.processa(feed, reg["value"], recebido_em=_instante(reg))
    return novos


class ClienteMqtt:
    """Envolve o paho-mqtt. O estado da conexao fica em self.conectado, para a API mostrar.

    ao_reconectar: funcao chamada (numa thread) quando o MQTT volta depois de cair, para
    buscar no historico o que passou durante a queda."""

    def __init__(self, cfg, coletor, ao_reconectar=None):
        self.cfg = cfg
        self.coletor = coletor
        self.ao_reconectar = ao_reconectar
        self.conectado = False
        self.conexoes = 0
        self.cliente = None

    def _ao_conectar(self, cliente, userdata, flags, reason_code, properties):
        if reason_code != 0:
            print("MQTT: conexao recusada:", reason_code, flush=True)
            return
        self.conectado = True
        self.conexoes += 1
        cliente.subscribe([(f"{self.cfg.aio_usuario}/feeds/{f}", 1) for f in FEEDS])
        print("MQTT: conectado e assinando", ", ".join(FEEDS), flush=True)
        if self.conexoes > 1 and self.ao_reconectar:     # na primeira, o historico ja foi buscado ao ligar
            threading.Thread(target=self.ao_reconectar, daemon=True).start()

    def _ao_desconectar(self, cliente, userdata, flags, reason_code, properties):
        self.conectado = False
        print("MQTT: desconectado:", reason_code, flush=True)

    def _ao_receber(self, cliente, userdata, msg):
        feed = msg.topic.rsplit("/", 1)[-1]
        try:
            r = self.coletor.processa(feed, msg.payload.decode("utf-8", errors="replace"))
            if not r["ok"]:
                print("MQTT: mensagem ignorada:", feed, r.get("erro"), flush=True)
        except Exception as e:                           # uma mensagem ruim nao derruba o coletor
            print("MQTT: erro ao processar", feed, e, flush=True)

    def inicia(self):
        import paho.mqtt.client as mqtt
        c = mqtt.Client(mqtt.CallbackAPIVersion.VERSION2, client_id=f"g6-backend-{int(time.time())}",
                        clean_session=True)
        c.username_pw_set(self.cfg.aio_usuario, self.cfg.aio_chave)
        if self.cfg.mqtt_porta != 1883:                  # 8883: TLS, confere o certificado do io.adafruit.com
            c.tls_set()
        c.reconnect_delay_set(min_delay=5, max_delay=60)
        c.on_connect = self._ao_conectar
        c.on_disconnect = self._ao_desconectar
        c.on_message = self._ao_receber
        c.connect_async(self.cfg.mqtt_host, self.cfg.mqtt_porta, keepalive=60)
        c.loop_start()                                   # thread propria; reconecta sozinha
        self.cliente = c

    def publica(self, feed, texto, espera_s=5):
        """Publica com QoS 1 e espera a confirmacao do broker (PUBACK). Erro se nao der.

        Chamar de uma thread da API, nunca de dentro de um callback do paho (travaria a thread dele)."""
        if not (self.cliente and self.conectado):
            raise RuntimeError("MQTT desconectado")
        info = self.cliente.publish(f"{self.cfg.aio_usuario}/feeds/{feed}", texto, qos=1)
        info.wait_for_publish(timeout=espera_s)
        if not info.is_published():
            raise RuntimeError(f"o broker nao confirmou a publicacao em {espera_s} s")
        return "mqtt"

    def para(self):
        if self.cliente:
            self.cliente.disconnect()                    # avisa o broker e depois para a thread
            self.cliente.loop_stop()
