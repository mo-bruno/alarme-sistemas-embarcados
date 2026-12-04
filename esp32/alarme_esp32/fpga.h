// fpga.h
// A conversa com o FPGA, do lado da ESP32:
//   - recebe os quadros de estado pela serial e confirma com um pulso em EVT_ACK;
//   - gera o heartbeat (sem ele o FPGA apaga o LD15, recusa pedidos e reinicia a ESP32);
//   - pede arme ou desarme segurando a linha ate o FPGA responder.
// Tudo aqui roda na tarefa critica, um ciclo por milissegundo, sem ficar esperando nada.
#pragma once
#include <Arduino.h>
#include "configuracao.h"
#include "quadro.h"
#include "eventos.h"
#include "comandos.h"
#include "simulador.h"

// ---- filas entre a tarefa critica e a tarefa da rede -------------------------
static QueueHandle_t fila_eventos;    // eventos esperando para ir para a nuvem
static QueueHandle_t fila_estado;     // ultimo estado (so cabe 1: o mais novo)
static QueueHandle_t fila_cmd;        // pedido de arme ou desarme (so cabe 1)
static QueueHandle_t fila_resp;       // respostas dos pedidos

// ---- os fios -----------------------------------------------------------------
// No modo simulado os "fios" sao as variaveis do simulador.h.
#if MODO_SIMULADO
static int  fio_serial()        { return sim_le_byte(); }
static bool fio_evt_req()       { return sim.evt_req; }
static bool fio_cmd_ack()       { return sim.cmd_ack; }
static bool fio_cmd_res()       { return sim.cmd_res; }
static void fio_evt_ack(bool v) { sim.evt_ack = v; }
static void fio_arm(bool v)     { sim.arm_req = v; }
static void fio_disarm(bool v)  { sim.disarm_req = v; }
static void fio_hb(bool v)      { sim.hb = v; }
#else
static int  fio_serial()        { return Serial2.available() ? Serial2.read() : -1; }
static bool fio_evt_req()       { return digitalRead(PINO_EVT_REQ) == HIGH; }
static bool fio_cmd_ack()       { return digitalRead(PINO_CMD_ACK) == HIGH; }
static bool fio_cmd_res()       { return digitalRead(PINO_CMD_RES) == HIGH; }
static void fio_evt_ack(bool v) { digitalWrite(PINO_EVT_ACK, v ? HIGH : LOW); }
static void fio_arm(bool v)     { digitalWrite(PINO_ARM_REQ, v ? HIGH : LOW); }
static void fio_disarm(bool v)  { digitalWrite(PINO_DISARM_REQ, v ? HIGH : LOW); }
static void fio_hb(bool v)      { digitalWrite(PINO_HB, v ? HIGH : LOW); }
#endif

// ---- o que a tarefa critica guarda -------------------------------------------
static Quadro atual;                          // ultimo quadro valido
static bool tem_quadro = false;               // ja chegou algum quadro desde que ligou
static volatile bool fpga_ok = false;         // chegou quadro nos ultimos 3 s
static uint32_t t_quadro = 0;                 // quando chegou o ultimo quadro
static volatile uint32_t eventos_perdidos = 0;

static uint8_t espia_buf[39];                 // tecla x: bytes crus da serial, para depurar
static volatile uint8_t espia_n = 0, espia_falta = 0;

static bool hb_nivel = false;                 // heartbeat
static uint32_t t_hb = 0;
static bool ack_alto = false;                 // pulso de EVT_ACK em andamento
static uint32_t t_ack = 0;

enum { C_PARADO, C_ESPERA_ACK, C_ESPERA_SOLTAR };
static uint8_t c_fase = C_PARADO;             // em que ponto do pedido estamos
static Comando c_cmd;                         // pedido em andamento
static uint8_t c_resultado;
static uint32_t c_t0 = 0;
static uint32_t t_aceito = 0;                 // quando o FPGA aceitou o ultimo pedido
static bool houve_aceito = false;

