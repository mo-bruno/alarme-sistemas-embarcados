// rede.h
// Wi-Fi, relogio (NTP) e MQTT com TLS no Adafruit IO. Roda no loop(), a tarefa da rede.
// Nada aqui decide o alarme: se a rede cair, o FPGA continua sozinho e os eventos
// esperam numa fila ate a conexao voltar.
//
// Feeds (um JSON por mensagem):
//   estado    o quadro inteiro, a cada mudanca                 ESP32 -> nuvem
//   eventos   um evento por mensagem, com event_id             ESP32 -> nuvem
//   resposta  resultado de cada comando, com o mesmo cmd_id    ESP32 -> nuvem
//   conexao   "estou viva", a cada 20 s                        ESP32 -> nuvem
//   comando   pedido de arme ou desarme                        nuvem -> ESP32
#pragma once
#include <Arduino.h>
#include <WiFi.h>
#include <WiFiClientSecure.h>
#include <MQTT.h>                 // biblioteca "MQTT", de Joel Gaehwiler (256dpi)
#include <time.h>
#include "configuracao.h"
#include "certificado.h"
#include "vigia.h"
#include "fpga.h"

#if __has_include("segredos.h")
#include "segredos.h"             // Wi-Fi e conta do Adafruit IO (fica fora do GitHub)
#else
#define WIFI_NOME    ""
#define WIFI_SENHA   ""
#define AIO_USUARIO  ""
#define AIO_CHAVE    ""
#endif

static WiFiClientSecure tls;
static MQTTClient mqtt(1024);

static bool rede_ligada = false;              // o segredos.h esta preenchido
static bool wifi_estava = false, mqtt_estava = false;
static uint32_t wifi_t = 0, wifi_espera = 0;  // ultima tentativa e intervalo ate a proxima
static uint32_t mqtt_t = 0, mqtt_espera = 0;
static uint32_t t_wifi_ok = 0, t_mqtt_ok = 0;
static uint32_t conexoes = 0;                 // quantas vezes o MQTT conectou desde o boot
static uint32_t enviados = 0, falhas_envio = 0;

static char t_estado[64], t_eventos[64], t_comando[64], t_resposta[64], t_conexao[64];
static char t_limite[64], t_erros[64];        // avisos do proprio Adafruit IO

static Quadro ult_estado;                     // copia do ultimo estado, para publicar
static bool tem_estado = false, estado_sujo = false;
static uint32_t t_estado_env = 0;
static Evento ev_pend;                        // evento que esta tentando sair
static bool tem_ev = false;
static Resposta resp_pend;                    // resposta que esta tentando sair
static bool tem_resp = false;
static uint32_t t_conexao_env = 0;
static bool conexao_devida = false;
static char id_em_curso[28] = "";             // pedido que esta com o FPGA agora
static uint32_t t_em_curso = 0;
static uint32_t n_tecla = 0;
static uint32_t recuperacao_s = 0;            // medida do ultimo teste de travamento
static bool recuperacao_medida = false;
static bool relogio_ok = false;

// Hora certa, em segundos desde 1970 (UTC). Devolve 0 enquanto o NTP nao acertou o relogio.
static uint32_t hora_agora() {
  time_t t = time(nullptr);
  if (t < 1700000000) return 0;
  return (uint32_t)t;
}

// ---- limite de envios ----------------------------------------------------------
// O Adafruit IO gratuito aceita 30 pontos por minuto e derruba quem passa disso.
// Aqui fica a hora dos ultimos envios; so sai mensagem se houver menos de 24 no ultimo minuto.
static uint32_t envios[LIMITE_POR_MINUTO];
static uint8_t envio_pos = 0;

static int envios_no_minuto(uint32_t agora) {
  int n = 0;
  for (int i = 0; i < LIMITE_POR_MINUTO; i++)
    if (envios[i] != 0 && agora - envios[i] < 60000) n++;
  return n;
}

// Publica com QoS 1: so devolve true depois que o servidor confirmou o recebimento.
static bool envia(const char *topico, const char *texto, uint32_t agora) {
  envios[envio_pos] = agora == 0 ? 1 : agora;
  envio_pos = (envio_pos + 1) % LIMITE_POR_MINUTO;
  bool ok = mqtt.publish(topico, texto, false, 1);
  if (ok) enviados++; else falhas_envio++;
  return ok;
}

