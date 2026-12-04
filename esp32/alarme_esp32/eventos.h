// eventos.h
// O FPGA manda o estado inteiro a cada quadro. Aqui a ESP32 compara o quadro novo
// com o anterior e transforma cada diferenca em um evento, com numero proprio.
// Um INCIDENTE comeca no primeiro alarme de zona e vai ate o desarme: a confirmacao
// do segundo sensor e as outras zonas entram no mesmo incidente (o disparo conta uma vez).
#pragma once
#include <Arduino.h>
#include "quadro.h"

enum {
  EV_SINCRONIZOU, EV_ARMOU, EV_DESARMOU, EV_ATRASO, EV_DISPARO,
  EV_ZONA_ALARME, EV_ZONA_CONFIRMOU, EV_ZONA_DEGRADOU, EV_ZONA_FALHA, EV_ZONA_RECUPEROU,
  EV_ZONA_ISOLADA, EV_ZONA_HABILITADA, EV_DEG_RECONHECIDO, EV_TESTE_LIGADO, EV_TESTE_DESLIGADO,
  EV_FPGA_MUDO, EV_FPGA_VOLTOU, EV_TOTAL
};

static const char *NOME_EVENTO[EV_TOTAL] = {
  "sincronizou", "armou", "desarmou", "atraso", "disparo",
  "zona_alarme", "zona_confirmou", "zona_degradou", "zona_falha", "zona_recuperou",
  "zona_isolada", "zona_habilitada", "deg_reconhecido", "teste_ligado", "teste_desligado",
  "fpga_mudo", "fpga_voltou"
};

struct Evento {
  uint32_t n;            // numero do evento desde que a ESP32 ligou (vira o event_id)
  uint32_t incidente;    // numero do incidente; 0 = fora de incidente
  uint32_t hora;         // segundos desde 1970; 0 se o relogio ainda nao acertou
  uint32_t ligada_ms;    // ms desde que a ESP32 ligou
  uint8_t seq;           // sequencia do quadro do FPGA que gerou o evento
  uint8_t zona;          // 1 a 4; 0 = central
  uint8_t tipo;          // EV_...
  bool deg;
  bool teste;            // o evento veio de um teste (injecao de falha)
  const char *estado;    // estado da zona, ou da central, depois do evento
  const char *motivo;
};

// Em teste (injecao de falha) o motivo do alarme e o modo de teste que estava nas chaves.
static const char *MOTIVO_TESTE[8] = {
  "teste", "teste_so_a", "teste_so_b", "teste_b_antes", "teste_no_limite",
  "teste_b_depois", "teste_sensor_travado", "teste_falha_conexao"
};

static uint32_t ev_n = 0;        // eventos gerados
static uint32_t inc_n = 0;       // incidentes abertos
static uint32_t inc_atual = 0;   // incidente em andamento (0 = nenhum)

static uint32_t hora_agora();                  // definida em rede.h
static void evento_guarda(const Evento &e);    // definida em fpga.h: poe na fila

static void evento_novo(uint8_t tipo, uint8_t zona, const char *estado, bool deg,
                        const char *motivo, bool teste, uint8_t seq) {
  Evento e;
  e.n = ++ev_n;
  e.incidente = inc_atual;
  e.hora = hora_agora();
  e.ligada_ms = millis();
  e.seq = seq;
  e.zona = zona;
  e.tipo = tipo;
  e.deg = deg;
  e.teste = teste;
  e.estado = estado;
  e.motivo = motivo;
  evento_guarda(e);
}

// Compara o quadro anterior (a) com o novo (n) e gera os eventos.
// quem = "comando_remoto" ou "painel_local": quem pediu o arme ou o desarme.
static void compara_quadros(const Quadro &a, const Quadro &n, const char *quem) {

  // zonas primeiro: e o alarme de uma zona que abre o incidente
  for (int i = 0; i < 4; i++) {
    const Zona &za = a.z[i];
    const Zona &zn = n.z[i];
    uint8_t zona = i + 1;
    const char *est = NOME_ZONA[zn.estado];
    bool teste = zn.em_teste;

    if (!za.habilitada && zn.habilitada) evento_novo(EV_ZONA_HABILITADA, zona, est, zn.deg, "chave", teste, n.seq);
    if (za.habilitada && !zn.habilitada) evento_novo(EV_ZONA_ISOLADA, zona, est, zn.deg, "chave", teste, n.seq);
    if (!za.falha && zn.falha) evento_novo(EV_ZONA_FALHA, zona, est, zn.deg, "falha_na_zona", teste, n.seq);
    if (za.falha && !zn.falha) evento_novo(EV_ZONA_RECUPEROU, zona, est, zn.deg, "falha_sumiu", teste, n.seq);

    if (zn.estado != za.estado) {
      const char *sensor = teste ? MOTIVO_TESTE[zn.modo_teste]
                         : (zn.a && zn.b) ? "a_e_b" : zn.a ? "sensor_a" : zn.b ? "sensor_b" : "-";
      if (za.estado < 3 && zn.estado >= 3) {                 // primeira evidencia desta zona
        if (inc_atual == 0) inc_atual = ++inc_n;             // abre o incidente
        evento_novo(EV_ZONA_ALARME, zona, est, zn.deg, sensor, teste, n.seq);
      }
      if (zn.estado == 4) evento_novo(EV_ZONA_CONFIRMOU, zona, est, zn.deg, teste ? sensor : "a_e_b", teste, n.seq);
      if (zn.estado == 5) evento_novo(EV_ZONA_DEGRADOU, zona, est, zn.deg,
                                      teste ? sensor : zn.falha ? "falha_na_zona" : "sem_confirmacao", teste, n.seq);
    }

    // DEG apagou com a zona ligada, sem falha e com a central desarmada: foi o botao de reconhecer
    if (za.deg && !zn.deg && za.habilitada && zn.habilitada && !za.falha && !zn.falha && n.central == 0)
      evento_novo(EV_DEG_RECONHECIDO, zona, est, zn.deg, "botao", teste, n.seq);
  }

  if (!a.teste && n.teste) evento_novo(EV_TESTE_LIGADO, 0, NOME_CENTRAL[n.central], n.modo_deg, "chaves", true, n.seq);
  if (a.teste && !n.teste) evento_novo(EV_TESTE_DESLIGADO, 0, NOME_CENTRAL[n.central], n.modo_deg, "chaves", false, n.seq);

  // central
  if (n.central != a.central) {
    const char *est = NOME_CENTRAL[n.central];
    if (n.central == 1) evento_novo(EV_ARMOU, 0, est, n.modo_deg, quem, n.teste, n.seq);
    if (n.central == 2) evento_novo(EV_ATRASO, n.primeira, est, n.modo_deg, "primeira_zona", n.teste, n.seq);
    if (n.central == 3) evento_novo(EV_DISPARO, n.primeira, est, n.modo_deg, "primeira_zona", n.teste, n.seq);
    if (n.central == 0) {
      evento_novo(EV_DESARMOU, 0, est, n.modo_deg, quem, n.teste, n.seq);
      inc_atual = 0;                                         // o desarme fecha o incidente
    }
  }
}