static void fpga_inicia() {
  fila_eventos = xQueueCreate(TAM_FILA_EVENTOS, sizeof(Evento));
  fila_estado  = xQueueCreate(1, sizeof(Quadro));
  fila_cmd     = xQueueCreate(1, sizeof(Comando));
  fila_resp    = xQueueCreate(4, sizeof(Resposta));
#if !MODO_SIMULADO
  pinMode(PINO_EVT_ACK, OUTPUT);     digitalWrite(PINO_EVT_ACK, LOW);
  pinMode(PINO_ARM_REQ, OUTPUT);     digitalWrite(PINO_ARM_REQ, LOW);
  pinMode(PINO_DISARM_REQ, OUTPUT);  digitalWrite(PINO_DISARM_REQ, LOW);
  pinMode(PINO_HB, OUTPUT);          digitalWrite(PINO_HB, LOW);
  pinMode(PINO_EVT_REQ, INPUT);
  pinMode(PINO_CMD_ACK, INPUT_PULLDOWN);       // sem a Basys ligada, le 0
  pinMode(PINO_CMD_RES, INPUT_PULLDOWN);
  pinMode(PINO_MODO_DEG, INPUT);
  Serial2.begin(115200, SERIAL_8N1, PINO_DADOS_RX, -1);   // so recebe: nao usa pino de TX
#endif
}

// Mostra o evento no monitor serial.
static void evento_mostra(const Evento &e) {
  Serial.printf("[evento %lu] %s", (unsigned long)e.n, NOME_EVENTO[e.tipo]);
  if (e.zona) Serial.printf(" zona %u", (unsigned)e.zona);
  Serial.printf(" | %s | motivo: %s", e.estado, e.motivo);
  if (e.deg) Serial.print(" | DEG");
  if (e.teste) Serial.print(" | TESTE");
  if (e.incidente) Serial.printf(" | incidente %lu", (unsigned long)e.incidente);
  Serial.println();
}

// Poe o evento na fila da rede. Com a fila cheia, sai o mais antigo.
static void evento_guarda(const Evento &e) {
  evento_mostra(e);
  if (xQueueSend(fila_eventos, &e, 0) != pdTRUE) {
    Evento velho;
    xQueueReceive(fila_eventos, &velho, 0);
    eventos_perdidos = eventos_perdidos + 1;
    xQueueSend(fila_eventos, &e, 0);
  }
}

// Chegou um quadro valido.
static void quadro_chegou(const Quadro &q, uint32_t agora) {
  bool mudou = false;
  t_quadro = agora;

  if (!tem_quadro) {
    // Primeiro quadro depois de ligar: a ESP32 aprende o estado inteiro de uma vez.
    // E assim que ela "rele o estado do FPGA" depois de um reset.
    tem_quadro = true;
    fpga_ok = true;
    bool em_alarme = q.central >= 2;
    for (int i = 0; i < 4; i++) if (q.z[i].estado >= 3) em_alarme = true;
    if (em_alarme) inc_atual = ++inc_n;                 // ja havia um alarme em andamento
    Serial.printf("FPGA: primeiro quadro %lu ms depois de a ESP32 ligar\n", (unsigned long)agora);
    evento_novo(EV_SINCRONIZOU, 0, NOME_CENTRAL[q.central], q.modo_deg, "primeiro_quadro", q.teste, q.seq);
    mudou = true;
  } else {
    if (!fpga_ok) {
      fpga_ok = true;
      evento_novo(EV_FPGA_VOLTOU, 0, NOME_CENTRAL[q.central], q.modo_deg, "quadro_valido", q.teste, q.seq);
      mudou = true;
    }
    if (!quadro_igual(atual, q)) {
      // Quem mexeu na central? Se ha um pedido da ESP32 em andamento (ou aceito ha menos
      // de 200 ms), foi o comando remoto. Senao, foi alguem nos botoes da placa.
      bool remoto = c_fase != C_PARADO || (houve_aceito && agora - t_aceito < 200);
      const char *quem = remoto ? "comando_remoto" : "painel_local";
      compara_quadros(atual, q, quem);
      mudou = true;
    }
  }

  atual = q;
  if (mudou) xQueueOverwrite(fila_estado, &q);          // a rede publica so o mais novo

  // O quadro foi conferido e os eventos estao na fila: confirma para o FPGA, se ele pediu.
  if (fio_evt_req()) {
    fio_evt_ack(true);
    ack_alto = true;
    t_ack = agora;
  }
}