// ---- os textos (JSON) ----------------------------------------------------------
static void monta_estado(const Quadro &q, char *txt, size_t tam) {
  int n = snprintf(txt, tam, "{\"seq\":%u,\"central\":\"%s\",\"deg\":%d,\"teste\":%d,\"primeira\":%u,\"resta\":%u,\"z\":[",
                   (unsigned)q.seq, NOME_CENTRAL[q.central], q.modo_deg ? 1 : 0, q.teste ? 1 : 0,
                   (unsigned)q.primeira, (unsigned)q.resta);
  for (int i = 0; i < 4; i++) {
    const Zona &z = q.z[i];
    n += snprintf(txt + n, tam - n, "%s{\"e\":\"%s\",\"deg\":%d,\"f\":%d,\"hab\":%d,\"a\":%d,\"b\":%d,\"t\":%u}",
                  i ? "," : "", NOME_ZONA[z.estado], z.deg ? 1 : 0, z.falha ? 1 : 0, z.habilitada ? 1 : 0,
                  z.a ? 1 : 0, z.b ? 1 : 0, z.em_teste ? (unsigned)z.modo_teste : 0u);
  }
  snprintf(txt + n, tam - n, "],\"boot\":%lu,\"hora\":%lu}", (unsigned long)n_boot, (unsigned long)hora_agora());
}

static void monta_evento(const Evento &e, char *txt, size_t tam) {
  char inc[24] = "";                          // fora de incidente, o campo vai vazio
  if (e.incidente) snprintf(inc, sizeof(inc), "b%lu-i%lu", (unsigned long)n_boot, (unsigned long)e.incidente);
  snprintf(txt, tam,
           "{\"event_id\":\"b%lu-%lu\",\"incident_id\":\"%s\",\"seq\":%u,\"hora\":%lu,\"espera_ms\":%lu,"
           "\"zona\":%u,\"tipo\":\"%s\",\"estado\":\"%s\",\"deg\":%d,\"motivo\":\"%s\",\"teste\":%d}",
           (unsigned long)n_boot, (unsigned long)e.n, inc, (unsigned)e.seq, (unsigned long)e.hora,
           (unsigned long)(millis() - e.ligada_ms), (unsigned)e.zona, NOME_EVENTO[e.tipo], e.estado,
           e.deg ? 1 : 0, e.motivo, e.teste ? 1 : 0);
}

static void monta_resposta(const Resposta &r, char *txt, size_t tam) {
  snprintf(txt, tam, "{\"cmd_id\":\"%s\",\"resultado\":\"%s\",\"central\":\"%s\",\"repetido\":%d,\"hora\":%lu}",
           r.id, NOME_RESULTADO[r.resultado], NOME_CENTRAL[r.central & 3], r.repetido ? 1 : 0,
           (unsigned long)hora_agora());
}

static void monta_conexao(char *txt, size_t tam) {
  snprintf(txt, tam,
           "{\"on\":1,\"boot\":%lu,\"reset\":\"%s\",\"ligada_s\":%lu,\"wifi_dbm\":%d,\"fpga\":%d,\"central\":\"%s\","
           "\"quadros\":%lu,\"quadros_ruins\":%lu,\"fila\":%u,\"perdidos\":%lu,\"conexoes\":%lu,"
           "\"recuperacao_s\":%lu,\"hora\":%lu}",
           (unsigned long)n_boot, motivo_reset, (unsigned long)(millis() / 1000), (int)WiFi.RSSI(),
           fpga_ok ? 1 : 0, tem_estado ? NOME_CENTRAL[ult_estado.central] : "?",
           (unsigned long)quadros_ok, (unsigned long)quadros_ruins,
           (unsigned)uxQueueMessagesWaiting(fila_eventos), (unsigned long)eventos_perdidos,
           (unsigned long)conexoes, (unsigned long)recuperacao_s, (unsigned long)hora_agora());
}

// ---- comandos --------------------------------------------------------------------
// Poe uma resposta na fila (ela e mostrada e publicada no recolhe_filas / publica).
static void responde(const char *id, uint8_t resultado, bool repetido, uint8_t central) {
  Resposta r;
  memset(&r, 0, sizeof(r));
  strncpy(r.id, id, sizeof(r.id) - 1);
  r.resultado = resultado;
  r.central = central;
  r.repetido = repetido;
  xQueueSend(fila_resp, &r, 0);
}

