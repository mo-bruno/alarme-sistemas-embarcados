// simulador.h
// So existe com MODO_SIMULADO = 1 (configuracao.h).
// E um FPGA de mentira dentro da ESP32, para desenvolver o backend e o app em casa,
// sem a Basys. Ele monta os mesmos 13 bytes do quadro.vhd e responde aos pedidos
// de arme e desarme como o comandos.vhd. O resto do firmware nao sabe a diferenca.
//
// Teclas no monitor serial (so no modo simulado):
//   A / D      arma / desarma pelo "painel" (como BTNU e BTND)
//   1 a 4      intrusao na zona: o sensor A acusa e o B confirma 1 s depois
//   5 a 8      zonas 1 a 4 so com o sensor A: sem confirmacao, a zona degrada
//   p          abre/fecha a porta da sala (zona 2). Aberta, o arme e recusado,
//              como no FPGA. Com a central armada, abrir e intrusao so com o sensor A
//   f          liga/desliga uma falha na zona 2. Com falha a zona ARMA, com o DEG
//              aceso, e qualquer evidencia dela vira alarme degradado na hora
//   R          reconhece o DEG (como BTNC): central desarmada e sensores em repouso
#pragma once
#include <Arduino.h>
#include "configuracao.h"

#if MODO_SIMULADO

#define SIM_ATRASO      5      // segundos do atraso de entrada
#define SIM_TCORR    2000      // ms que a zona espera o segundo sensor

struct FpgaFalso {
  // estado do alarme
  uint8_t central;             // 0 desarmada, 1 armada, 2 atraso, 3 disparo
  uint8_t zona[4];             // 1 monitora, 2 vigia, 3 confirma, 4 alarme, 5 alarme degradado
  bool falha[4], a[4], b[4];
  bool retido[4];              // DEG guardado depois de um alarme degradado (ate o R)
  bool porta[4];               // sensor A preso, como uma porta aberta (tecla p: zona 2)
  bool confirma[4];            // o sensor B vai confirmar esta zona?
  uint32_t t_zona[4];          // quando o sensor A acusou
  uint8_t primeira, resta, seq;
  // fios que iriam para a ESP32
  bool evt_req, cmd_ack, cmd_res;
  // fios que viriam da ESP32
  bool evt_ack, arm_req, disarm_req, hb;
};

static FpgaFalso sim;
static volatile char sim_tecla = 0;       // tecla vinda do monitor serial
static uint8_t sim_saida[64];             // bytes "na serial"
static uint8_t sim_ini = 0, sim_fim = 0;
static uint32_t sim_t_seg = 0, sim_t_linha = 0, sim_t_hb = 0;
static bool sim_hb_ant = false, sim_ack_ant = false, sim_pronto = false;

// Devolve o proximo byte da "serial", ou -1 se nao tem.
static int sim_le_byte() {
  if (sim_ini == sim_fim) return -1;
  uint8_t b = sim_saida[sim_ini];
  sim_ini = (sim_ini + 1) % sizeof(sim_saida);
  return b;
}

// Monta o quadro de 13 bytes, igual ao quadro.vhd.
static void sim_manda_quadro(bool mudou) {
  uint8_t q[13];
  bool modo_deg = false, deg[4];
  for (int i = 0; i < 4; i++) {
    deg[i] = sim.falha[i] || sim.retido[i] || sim.zona[i] == 5;   // como o deg do mef_zona
    if (deg[i]) modo_deg = true;
  }
  q[0] = 0xA5;
  q[1] = sim.seq++;
  q[2] = (sim.primeira << 4) | (modo_deg ? 0x04 : 0) | sim.central;
  for (int i = 0; i < 4; i++) {
    q[3 + 2 * i] = (sim.b[i] ? 0x80 : 0) | (sim.a[i] ? 0x40 : 0) | 0x20 |
                   (sim.falha[i] ? 0x10 : 0) | (deg[i] ? 0x08 : 0) | sim.zona[i];
    q[4 + 2 * i] = 0;
  }
  q[11] = sim.resta;
  q[12] = 0;
  for (int i = 0; i < 12; i++) q[12] ^= q[i];
  for (int i = 0; i < 13; i++) {
    sim_saida[sim_fim] = q[i];
    sim_fim = (sim_fim + 1) % sizeof(sim_saida);
  }
  if (mudou) sim.evt_req = true;
}