// Pedido de arme ou desarme, um passo por ciclo.
static void comando_ciclo(uint32_t agora) {
  if (c_fase == C_PARADO) {
    if (xQueueReceive(fila_cmd, &c_cmd, 0) != pdTRUE) return;
    if (fio_cmd_ack()) {                                // CMD_ACK preso em 1: nem tenta
      c_resultado = R_SEM_RESPOSTA;
      c_t0 = agora;
      c_fase = C_ESPERA_SOLTAR;
      return;
    }
    if (c_cmd.acao == ACAO_ARMAR) fio_arm(true); else fio_disarm(true);
    c_t0 = agora;
    c_fase = C_ESPERA_ACK;

  } else if (c_fase == C_ESPERA_ACK) {
    if (fio_cmd_ack()) {                                // o FPGA respondeu
      c_resultado = fio_cmd_res() ? R_ACEITO : R_RECUSADO;
      if (c_resultado == R_ACEITO) { houve_aceito = true; t_aceito = agora; }
    } else if (agora - c_t0 >= T_CMD_SEM_RESPOSTA) {    // 500 ms sem resposta: desiste
      c_resultado = R_SEM_RESPOSTA;
    } else {
      return;
    }
    fio_arm(false);                                     // solta a linha
    fio_disarm(false);
    c_t0 = agora;
    c_fase = C_ESPERA_SOLTAR;

  } else {
    // O FPGA baixa o CMD_ACK uns 20 ms depois de a linha cair. So entao acabou.
    if (fio_cmd_ack() && agora - c_t0 < 200) return;
    Resposta r;
    memset(&r, 0, sizeof(r));
    strncpy(r.id, c_cmd.id, sizeof(r.id) - 1);
    r.resultado = c_resultado;
    r.central = tem_quadro ? atual.central : 0;
    xQueueSend(fila_resp, &r, 0);
    c_fase = C_PARADO;
  }
}

// Um ciclo da tarefa critica (chamado a cada 1 ms).
static void fpga_ciclo() {
  uint32_t agora = millis();

#if MODO_SIMULADO
  sim_ciclo(agora);
#endif

  // heartbeat: inverte o pino a cada 500 ms
  if (agora - t_hb >= T_HEARTBEAT) {
    t_hb = agora;
    hb_nivel = !hb_nivel;
    fio_hb(hb_nivel);
  }

  // fim do pulso de EVT_ACK (fica alto de 1 a 2 ms)
  if (ack_alto && agora - t_ack >= 2) {
    fio_evt_ack(false);
    ack_alto = false;
  }

  // bytes que chegaram do FPGA
  Quadro q;
  int b;
  int lidos = 0;
  while (lidos < 64 && (b = fio_serial()) >= 0) {
    lidos++;
    if (espia_falta > 0) {                              // copia os bytes crus (tecla x)
      espia_buf[espia_n] = (uint8_t)b;
      espia_n = espia_n + 1;
      espia_falta = espia_falta - 1;
    }
    if (quadro_recebe((uint8_t)b, q)) quadro_chegou(q, agora);
  }

  // FPGA mudo: 3 s sem nenhum quadro valido
  if (tem_quadro && fpga_ok && agora - t_quadro > T_FPGA_MUDO) {
    fpga_ok = false;
    evento_novo(EV_FPGA_MUDO, 0, NOME_CENTRAL[atual.central], atual.modo_deg, "sem_quadro", atual.teste, atual.seq);
  }

  comando_ciclo(agora);
}