// Chegou um pedido pelo feed "comando". A ESP32 confere e so entao repassa ao FPGA.
static void comando_chegou(const char *json) {
  Comando c;
  uint8_t central = tem_estado ? ult_estado.central : 0;
  if (!comando_le(json, c)) {
    Serial.printf("[comando] texto invalido: %s\n", json);
    if (c.id[0]) responde(c.id, R_INVALIDO, false, central);
    return;
  }
  const Lembranca *l = memoria_procura(c.id);
  if (l) {                                              // repetido: devolve o resultado conhecido
    responde(c.id, l->resultado, true, l->central);
    return;
  }
  if (strcmp(c.id, id_em_curso) == 0) return;           // repetido e ainda em andamento
  uint32_t agora = hora_agora();
  if (agora == 0)                           { responde(c.id, R_SEM_RELOGIO, false, central); return; }
  if (c.expira <= agora)                    { responde(c.id, R_VENCIDO, false, central); return; }
  if (c.expira - agora > VALIDADE_MAXIMA)   { responde(c.id, R_INVALIDO, false, central); return; }
  if (id_em_curso[0] || xQueueSend(fila_cmd, &c, 0) != pdTRUE) {
    responde(c.id, R_OCUPADO, false, central);
    return;
  }
  strcpy(id_em_curso, c.id);
  t_em_curso = millis();
  Serial.printf("[comando %s] pedindo %s ao FPGA\n", c.id, c.acao == ACAO_ARMAR ? "arme" : "desarme");
}

// Pedido feito pelo monitor serial (teclas a e d), para testar sem a nuvem.
static void comando_local(uint8_t acao) {
  Comando c;
  memset(&c, 0, sizeof(c));
  n_tecla++;
  snprintf(c.id, sizeof(c.id), "tecla-%lu", (unsigned long)n_tecla);
  c.acao = acao;
  if (id_em_curso[0] || xQueueSend(fila_cmd, &c, 0) != pdTRUE) {
    Serial.println("[comando] ja tem um pedido em andamento");
    return;
  }
  strcpy(id_em_curso, c.id);
  t_em_curso = millis();
  Serial.printf("[comando %s] pedindo %s ao FPGA\n", c.id, acao == ACAO_ARMAR ? "arme" : "desarme");
}

// Mensagem que chegou do servidor. Aqui nao se publica nada: so se poe em fila.
static void chegou_mensagem(String &topico, String &texto) {
  if (topico == t_comando) comando_chegou(texto.c_str());
  else Serial.printf("[adafruit] %s: %s\n", topico.c_str(), texto.c_str());
}

// ---- Wi-Fi e MQTT ----------------------------------------------------------------
static void rede_inicia() {
  pinMode(PINO_LED, OUTPUT);
  digitalWrite(PINO_LED, LOW);
  rede_ligada = strlen(WIFI_NOME) > 0 && strlen(AIO_USUARIO) > 0 && strlen(AIO_CHAVE) > 0;
  if (!rede_ligada) {
    Serial.println("REDE DESLIGADA: nao achei o segredos.h preenchido (veja o LEIAME). O resto funciona igual.");
    return;
  }
  snprintf(t_estado, sizeof(t_estado), "%s/feeds/%s", AIO_USUARIO, FEED_ESTADO);
  snprintf(t_eventos, sizeof(t_eventos), "%s/feeds/%s", AIO_USUARIO, FEED_EVENTOS);
  snprintf(t_comando, sizeof(t_comando), "%s/feeds/%s", AIO_USUARIO, FEED_COMANDO);
  snprintf(t_resposta, sizeof(t_resposta), "%s/feeds/%s", AIO_USUARIO, FEED_RESPOSTA);
  snprintf(t_conexao, sizeof(t_conexao), "%s/feeds/%s", AIO_USUARIO, FEED_CONEXAO);
  snprintf(t_limite, sizeof(t_limite), "%s/throttle", AIO_USUARIO);
  snprintf(t_erros, sizeof(t_erros), "%s/errors", AIO_USUARIO);

  WiFi.persistent(false);
  WiFi.mode(WIFI_STA);
  WiFi.setAutoReconnect(false);               // a reconexao e feita aqui, com intervalo crescente
  tls.setCACert(CERTIFICADOS);                // so aceita servidor com certificado valido
  tls.setHandshakeTimeout(20);                // segundos
  mqtt.begin(MQTT_SERVIDOR, MQTT_PORTA, tls);
  mqtt.setOptions(15, true, 3000);            // keep-alive 15 s, sessao limpa, espera de 3 s
  mqtt.onMessage(chegou_mensagem);
}

