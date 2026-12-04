// quadro.h
// Recebe o quadro de 13 bytes que o FPGA manda pela serial e separa os campos.
// O formato esta no PROTOCOLO_ESP32.txt (bloco quadro.vhd do FPGA).
#pragma once
#include <stdint.h>
#include <string.h>

struct Zona {
  uint8_t estado;       // 0 isolada, 1 monitora, 2 vigia, 3 confirma, 4 alarme normal, 5 alarme degradado
  bool deg;             // LED DEG da zona
  bool falha;           // conector solto, ultrassom sem eco ou falha injetada
  bool habilitada;      // chave da zona
  bool a, b;            // sensor A / sensor B ja acusou desde o arme
  bool em_teste;        // esta zona esta em teste
  uint8_t modo_teste;   // 0 a 7
};

struct Quadro {
  uint8_t seq;          // numero de sequencia do FPGA
  uint8_t central;      // 0 desarmada, 1 armada, 2 atraso, 3 disparo
  bool modo_deg;        // alguma zona em DEG ou isolada
  bool teste;           // central em teste
  uint8_t primeira;     // primeira zona a disparar (1 a 4; 0 = nenhuma)
  Zona z[4];
  uint8_t resta;        // segundos que faltam do atraso
};

static const char *NOME_CENTRAL[4] = {"desarmada", "armada", "atraso", "disparo"};
static const char *NOME_ZONA[8] = {"isolada", "monitora", "vigia", "confirma", "alarme", "alarme_deg", "?", "?"};

static uint8_t q_buf[13];                 // bytes do quadro que esta chegando
static uint8_t q_n = 0;                   // quantos ja chegaram
static volatile uint32_t quadros_ok = 0;      // quadros validos
static volatile uint32_t quadros_ruins = 0;   // quadros com a conferencia errada

// Separa os campos de um quadro ja conferido.
static void quadro_separa(const uint8_t *b, Quadro &q) {
  q.seq = b[1];
  q.central = b[2] & 0x03;
  q.modo_deg = (b[2] & 0x04) != 0;
  q.teste = (b[2] & 0x08) != 0;
  q.primeira = (b[2] >> 4) & 0x07;
  for (int i = 0; i < 4; i++) {
    uint8_t e = b[3 + 2 * i];             // primeiro byte da zona
    uint8_t t = b[4 + 2 * i];             // segundo byte da zona
    q.z[i].estado = e & 0x07;
    q.z[i].deg = (e & 0x08) != 0;
    q.z[i].falha = (e & 0x10) != 0;
    q.z[i].habilitada = (e & 0x20) != 0;
    q.z[i].a = (e & 0x40) != 0;
    q.z[i].b = (e & 0x80) != 0;
    q.z[i].em_teste = (t & 0x01) != 0;
    q.z[i].modo_teste = (t >> 1) & 0x07;
  }
  q.resta = b[11] & 0x7F;
}

// Entrega um byte que chegou da serial.
// Devolve true quando esse byte fecha um quadro valido; os campos ficam em q.
static bool quadro_recebe(uint8_t dado, Quadro &q) {
  if (q_n == 0 && dado != 0xA5) return false;      // ainda esperando o cabecalho
  q_buf[q_n++] = dado;
  if (q_n < 13) return false;

  uint8_t x = 0;                                   // conferencia: XOR dos bytes 0 a 11
  for (int i = 0; i < 12; i++) x ^= q_buf[i];
  if (x == q_buf[12]) {
    quadro_separa(q_buf, q);
    q_n = 0;
    quadros_ok = quadros_ok + 1;
    return true;
  }

  // Nao bateu: o A5 achado era um dado, nao o cabecalho.
  // Procura o proximo A5 dentro do que ja chegou e continua dali.
  quadros_ruins = quadros_ruins + 1;
  uint8_t i = 1;
  while (i < 13 && q_buf[i] != 0xA5) i++;
  q_n = 13 - i;
  memmove(q_buf, q_buf + i, q_n);
  return false;
}

// Dois quadros dizem a mesma coisa? (nao olha a sequencia nem os segundos do atraso)
static bool quadro_igual(const Quadro &x, const Quadro &y) {
  if (x.central != y.central || x.modo_deg != y.modo_deg || x.teste != y.teste || x.primeira != y.primeira) return false;
  for (int i = 0; i < 4; i++) {
    const Zona &p = x.z[i], &r = y.z[i];
    if (p.estado != r.estado || p.deg != r.deg || p.falha != r.falha || p.habilitada != r.habilitada ||
        p.a != r.a || p.b != r.b || p.em_teste != r.em_teste || p.modo_teste != r.modo_teste) return false;
  }
  return true;
}