// Pedido de arme, como o mef_central: recusa se alguma zona estiver com o sensor
// acusando (porta aberta). Zona com falha arma, com o DEG aceso.
// Devolve false se a central recusar.
static bool sim_arma() {
  if (sim.central != 0) return true;                      // ja estava armada
  for (int i = 0; i < 4; i++) if (sim.porta[i]) return false;
  sim.central = 1;
  for (int i = 0; i < 4; i++) sim.zona[i] = 2;
  return true;
}

static void sim_desarma() {
  sim.central = 0;
  sim.primeira = 0;
  sim.resta = 0;
  for (int i = 0; i < 4; i++) { sim.zona[i] = 1; sim.a[i] = false; sim.b[i] = false; }
}

// Sensor A da zona acusou.
static void sim_dispara(int i, bool confirma, uint32_t agora) {
  if (sim.zona[i] != 2) return;                           // so com a zona vigiando
  sim.a[i] = true;
  if (sim.falha[i]) {                                     // falha com evidencia: degradado na hora
    sim.zona[i] = 5;
    sim.retido[i] = true;
  } else {
    sim.zona[i] = 3;
    sim.confirma[i] = confirma;
    sim.t_zona[i] = agora;
  }
  if (sim.central == 1) {                                 // primeiro alarme: comeca o atraso
    sim.central = 2;
    sim.primeira = i + 1;
    sim.resta = SIM_ATRASO;
    sim_t_seg = agora;
  }
}

// Chamado uma vez por milissegundo pela tarefa critica.
static void sim_ciclo(uint32_t agora) {
  bool mudou = false;

  if (!sim_pronto) {                                      // primeira vez: tudo em repouso
    sim_pronto = true;
    for (int i = 0; i < 4; i++) sim.zona[i] = 1;
    sim_t_seg = agora;
    mudou = true;
  }

  // teclas do monitor serial
  char t = sim_tecla;
  if (t) {
    sim_tecla = 0;
    if (t == 'A') { sim_arma(); mudou = true; }
    if (t == 'D') { sim_desarma(); mudou = true; }
    if (t >= '1' && t <= '4') { sim_dispara(t - '1', true, agora); mudou = true; }
    if (t >= '5' && t <= '8') { sim_dispara(t - '5', false, agora); mudou = true; }
    if (t == 'f') { sim.falha[1] = !sim.falha[1]; mudou = true; }
    if (t == 'p') {                                       // porta da sala abre ou fecha
      sim.porta[1] = !sim.porta[1];
      if (sim.porta[1]) sim_dispara(1, false, agora);     // com a central armada: intrusao
      mudou = true;
    }
    if (t == 'R' && sim.central == 0) {                   // so vale com os sensores em repouso
      for (int i = 0; i < 4; i++) if (!sim.porta[i] && !sim.falha[i]) sim.retido[i] = false;
      mudou = true;
    }
  }

  // EVT_ACK: a borda de subida baixa o EVT_REQ
  if (sim.evt_ack && !sim_ack_ant) sim.evt_req = false;
  sim_ack_ant = sim.evt_ack;

  // heartbeat: guarda a hora da ultima borda
  if (sim.hb != sim_hb_ant) { sim_hb_ant = sim.hb; sim_t_hb = agora; }

  // pedidos da ESP32: uma linha so, firme por 20 ms, e com o heartbeat vivo
  if (sim.arm_req == sim.disarm_req) {
    sim_t_linha = agora;
    if (!sim.arm_req) sim.cmd_ack = false;                // linhas soltas: fim do pedido
  } else if (!sim.cmd_ack && agora - sim_t_linha >= 20 && agora - sim_t_hb < 3000) {
    if (sim.arm_req) sim.cmd_res = sim_arma();
    else { sim_desarma(); sim.cmd_res = true; }
    sim.cmd_ack = true;
    mudou = true;
  }

  // zonas esperando o segundo sensor
  for (int i = 0; i < 4; i++) {
    if (sim.zona[i] != 3) continue;
    if (sim.confirma[i] && agora - sim.t_zona[i] >= 1000) {
      sim.zona[i] = 4; sim.b[i] = true; mudou = true;     // B confirmou: alarme normal
    } else if (agora - sim.t_zona[i] >= SIM_TCORR) {
      sim.zona[i] = 5; sim.retido[i] = true; mudou = true; // ninguem confirmou: degradado
    }
  }

  // uma vez por segundo: conta o atraso e manda o quadro de rotina
  bool segundo = false;
  if (agora - sim_t_seg >= 1000) {
    sim_t_seg = agora;
    segundo = true;
    if (sim.central == 2) {
      if (sim.resta > 0) sim.resta--;
      if (sim.resta == 0) { sim.central = 3; mudou = true; }
    }
  }

  if (mudou || segundo) sim_manda_quadro(mudou);
}

#endif
