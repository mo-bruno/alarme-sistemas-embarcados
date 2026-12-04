// comandos.h
// Pedido de arme ou desarme que chega da nuvem, no feed "comando", por exemplo:
//   {"cmd_id":"c-1041","acao":"armar","expira":1796180030}
// cmd_id identifica o pedido, acao e "armar" ou "desarmar" e expira e o horario
// limite (segundos desde 1970). A ESP32 so repassa ao FPGA; quem decide e a central.
#pragma once
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <stdlib.h>

#define ACAO_ARMAR     1
#define ACAO_DESARMAR  2

struct Comando {
  char id[28];
  uint8_t acao;          // ACAO_ARMAR ou ACAO_DESARMAR
  uint32_t expira;       // 0 = sem validade (so para o teste pelo monitor serial)
};

enum { R_ACEITO, R_RECUSADO, R_SEM_RESPOSTA, R_VENCIDO, R_INVALIDO, R_OCUPADO, R_SEM_RELOGIO, R_TOTAL };
static const char *NOME_RESULTADO[R_TOTAL] = {
  "aceito", "recusado", "sem_resposta", "vencido", "invalido", "ocupado", "sem_relogio"
};

struct Resposta {
  char id[28];
  uint8_t resultado;     // R_...
  uint8_t central;       // estado da central depois do comando
  bool repetido;         // pedido repetido: e o resultado ja conhecido
};

// Acha "chave":"texto" dentro do JSON e copia o texto para saida.
static bool campo_texto(const char *json, const char *chave, char *saida, size_t tam) {
  char alvo[24];
  snprintf(alvo, sizeof(alvo), "\"%s\"", chave);
  const char *p = strstr(json, alvo);
  if (!p) return false;
  p += strlen(alvo);
  while (*p == ' ') p++;
  if (*p != ':') return false;
  p++;
  while (*p == ' ') p++;
  if (*p != '"') return false;
  p++;
  size_t i = 0;
  while (*p && *p != '"') {
    if (i + 1 >= tam) return false;                // texto maior que o espaco: recusa
    saida[i++] = *p++;
  }
  if (*p != '"' || i == 0) return false;
  saida[i] = 0;
  return true;
}

// Acha "chave":numero dentro do JSON.
static bool campo_numero(const char *json, const char *chave, uint32_t &valor) {
  char alvo[24];
  snprintf(alvo, sizeof(alvo), "\"%s\"", chave);
  const char *p = strstr(json, alvo);
  if (!p) return false;
  p += strlen(alvo);
  while (*p == ' ') p++;
  if (*p != ':') return false;
  p++;
  while (*p == ' ') p++;
  if (*p < '0' || *p > '9') return false;
  valor = strtoul(p, NULL, 10);
  return true;
}

// Le o pedido. Devolve false se faltar campo ou se a acao for desconhecida.
static bool comando_le(const char *json, Comando &c) {
  char acao[12];
  memset(&c, 0, sizeof(c));
  if (!campo_texto(json, "cmd_id", c.id, sizeof(c.id))) return false;
  if (!campo_texto(json, "acao", acao, sizeof(acao))) return false;
  if (!campo_numero(json, "expira", c.expira)) return false;
  if (strcmp(acao, "armar") == 0) c.acao = ACAO_ARMAR;
  else if (strcmp(acao, "desarmar") == 0) c.acao = ACAO_DESARMAR;
  else return false;
  return true;
}

// ---- memoria dos ultimos pedidos ---------------------------------------------
// Um pedido repetido (mesmo cmd_id) recebe o resultado ja conhecido e NAO vai de
// novo ao FPGA. A memoria fica na RAM: depois de um reset ela comeca vazia, e por
// isso todo pedido tem validade curta.
#define N_MEMORIA 8
struct Lembranca { char id[28]; uint8_t resultado; uint8_t central; };
static Lembranca memoria[N_MEMORIA];
static uint8_t mem_pos = 0;

static const Lembranca *memoria_procura(const char *id) {
  for (int i = 0; i < N_MEMORIA; i++)
    if (memoria[i].id[0] && strcmp(memoria[i].id, id) == 0) return &memoria[i];
  return NULL;
}

static void memoria_guarda(const char *id, uint8_t resultado, uint8_t central) {
  strncpy(memoria[mem_pos].id, id, sizeof(memoria[mem_pos].id) - 1);
  memoria[mem_pos].id[sizeof(memoria[mem_pos].id) - 1] = 0;
  memoria[mem_pos].resultado = resultado;
  memoria[mem_pos].central = central;
  mem_pos = (mem_pos + 1) % N_MEMORIA;
}