// Wi-Fi: tenta de novo com intervalo que dobra a cada falha (8, 16, 32 e 60 s).
static void wifi_ciclo(uint32_t agora) {
  if (WiFi.status() == WL_CONNECTED) {
    if (!wifi_estava) {
      wifi_estava = true;
      wifi_espera = 0;
      t_wifi_ok = agora;
      Serial.printf("Wi-Fi: conectado, IP %s, sinal %d dBm\n", WiFi.localIP().toString().c_str(), (int)WiFi.RSSI());
      configTime(0, 0, "pool.ntp.org", "time.google.com");     // pede a hora certa (UTC)
    }
    return;
  }
  if (wifi_estava) {
    wifi_estava = false;
    wifi_espera = 0;                          // caiu agora: a primeira tentativa e imediata
    Serial.println("Wi-Fi: caiu");
  }
  if (wifi_espera != 0 && agora - wifi_t < wifi_espera) return;
  if (wifi_espera == 0) wifi_espera = 8000;
  else if (wifi_espera < 60000) wifi_espera = wifi_espera * 2;
  if (wifi_espera > 60000) wifi_espera = 60000;
  wifi_t = agora;
  Serial.printf("Wi-Fi: tentando \"%s\" (se falhar, tenta de novo em %lu s)\n", WIFI_NOME, (unsigned long)(wifi_espera / 1000));
  WiFi.disconnect();
  if (strlen(WIFI_SENHA) > 0) WiFi.begin(WIFI_NOME, WIFI_SENHA);
  else WiFi.begin(WIFI_NOME);
}

// MQTT: conecta com TLS, usuario e chave. Intervalo entre tentativas: 5, 10, 20, 40 e 60 s.
// (O Adafruit IO aceita no maximo 20 tentativas de conexao por minuto.)
static void mqtt_ciclo(uint32_t agora) {
  if (mqtt.connected()) return;
  if (mqtt_estava) {
    mqtt_estava = false;
    // Conexao que durou mais de 1 minuto: a primeira tentativa e imediata.
    // Conexao que caiu logo: o intervalo continua crescendo, para nao martelar o servidor.
    if (agora - t_mqtt_ok >= 60000) mqtt_espera = 0;
    Serial.printf("MQTT: caiu (erro %d)\n", (int)mqtt.lastError());
  }
  if (mqtt_espera != 0 && agora - mqtt_t < mqtt_espera) return;
  // Espera o relogio por ate 20 s: os comandos tem validade e o TLS confere datas.
  if (hora_agora() == 0 && agora - t_wifi_ok < 20000) return;

  if (mqtt_espera == 0) mqtt_espera = 5000;
  else if (mqtt_espera < 60000) mqtt_espera = mqtt_espera * 2;
  if (mqtt_espera > 60000) mqtt_espera = 60000;

  char id[32];
  snprintf(id, sizeof(id), "g6-alarme-%06lx", (unsigned long)((ESP.getEfuseMac() >> 24) & 0xFFFFFF));
  Serial.printf("MQTT: conectando em %s:%d com TLS...\n", MQTT_SERVIDOR, MQTT_PORTA);
  rede_viva_ms = millis();
  bool ok = mqtt.connect(id, AIO_USUARIO, AIO_CHAVE);
  rede_viva_ms = millis();
  mqtt_t = millis();
  if (!ok) {
    char txt[100] = "";
    tls.lastError(txt, sizeof(txt));
    Serial.printf("MQTT: nao conectou (erro %d, resposta %d) %s | tenta de novo em %lu s\n",
                  (int)mqtt.lastError(), (int)mqtt.returnCode(), txt, (unsigned long)(mqtt_espera / 1000));
    if (hora_agora() == 0) Serial.println("MQTT: o relogio ainda nao foi acertado pela internet (NTP); sem ele o TLS pode recusar o certificado");
    return;
  }
  mqtt_estava = true;
  t_mqtt_ok = millis();
  conexoes++;
  mqtt.subscribe(t_comando, 1);
  mqtt.subscribe(t_limite, 0);
  mqtt.subscribe(t_erros, 0);
  estado_sujo = tem_estado;                   // manda o estado inteiro de novo
  conexao_devida = true;
  Serial.println("MQTT: conectado. Feeds prontos.");
  if (hora_da_trava != 0 && hora_agora() != 0 && !recuperacao_medida) {
    recuperacao_medida = true;
    recuperacao_s = hora_agora() - hora_da_trava;
    Serial.printf("RECUPERACAO MEDIDA: %lu s do travamento ate o MQTT de volta\n", (unsigned long)recuperacao_s);
  }
}

