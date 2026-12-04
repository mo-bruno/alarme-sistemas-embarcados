// modelo_fpga.h
// Um FPGA de mentira para os testes no PC. Copia, passo a passo de 1 ms, o que os
// blocos quadro.vhd e comandos.vhd fazem nos pinos: quadro de 13 bytes a cada mudanca
// e a cada segundo, EVT_REQ/EVT_ACK, filtro de 20 ms nos pedidos, CMD_ACK/CMD_RES,
// heartbeat (3 s) e reset da ESP32 (10 s, no maximo 3 vezes).
#pragma once
#include "Arduino.h"
#include "../alarme_esp32/configuracao.h"

struct ModeloFpga {
  // estado do alarme (o teste mexe aqui)
  uint8_t central = 0;                       // 0 desarmada, 1 armada, 2 atraso, 3 disparo
  uint8_t z[4] = {0x21, 0x21, 0x21, 0x21};   // primeiro byte de cada zona (0x21 = monitora, habilitada)
  uint8_t zt[4] = {0, 0, 0, 0};              // segundo byte de cada zona (teste)
  uint8_t primeira = 0, resta = 0;
  bool deg = false, teste = false;
  bool pode_armar = true;                    // a central aceita o arme?
  bool ligado = true;                        // FPGA ligado (manda quadros e responde)
  bool estraga = false;                      // estraga o proximo quadro (erro na serial)

  // o que o teste confere
  int quadros = 0, pedidos_arme = 0, pedidos_desarme = 0, resets = 0, bordas_hb = 0;
  bool viva = false, rst = false, evt = false, ack = false, res = false;
  int pulso_ack_ms = 0, maior_pulso_ack = 0, ms_em_reset = 0;

  // internos
  uint8_t seq = 0, enviado[9] = {0xFF};
  int f_arm = 0, f_dis = 0, ms_seg = 0, sem_hb = 0, cont = 0, vezes = 0;
  bool ar = false, dr = false, hb_ant = false, ack_ant = false;

  void manda_quadro(const uint8_t *agora, bool mudou) {
    uint8_t q[13];
    q[0] = 0xA5;
    q[1] = seq++;
    for (int i = 0; i < 9; i++) q[2 + i] = agora[i];
    q[11] = resta;
    q[12] = 0;
    for (int i = 0; i < 12; i++) q[12] ^= q[i];
    if (estraga) { q[6] ^= 0x10; estraga = false; }
    for (int i = 0; i < 13; i++) Serial2.entrada.push_back(q[i]);
    memcpy(enviado, agora, 9);
    quadros++;
    if (mudou) evt = true;
  }

  void passo() {                             // 1 ms
    if (!ligado) return;
    bool arm = pinos[PINO_ARM_REQ], dis = pinos[PINO_DISARM_REQ], hb = pinos[PINO_HB], eack = pinos[PINO_EVT_ACK];

    // filtro de 20 ms nas linhas de pedido
    if (arm == ar) f_arm = 0; else if (++f_arm >= 20) { ar = arm; f_arm = 0; }
    if (dis == dr) f_dis = 0; else if (++f_dis >= 20) { dr = dis; f_dis = 0; }

    // comandos.vhd
    if (ack) {
      if (!ar && !dr) ack = false;
    } else if (viva) {
      if (ar && !dr) {
        pedidos_arme++;
        if (central == 0) {
          res = pode_armar;
          if (pode_armar) { central = 1; for (int i = 0; i < 4; i++) if ((z[i] & 7) == 1) z[i] = (z[i] & 0xF8) | 2; }
        } else res = true;
        ack = true;
      } else if (dr && !ar) {
        pedidos_desarme++;
        desarma();
        res = true;
        ack = true;
      }
    }

    // heartbeat e reset
    if (hb != hb_ant) {
      hb_ant = hb; bordas_hb++;
      sem_hb = 0; viva = true; vezes = 0; cont = 0; rst = false;
    } else {
      if (sem_hb >= 3000) viva = false; else sem_hb++;
      if (!viva) {
        if (cont >= 10199) { cont = 0; rst = false; }
        else {
          cont++;
          if (cont == 10000 && vezes < 3) { rst = true; vezes++; resets++; }
        }
      }
    }

    if (rst) ms_em_reset++;

    // EVT_ACK: borda de subida baixa o EVT_REQ; mede a largura do pulso
    if (eack && !ack_ant) evt = false;
    if (eack) pulso_ack_ms++;
    else { if (pulso_ack_ms > maior_pulso_ack) maior_pulso_ack = pulso_ack_ms; pulso_ack_ms = 0; }
    ack_ant = eack;

    // quadro.vhd: a cada mudanca e a cada segundo
    uint8_t agora[9];
    agora[0] = (primeira << 4) | (teste ? 8 : 0) | (deg ? 4 : 0) | central;
    for (int i = 0; i < 4; i++) { agora[1 + 2 * i] = z[i]; agora[2 + 2 * i] = zt[i]; }
    bool mudou = memcmp(agora, enviado, 9) != 0;
    bool seg = ++ms_seg >= 1000;
    if (seg) ms_seg = 0;
    if (mudou || seg) manda_quadro(agora, mudou);

    pinos[PINO_EVT_REQ] = evt;
    pinos[PINO_CMD_ACK] = ack;
    pinos[PINO_CMD_RES] = res;
  }

  void arma_painel() { if (central == 0) { central = 1; for (int i = 0; i < 4; i++) if ((z[i] & 7) == 1) z[i] = (z[i] & 0xF8) | 2; } }
  void desarma() {
    central = 0; primeira = 0; resta = 0;
    for (int i = 0; i < 4; i++) if ((z[i] & 7) != 0) z[i] = (z[i] & 0x38) | 1;     // volta a monitorar; DEG fica
  }
  void zona(int n, uint8_t estado, bool a, bool b, bool dg = false, bool falha = false) {
    z[n - 1] = (b ? 0x80 : 0) | (a ? 0x40 : 0) | 0x20 | (falha ? 0x10 : 0) | (dg ? 0x08 : 0) | estado;
    deg = false;
    for (int i = 0; i < 4; i++) if (z[i] & 0x08) deg = true;
  }
};