// Tira das filas o que a tarefa critica deixou. Roda mesmo sem rede.
static void recolhe_filas() {
  Quadro q;
  if (xQueueReceive(fila_estado, &q, 0) == pdTRUE) {
    ult_estado = q;
    tem_estado = true;
    estado_sujo = true;
  }
  if (!tem_resp) {
    Resposta r;
    if (xQueueReceive(fila_resp, &r, 0) == pdTRUE) {
      Serial.printf("[comando %s] %s%s | central: %s\n", r.id, NOME_RESULTADO[r.resultado],
                    r.repetido ? " (repetido)" : "", NOME_CENTRAL[r.central & 3]);
      bool foi_ao_fpga = r.resultado == R_ACEITO || r.resultado == R_RECUSADO || r.resultado == R_SEM_RESPOSTA;
      if (foi_ao_fpga && !r.repetido) memoria_guarda(r.id, r.resultado, r.central);
      if (strcmp(r.id, id_em_curso) == 0) id_em_curso[0] = 0;
      resp_pend = r;
      tem_resp = rede_ligada;
    }
  }
  if (!tem_ev) {
    if (xQueueReceive(fila_eventos, &ev_pend, 0) == pdTRUE) tem_ev = rede_ligada;
  }
}

// Publica uma mensagem por volta, por ordem de importancia.
static void publica(uint32_t agora) {
  char txt[600];
  int n = envios_no_minuto(agora);
  if (n >= LIMITE_POR_MINUTO) return;         // no limite: espera o minuto andar

  if (tem_resp) {                             // 1. resposta de comando: o app esta esperando
    monta_resposta(resp_pend, txt, sizeof(txt));
    if (envia(t_resposta, txt, agora)) tem_resp = false;
    return;
  }
  if (conexao_devida || agora - t_conexao_env >= T_CONEXAO) {      // 2. "estou viva"
    monta_conexao(txt, sizeof(txt));
    if (envia(t_conexao, txt, agora)) {
      conexao_devida = false;
      t_conexao_env = agora;
    }
    return;
  }
  if (n >= LIMITE_POR_MINUTO - RESERVA_ENVIOS) return;             // folga para as duas acima

  if (estado_sujo && agora - t_estado_env >= T_ESTADO_MINIMO) {    // 3. estado: so o mais novo
    monta_estado(ult_estado, txt, sizeof(txt));
    t_estado_env = agora;
    if (envia(t_estado, txt, agora)) estado_sujo = false;
    return;
  }
  if (tem_ev) {                               // 4. eventos, na ordem em que aconteceram
    monta_evento(ev_pend, txt, sizeof(txt));
    if (envia(t_eventos, txt, agora)) tem_ev = false;
  }
}

// Uma volta da tarefa da rede (chamada pelo loop).
static void rede_ciclo() {
  uint32_t agora = millis();
  recolhe_filas();
  if (id_em_curso[0] && agora - t_em_curso > 3000) id_em_curso[0] = 0;
  if (!rede_ligada) return;

  wifi_ciclo(agora);
  if (WiFi.status() != WL_CONNECTED) {
    digitalWrite(PINO_LED, LOW);
    return;
  }
  if (!relogio_ok && hora_agora() != 0) {
    relogio_ok = true;
    Serial.printf("Relogio: acertado pela internet (%lu s desde 1970, UTC)\n", (unsigned long)hora_agora());
  }
  mqtt_ciclo(agora);
  digitalWrite(PINO_LED, mqtt.connected() ? HIGH : LOW);          // LED aceso = nuvem conectada
  if (!mqtt.connected()) return;
  mqtt.loop();                                // recebe mensagens e mantem a conexao viva
  if (mqtt.connected()) publica(millis());
}
