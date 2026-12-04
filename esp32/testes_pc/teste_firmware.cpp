// teste_firmware.cpp
// Roda a logica do firmware no PC, com um Arduino de mentira (pasta imitacao) e um
// FPGA de mentira (modelo_fpga.h). O relogio e falso: cada delay() faz o tempo andar
// e, a cada milissegundo, roda o FPGA de mentira e um ciclo da tarefa critica.
// Uso: ./teste <cenario> [arquivo]      (veja roda_testes.sh)

#include "Arduino.h"
#include "esp_system.h"
#include "esp_task_wdt.h"
#include "Preferences.h"
#include "WiFi.h"
#include "modelo_fpga.h"

uint32_t relogio_ms = 0;
void (*a_cada_ms)() = nullptr;
int pinos[40] = {0};
bool reiniciou = false;
uint32_t hora_falsa = 0;
SerialFalsa Serial, Serial2;
EspFalso ESP;
WiFiFalso WiFi;
esp_reset_reason_t motivo_falso = ESP_RST_POWERON;
int wdt_tempo_ms = 0, wdt_inscritas = 0, wdt_alimentado = 0;
std::string arquivo_guardado = "sai/guardado.txt";

#include "../alarme_esp32/alarme_esp32.ino"          // o firmware inteiro

static ModeloFpga fpga;
static bool critica_roda = true;       // a tarefa critica esta viva?
static bool ligada = false;            // o setup() ja terminou (a tarefa critica so nasce no fim dele)
static bool dentro = false;
static bool linhas_juntas = false;     // ARM_REQ e DISARM_REQ em 1 ao mesmo tempo (nunca pode)
static int casos = 0;
static size_t marca = 0;

static void passo_ms() {               // o que acontece a cada milissegundo
  if (dentro) return;
  dentro = true;
#if !MODO_SIMULADO
  fpga.passo();
  if (pinos[PINO_ARM_REQ] && pinos[PINO_DISARM_REQ]) linhas_juntas = true;
#endif
  if (ligada && critica_roda && !reiniciou) {
    fpga_ciclo();
    vigia_confere_rede();
    esp_task_wdt_reset();
  }
  dentro = false;
}

static void liga() {                   // liga a ESP32
  setup();
  ligada = true;
}

static void roda(uint32_t ms) {        // deixa o firmware rodar por um tempo
  uint32_t fim = relogio_ms + ms;
  while (relogio_ms < fim) loop();
}

static void (*mostra_mais)() = nullptr;

static void confere(bool c, const char *txt) {
  if (!c) {
    printf("ERRO em: %s\n--- ultimas linhas do monitor serial ---\n", txt);
    size_t ini = Serial.saida.size() > 1500 ? Serial.saida.size() - 1500 : 0;
    printf("%s\n", Serial.saida.c_str() + ini);
    if (mostra_mais) mostra_mais();
    exit(1);
  }
  printf("ok: %s\n", txt);
  casos++;
}

static std::string novo() {            // o que o firmware imprimiu desde a ultima chamada
  std::string s = Serial.saida.substr(marca);
  marca = Serial.saida.size();
  return s;
}
static bool tem(const std::string &s, const char *trecho) { return s.find(trecho) != std::string::npos; }
static int conta(const std::string &s, const char *trecho) {
  int n = 0;
  for (size_t p = s.find(trecho); p != std::string::npos; p = s.find(trecho, p + 1)) n++;
  return n;
}
static void tecla(char c) { Serial.entrada.push_back((uint8_t)c); }

// ---------------------------------------------------------------------------------
// Cenario "quadros": os 13 bytes, com os quadros que a simulacao do VHDL gerou
static void cen_quadros(const char *arq) {
  std::vector<std::vector<uint8_t>> qs;
  FILE *f = fopen(arq, "r");
  confere(f != nullptr, "abriu o arquivo com os quadros da simulacao do VHDL");
  char linha[200];
  while (fgets(linha, sizeof(linha), f)) {
    if (strncmp(linha, "QUADRO ", 7) != 0) continue;
    std::vector<uint8_t> q;
    for (int i = 0; i < 13; i++) { unsigned b; sscanf(linha + 7 + 2 * i, "%2x", &b); q.push_back((uint8_t)b); }
    qs.push_back(q);
  }
  fclose(f);
  confere(qs.size() >= 10, "a simulacao do VHDL deixou pelo menos 10 quadros");

  Quadro q;
  std::vector<Quadro> lidos;
  for (auto &v : qs) for (uint8_t b : v) if (quadro_recebe(b, q)) lidos.push_back(q);
  confere(lidos.size() == qs.size() && quadros_ruins == 0, "todos os quadros do VHDL passam na conferencia (cabecalho A5 e XOR)");

  // A50116E400080022002200015F
  const Quadro &a = lidos[1];
  confere(a.seq == 1 && a.central == 2 && a.modo_deg && !a.teste && a.primeira == 1 && a.resta == 1,
          "quadro 1 do VHDL: central em atraso, primeira zona 1, modo degradado, falta 1 s");
  confere(a.z[0].estado == 4 && a.z[0].habilitada && a.z[0].a && a.z[0].b && !a.z[0].deg && !a.z[0].falha,
          "quadro 1 do VHDL: zona 1 em alarme normal, com A e B");
  confere(a.z[1].estado == 0 && a.z[1].deg && !a.z[1].habilitada && a.z[2].estado == 2 && a.z[3].estado == 2,
          "quadro 1 do VHDL: zona 2 isolada com DEG, zonas 3 e 4 vigiando");
  // A50717E40008006D0022000016
  const Quadro &b = lidos[7];
  confere(b.central == 3 && b.z[2].estado == 5 && b.z[2].deg && b.z[2].a && !b.z[2].b,
          "quadro 7 do VHDL: disparo, zona 3 em alarme degradado so com o sensor A");
  // A50D1F230B0800220022000097
  const Quadro &c = lidos[13];
  confere(c.central == 3 && c.teste && c.z[0].estado == 3 && c.z[0].em_teste && c.z[0].modo_teste == 5 && !c.z[1].em_teste,
          "quadro 13 do VHDL: teste na zona 1, modo 101");

  // erros na serial
  uint32_t bons = quadros_ok;
  std::vector<uint8_t> ruim = qs[3];
  ruim[5] ^= 0x04;
  bool aceitou = false;
  for (uint8_t x : ruim) if (quadro_recebe(x, q)) aceitou = true;
  confere(!aceitou && quadros_ruins == 1 && quadros_ok == bons, "quadro com um bit trocado: recusado e contado");
  aceitou = false;
  for (uint8_t x : qs[4]) if (quadro_recebe(x, q)) aceitou = true;
  confere(aceitou && q.seq == qs[4][1], "o quadro seguinte ao estragado e aceito normalmente");

  uint8_t lixo[] = {0x00, 0x37, 0xFF, 0x12};
  for (uint8_t x : lixo) quadro_recebe(x, q);
  aceitou = false;
  for (uint8_t x : qs[5]) if (quadro_recebe(x, q)) aceitou = true;
  confere(aceitou, "lixo antes do cabecalho: ignorado, o quadro e aceito");

  // um A5 perdido no meio do lixo, a 3 bytes do quadro de verdade
  uint8_t falso[] = {0xA5, 0x01, 0x02};
  for (uint8_t x : falso) quadro_recebe(x, q);
  int n = 0;
  for (uint8_t x : qs[6]) if (quadro_recebe(x, q)) n++;
  for (uint8_t x : qs[7]) if (quadro_recebe(x, q)) n++;
  confere(n == 2 && q.seq == qs[7][1], "A5 falso antes do quadro: a recepcao se acerta sozinha e nao perde nenhum quadro");

  // meio quadro (a ESP32 ligou no meio de uma transmissao) e depois quadros inteiros
  for (int i = 6; i < 13; i++) quadro_recebe(qs[8][i], q);
  n = 0;
  for (uint8_t x : qs[9]) if (quadro_recebe(x, q)) n++;
  for (uint8_t x : qs[10]) if (quadro_recebe(x, q)) n++;
  confere(n >= 1 && q.seq == qs[10][1], "meio quadro no comeco: no maximo um quadro e perdido ate acertar");
}

// ---------------------------------------------------------------------------------
// Cenario "vhdl": os quadros do VHDL passando pelo firmware inteiro (eventos)
static void cen_vhdl(const char *arq) {
  fpga.ligado = false;                               // aqui quem fala e o arquivo
  liga();
  FILE *f = fopen(arq, "r");
  confere(f != nullptr, "abriu o arquivo com os quadros da simulacao do VHDL");
  char linha[200];
  while (fgets(linha, sizeof(linha), f)) {
    if (strncmp(linha, "QUADRO ", 7) != 0) continue;
    for (int i = 0; i < 13; i++) { unsigned b; sscanf(linha + 7 + 2 * i, "%2x", &b); Serial2.entrada.push_back((uint8_t)b); }
    roda(200);
  }
  fclose(f);
  std::string s = novo();
  printf("%s", s.c_str());
  confere(tem(s, "sincronizou | desarmada"), "primeiro quadro: a ESP32 sincroniza com a central desarmada");
  confere(tem(s, "zona_alarme zona 1") && tem(s, "zona_confirmou zona 1") && tem(s, "atraso zona 1"),
          "zona 1: alarme, confirmacao e atraso viram eventos");
  confere(tem(s, "disparo zona 1") && tem(s, "zona_alarme zona 3") && tem(s, "zona_degradou zona 3 | alarme_deg | motivo: sem_confirmacao | DEG"),
          "disparo e zona 3 degradada viram eventos");
  confere(tem(s, "desarmou") && tem(s, "deg_reconhecido zona 3"), "desarme e reconhecimento do DEG viram eventos");
  confere(tem(s, "teste_ligado") && tem(s, "zona_alarme zona 1 | confirma | motivo: teste_b_depois | TESTE"),
          "injecao de falha: os eventos saem marcados como TESTE");
  confere(conta(s, "incidente 1") >= 6 && tem(s, "incidente 2") && !tem(s, "incidente 3"),
          "os eventos do mesmo ciclo de alarme ficam no mesmo incidente; o teste abre o incidente 2");
}

// ---------------------------------------------------------------------------------
// Cenario "ligacao": a conversa com o FPGA pelos pinos (sem rede)
#if !MODO_SIMULADO
static void cen_ligacao() {
  liga();
  roda(1200);
  std::string s = novo();
  confere(tem(s, "REDE DESLIGADA") && tem(s, "sincronizou | desarmada | motivo: primeiro_quadro"),
          "sem segredos.h a rede fica desligada e o primeiro quadro sincroniza a ESP32");
  confere(!fpga.evt && fpga.maior_pulso_ack >= 2 && fpga.maior_pulso_ack <= 3,
          "quadro valido com EVT_REQ em 1: pulso de EVT_ACK de 2 a 3 ms e o FPGA baixa o EVT_REQ");
  int b0 = fpga.bordas_hb;
  roda(5000);
  confere(fpga.bordas_hb - b0 == 10 && fpga.viva, "heartbeat: 10 bordas em 5 s (uma a cada 500 ms) e o FPGA ve a ESP32 viva");
  confere(quadros_ok >= 6 && quadros_ruins == 0 && !tem(novo(), "[evento"), "quadros de rotina (1 por segundo) nao geram evento");

  tecla('a');
  roda(400);
  s = novo();
  confere(fpga.pedidos_arme == 1 && tem(s, "[comando tecla-1] aceito | central: armada"), "tecla a: pedido de arme aceito pelo FPGA");
  confere(tem(s, "armou | armada | motivo: comando_remoto"), "o arme aparece como evento, com o motivo comando_remoto");
  confere(!pinos[PINO_ARM_REQ] && !pinos[PINO_DISARM_REQ] && !fpga.ack, "fim do pedido: linhas soltas e CMD_ACK de volta a 0");

  tecla('d');
  roda(400);
  s = novo();
  confere(fpga.pedidos_desarme == 1 && tem(s, "[comando tecla-2] aceito | central: desarmada") && tem(s, "desarmou | desarmada | motivo: comando_remoto"),
          "tecla d: desarme aceito e registrado");

  fpga.pode_armar = false;
  tecla('a');
  roda(400);
  s = novo();
  confere(fpga.pedidos_arme == 2 && tem(s, "[comando tecla-3] recusado | central: desarmada") && !tem(s, "armou"),
          "arme recusado pela central: a ESP32 mostra recusado e nada muda");
  fpga.pode_armar = true;

  // intrusao, do jeito que o FPGA conta
  roda(300);
  fpga.arma_painel();
  roda(100);
  confere(tem(novo(), "armou | armada | motivo: painel_local"), "arme pelo botao da placa: evento com o motivo painel_local");
  fpga.zona(1, 3, true, false); fpga.central = 2; fpga.primeira = 1; fpga.resta = 5;
  roda(100);
  s = novo();
  confere(tem(s, "zona_alarme zona 1 | confirma | motivo: sensor_a | incidente 1") && tem(s, "atraso zona 1 | atraso | motivo: primeira_zona | incidente 1"),
          "primeiro sensor: evento da zona abre o incidente 1 e a central entra em atraso");
  fpga.zona(1, 4, true, true);
  roda(100);
  confere(tem(novo(), "zona_confirmou zona 1 | alarme | motivo: a_e_b | incidente 1"), "segundo sensor: confirmacao no MESMO incidente");
  fpga.central = 3; fpga.resta = 0;
  roda(100);
  confere(tem(novo(), "disparo zona 1 | disparo | motivo: primeira_zona | incidente 1"), "fim do atraso: evento de disparo");
  fpga.zona(3, 3, true, false);
  roda(100);
  fpga.zona(3, 5, true, false, true);
  roda(100);
  s = novo();
  confere(tem(s, "zona_alarme zona 3 | confirma | motivo: sensor_a | incidente 1") && tem(s, "zona_degradou zona 3 | alarme_deg | motivo: sem_confirmacao | DEG | incidente 1"),
          "outra zona no mesmo disparo: mesmo incidente; sem confirmacao, alarme degradado");
  fpga.desarma();
  roda(100);
  s = novo();
  confere(tem(s, "desarmou | desarmada | motivo: painel_local | DEG | incidente 1"), "desarme fecha o incidente 1 (o DEG continua guardado)");
  fpga.zona(3, 1, false, false);
  roda(100);
  confere(tem(novo(), "deg_reconhecido zona 3 | monitora | motivo: botao"), "DEG apagado com a central desarmada: evento de reconhecimento");
  fpga.arma_painel();
  fpga.zona(2, 3, false, true); fpga.central = 2; fpga.primeira = 2;
  roda(100);
  s = novo();
  confere(tem(s, "zona_alarme zona 2 | confirma | motivo: sensor_b | incidente 2"), "novo alarme depois do desarme: incidente 2");
  fpga.desarma();
  roda(100);
  novo();

  // zona isolada pela chave e falha
  fpga.z[3] = 0x08;                                  // isolada, com DEG
  fpga.deg = true;
  roda(100);
  confere(tem(novo(), "zona_isolada zona 4 | isolada | motivo: chave | DEG"), "chave da zona desligada: evento de zona isolada");
  fpga.z[3] = 0x21; fpga.deg = false;
  fpga.zona(2, 1, false, false, true, true);
  roda(100);
  s = novo();
  confere(tem(s, "zona_habilitada zona 4") && tem(s, "zona_falha zona 2 | monitora | motivo: falha_na_zona | DEG"), "falha de conexao numa zona: evento de falha");
  fpga.zona(2, 1, false, false);
  roda(100);
  s = novo();
  confere(tem(s, "zona_recuperou zona 2") && !tem(s, "deg_reconhecido"), "falha sumiu: evento de recuperacao (e nao de reconhecimento)");

  // erro na serial
  uint32_t ruins = quadros_ruins;
  fpga.estraga = true;
  roda(2500);
  s = novo();
  confere(quadros_ruins == ruins + 1 && !tem(s, "[evento") && fpga_ok, "quadro estragado na serial: descartado, sem evento falso");

  // FPGA mudo
  fpga.ligado = false;
  roda(9000);
  s = novo();
  confere(tem(s, "fpga_mudo | desarmada | motivo: sem_quadro") && tem(s, "FPGA: sem quadros") && !fpga_ok, "3 s sem quadro: evento fpga_mudo e aviso no monitor");
  tecla('d');
  roda(1000);
  s = novo();
  confere(tem(s, "[comando tecla-4] sem_resposta") && !pinos[PINO_ARM_REQ] && !pinos[PINO_DISARM_REQ],
          "pedido sem resposta do FPGA: desiste em 500 ms e solta a linha");
  fpga.ligado = true;
  roda(1500);
  confere(tem(novo(), "fpga_voltou") && fpga_ok, "quadros de volta: evento fpga_voltou");
  tecla('e');
  roda(50);
  s = novo();
  confere(tem(s, "CENTRAL: desarmada") && tem(s, "zona 4: monitora") && tem(s, "Rede: desligada") && tem(s, "Pinos agora: EVT_REQ=0 CMD_ACK=0"),
          "tecla e: mostra o estado inteiro e o nivel dos pinos");
  tecla('x');
  roda(4500);
  s = novo();
  confere(tem(s, "39 bytes crus") && conta(s, "\n  A5 ") == 3, "tecla x: mostra 3 quadros crus em hexadecimal, cada um comecando com A5");
  fpga.ligado = false;
  tecla('x');
  roda(4500);
  confere(tem(novo(), "0 bytes crus") , "tecla x sem FPGA: avisa que nao chegou nenhum byte");
  fpga.ligado = true;
  roda(1500);
  novo();
  confere(!linhas_juntas, "em nenhum momento ARM_REQ e DISARM_REQ ficaram em 1 juntas");
  confere(eventos_perdidos == 0 && uxQueueMessagesWaiting(fila_eventos) == 0, "sem rede configurada, a fila de eventos nao enche");
}

// ---------------------------------------------------------------------------------
// Cenario "rede": Wi-Fi, MQTT, limite de envios e comandos pela nuvem
#define HORA 1764640000u
static const char *T_CMD = "usuario_teste/feeds/comando";

static std::string campo(const std::string &json, const char *chave) {     // valor de "chave" no JSON
  std::string alvo = std::string("\"") + chave + "\":";
  size_t p = json.find(alvo);
  if (p == std::string::npos) return "";
  p += alvo.size();
  size_t f = json.find_first_of(",}", p);
  std::string v = json.substr(p, f - p);
  if (!v.empty() && v[0] == '"') v = v.substr(1, v.size() - 2);
  return v;
}
static const Publicado *ultimo(const char *feed) {
  for (int i = (int)mqtt.publicados.size() - 1; i >= 0; i--)
    if (mqtt.publicados[i].topico == std::string("usuario_teste/feeds/") + feed) return &mqtt.publicados[i];
  return nullptr;
}
static void manda_cmd(const char *id, const char *acao, uint32_t expira) {
  char t[160];
  snprintf(t, sizeof(t), "{\"cmd_id\":\"%s\",\"acao\":\"%s\",\"expira\":%u}", id, acao, expira);
  mqtt.chegando.push_back({T_CMD, t});
}
static int maior_janela() {                          // maior numero de envios em 60 s seguidos
  int maior = 0;
  for (size_t i = 0; i < mqtt.publicados.size(); i++) {
    int n = 0;
    for (size_t j = i; j < mqtt.publicados.size() && mqtt.publicados[j].ms - mqtt.publicados[i].ms < 60000; j++) n++;
    if (n > maior) maior = n;
  }
  return maior;
}

static void mostra_publicados() {
  printf("--- ultimos envios (t = %u ms) ---\n", relogio_ms);
  size_t ini = mqtt.publicados.size() > 14 ? mqtt.publicados.size() - 14 : 0;
  for (size_t i = ini; i < mqtt.publicados.size(); i++)
    printf("%9u %s %s %s\n", mqtt.publicados[i].ms, mqtt.publicados[i].ok ? "ok  " : "FALHOU", mqtt.publicados[i].topico.c_str() + 20, mqtt.publicados[i].texto.c_str());
}

static void cen_rede() {
  mostra_mais = mostra_publicados;
  liga();
  confere(rede_ligada && tls.ca == CERTIFICADOS && tls.espera == 20, "com segredos.h: rede ligada e TLS conferindo o certificado do servidor");
  confere(mqtt.servidor == "io.adafruit.com" && mqtt.porta == 8883 && mqtt.limpa && mqtt.keep == 15, "MQTT em io.adafruit.com:8883, sessao limpa");

  // Wi-Fi fora do ar: tentativas com intervalo crescente
  roda(200000);
  std::vector<uint32_t> &t = WiFi.tentativas;
  confere(t.size() == 6, "Wi-Fi fora do ar por 200 s: 6 tentativas");
  auto perto = [](uint32_t a, uint32_t b) { return a + 20 >= b && a <= b + 20; };
  confere(perto(t[1] - t[0], 8000) && perto(t[2] - t[1], 16000) && perto(t[3] - t[2], 32000) && perto(t[4] - t[3], 60000) && perto(t[5] - t[4], 60000),
          "intervalo entre as tentativas: 8, 16, 32, 60 e 60 s");
  confere(mqtt.tentativas.empty() && uxQueueMessagesWaiting(fila_eventos) == 0 && tem_ev, "sem Wi-Fi: nem tenta o MQTT, e o evento fica guardado");
  confere(fpga.viva && fpga_ok, "sem Wi-Fi a conversa com o FPGA continua normal");

  // Wi-Fi volta, mas o relogio ainda nao
  WiFi.no_ar = true;
  roda(70000);
  confere(WiFi.status() == WL_CONNECTED && mqtt.tentativas.size() >= 1, "Wi-Fi de volta: conecta e, sem relogio, espera 20 s antes de tentar o MQTT");
  std::string s = novo();
  confere(tem(s, "MQTT: conectado") && mqtt.inscritos.size() == 3 && mqtt.inscritos[0] == T_CMD, "MQTT conectado e inscrito no feed comando");
  confere(mqtt.publicados.size() >= 3 && mqtt.publicados[0].topico == "usuario_teste/feeds/conexao" &&
          mqtt.publicados[1].topico == "usuario_teste/feeds/estado" && mqtt.publicados[2].topico == "usuario_teste/feeds/eventos",
          "primeiros envios, nesta ordem: conexao, estado e o evento que estava guardado");
  bool q1 = true;
  for (auto &p : mqtt.publicados) if (p.qos != 1 || p.retido || !p.ok) q1 = false;
  confere(q1, "todos os envios com QoS 1 e sem retain");
  confere(campo(mqtt.publicados[2].texto, "event_id") == "b1-1" && campo(mqtt.publicados[2].texto, "tipo") == "sincronizou" &&
          campo(mqtt.publicados[2].texto, "hora") == "0" && atol(campo(mqtt.publicados[2].texto, "espera_ms").c_str()) > 200000,
          "evento antigo: sai com hora 0 e com o tempo que esperou na fila (espera_ms)");

  // comando sem relogio
  manda_cmd("c-0", "armar", HORA + 30);
  roda(500);
  confere(campo(ultimo("resposta")->texto, "resultado") == "sem_relogio" && fpga.pedidos_arme == 0, "comando sem relogio certo: recusado, nao vai ao FPGA");

  hora_falsa = HORA;
  roda(21000);
  const Publicado *c = ultimo("conexao");
  confere(campo(c->texto, "on") == "1" && campo(c->texto, "boot") == "1" && campo(c->texto, "fpga") == "1" && campo(c->texto, "central") == "desarmada" &&
          campo(c->texto, "hora") != "0", "conexao: viva, com boot, FPGA, central e hora");
  int n_con = 0;
  for (auto &p : mqtt.publicados) if (p.topico == "usuario_teste/feeds/conexao") n_con++;
  confere(n_con >= 4, "conexao sai a cada 20 s");

  // comandos pela nuvem
  manda_cmd("c-1", "armar", HORA + 30);
  roda(1500);
  const Publicado *r = ultimo("resposta");
  confere(fpga.pedidos_arme == 1 && campo(r->texto, "cmd_id") == "c-1" && campo(r->texto, "resultado") == "aceito" &&
          campo(r->texto, "central") == "armada" && campo(r->texto, "repetido") == "0", "comando de arme valido: FPGA aceita, resposta com o mesmo cmd_id");
  confere(campo(ultimo("estado")->texto, "central") == "armada" && campo(ultimo("eventos")->texto, "motivo") == "comando_remoto",
          "o estado e o evento do arme chegam na nuvem");
  manda_cmd("c-1", "armar", HORA + 30);
  roda(1500);
  r = ultimo("resposta");
  confere(fpga.pedidos_arme == 1 && campo(r->texto, "resultado") == "aceito" && campo(r->texto, "repetido") == "1",
          "mesmo cmd_id de novo: devolve o resultado conhecido e NAO pede outra vez ao FPGA");
  manda_cmd("c-2", "desarmar", HORA - 1);
  roda(1500);
  confere(campo(ultimo("resposta")->texto, "resultado") == "vencido" && fpga.pedidos_desarme == 0, "comando vencido: recusado, nao vai ao FPGA");
  manda_cmd("c-3", "desarmar", HORA + 4000);
  roda(1500);
  confere(campo(ultimo("resposta")->texto, "resultado") == "invalido" && fpga.pedidos_desarme == 0, "validade longa demais: invalido");
  manda_cmd("c-4", "explodir", HORA + 60);
  roda(1500);
  confere(campo(ultimo("resposta")->texto, "cmd_id") == "c-4" && campo(ultimo("resposta")->texto, "resultado") == "invalido", "acao desconhecida: invalido");
  size_t antes = mqtt.publicados.size();
  int n_resp = 0, n_resp2 = 0;
  for (auto &p : mqtt.publicados) if (p.topico == "usuario_teste/feeds/resposta") n_resp++;
  mqtt.chegando.push_back({T_CMD, "liga ai"});
  mqtt.chegando.push_back({"usuario_teste/throttle", "calma"});
  roda(1500);
  for (auto &p : mqtt.publicados) if (p.topico == "usuario_teste/feeds/resposta") n_resp2++;
  s = novo();
  confere(n_resp2 == n_resp && tem(s, "texto invalido: liga ai") && tem(s, "[adafruit] usuario_teste/throttle: calma") && mqtt.publicados.size() >= antes,
          "texto que nao e comando: ignorado; aviso do Adafruit IO aparece no monitor");
  mqtt.chegando.push_back({T_CMD, "{ \"expira\" : 1764640060 , \"acao\" : \"desarmar\" , \"cmd_id\" : \"c-5\" }"});
  roda(1500);
  confere(campo(ultimo("resposta")->texto, "cmd_id") == "c-5" && campo(ultimo("resposta")->texto, "resultado") == "aceito" && fpga.pedidos_desarme == 1,
          "JSON com espacos e campos em outra ordem: entendido; desarme aceito");
  manda_cmd("c-6", "armar", HORA + 30);
  manda_cmd("c-7", "desarmar", HORA + 30);
  roda(3000);
  int ocupado = 0, aceito6 = 0;
  for (auto &p : mqtt.publicados) {
    if (campo(p.texto, "cmd_id") == "c-7" && campo(p.texto, "resultado") == "ocupado") ocupado++;
    if (campo(p.texto, "cmd_id") == "c-6" && campo(p.texto, "resultado") == "aceito") aceito6++;
  }
  confere(ocupado == 1 && aceito6 == 1 && fpga.pedidos_arme == 2 && fpga.pedidos_desarme == 1, "dois comandos ao mesmo tempo: o primeiro vai, o segundo recebe ocupado");
  manda_cmd("c-8", "desarmar", HORA + 30);
  roda(3000);
  confere(campo(ultimo("resposta")->texto, "resultado") == "aceito" && fpga.central == 0, "desarme pela nuvem: aceito");

  // rajada de eventos: o limite de envios segura, nada se perde e a ordem se mantem
  roda(60000);
  size_t ini = mqtt.publicados.size();
  uint32_t ev0 = ev_n;
  for (int i = 0; i < 12; i++) {
    fpga.z[3] = 0x08; fpga.deg = true; roda(150);
    fpga.z[3] = 0x21; fpga.deg = false; roda(150);
  }
  confere(ev_n - ev0 == 24, "rajada: 24 eventos em 4 s");
  roda(150000);
  std::vector<long> ids;
  for (size_t i = ini; i < mqtt.publicados.size(); i++)
    if (mqtt.publicados[i].topico == "usuario_teste/feeds/eventos") ids.push_back(atol(campo(mqtt.publicados[i].texto, "event_id").c_str() + 3));
  bool em_ordem = ids.size() == 24;
  for (size_t i = 1; i < ids.size(); i++) if (ids[i] != ids[i - 1] + 1) em_ordem = false;
  confere(em_ordem && eventos_perdidos == 0, "os 24 eventos chegam na nuvem, em ordem e sem repetir");
  confere(maior_janela() <= LIMITE_POR_MINUTO, "em nenhum minuto saem mais de 24 mensagens (o limite do Adafruit IO gratuito e 30)");
  uint32_t maior_vao = 0, ant = 0;
  for (auto &p : mqtt.publicados)
    if (p.topico == "usuario_teste/feeds/conexao") { if (ant && p.ms - ant > maior_vao) maior_vao = p.ms - ant; ant = p.ms; }
  confere(maior_vao < 25000, "mesmo na rajada, o conexao continua saindo (nunca passa de 25 s sem ele)");

  // o servidor nao confirma os envios do feed eventos: o evento e reenviado depois, com o mesmo event_id
  roda(60000);
  mqtt.recusa = "eventos";
  fpga.z[3] = 0x08; fpga.deg = true;
  roda(8000);
  std::string id_falhou;
  for (auto &p : mqtt.publicados) if (!p.ok && p.topico == "usuario_teste/feeds/eventos") id_falhou = campo(p.texto, "event_id");
  confere(!id_falhou.empty() && tem(novo(), "MQTT: caiu"), "envio de evento sem confirmacao do servidor: a conexao cai e o evento fica guardado");
  size_t n_tent = mqtt.tentativas.size();
  roda(60000);
  confere(mqtt.tentativas.size() - n_tent <= 4, "conexao que cai logo depois de conectar: as tentativas vao espacando (nao martela o servidor)");
  mqtt.recusa = "";
  roda(130000);
  int chegou = 0;
  for (auto &p : mqtt.publicados) if (p.ok && campo(p.texto, "event_id") == id_falhou) chegou++;
  confere(chegou == 1 && mqtt.connected(), "o evento que falhou e reenviado com o MESMO event_id e chega uma vez so");

  // o servidor para de confirmar tudo por um tempo
  mqtt.aceita_envio = false;
  fpga.z[3] = 0x21; fpga.deg = false;
  roda(30000);
  mqtt.aceita_envio = true;
  roda(130000);
  confere(mqtt.connected() && campo(ultimo("estado")->texto, "deg") == "0" && ultimo("estado")->ok &&
          campo(ultimo("eventos")->texto, "tipo") == "zona_habilitada" && ultimo("eventos")->ok && !tem_ev && !estado_sujo,
          "servidor sem confirmar nada por 30 s: quando volta, o estado e o evento pendentes sao entregues");

  // Wi-Fi cai com eventos acontecendo: ficam na fila e saem quando volta
  WiFi.no_ar = false;
  roda(1000);
  uint32_t ev1 = ev_n;
  fpga.z[3] = 0x08; fpga.deg = true; roda(200);
  fpga.arma_painel(); roda(200);
  fpga.zona(1, 3, true, false); fpga.central = 2; fpga.primeira = 1; roda(200);
  fpga.zona(1, 4, true, true); fpga.central = 3; roda(200);
  confere(ev_n - ev1 == 6 && fpga_ok, "Wi-Fi fora: a ESP32 continua recebendo o FPGA e gerando eventos");
  roda(20000);
  ini = mqtt.publicados.size();
  WiFi.no_ar = true;
  roda(120000);
  ids.clear();
  for (size_t i = ini; i < mqtt.publicados.size(); i++)
    if (mqtt.publicados[i].topico == "usuario_teste/feeds/eventos" && mqtt.publicados[i].ok) ids.push_back(atol(campo(mqtt.publicados[i].texto, "event_id").c_str() + 3));
  confere(ids.size() == 6 && ids[0] == (long)ev1 + 1 && ids[5] == (long)ev1 + 6, "Wi-Fi de volta: os 6 eventos guardados saem, em ordem");
  confere(campo(ultimo("estado")->texto, "central") == "disparo" && campo(ultimo("eventos")->texto, "incident_id").substr(0, 4) == "b1-i",
          "e o estado atual (disparo) e publicado de novo");

  // fila cheia: sai o mais antigo, fica o mais novo
  WiFi.no_ar = false;
  roda(1000);
  fpga.desarma(); roda(200);
  uint32_t ev2 = ev_n;
  uint32_t ja_guardados = uxQueueMessagesWaiting(fila_eventos) + (tem_ev ? 1 : 0);
  for (int i = 0; i < 20; i++) {
    fpga.z[3] = 0x21; fpga.deg = false; roda(120);
    fpga.z[3] = 0x08; fpga.deg = true; roda(120);
  }
  confere(ev_n - ev2 == 40 && eventos_perdidos == 40 + ja_guardados - (TAM_FILA_EVENTOS + 1),
          "40 eventos sem rede: so cabem 33 guardados (32 na fila e 1 na mao); os mais antigos saem e sao contados");
  WiFi.no_ar = true;
  roda(200000);
  confere(campo(ultimo("eventos")->texto, "event_id") == std::string("b1-") + std::to_string(ev_n), "o evento mais novo nao se perde");
  confere(atoi(campo(ultimo("conexao")->texto, "perdidos").c_str()) == (int)eventos_perdidos, "a contagem de eventos perdidos vai no conexao");
  confere(maior_janela() <= LIMITE_POR_MINUTO, "o limite de envios valeu o tempo todo");
  confere(!linhas_juntas, "em nenhum momento ARM_REQ e DISARM_REQ ficaram em 1 juntas");

  // guarda tudo o que foi publicado, para conferir o JSON com outra ferramenta
  FILE *f = fopen("sai/publicados.txt", "w");
  for (auto &p : mqtt.publicados) fprintf(f, "%s\t%s\n", p.topico.c_str(), p.texto.c_str());
  fclose(f);
}

// ---------------------------------------------------------------------------------
// Cenarios "vigia1" e "vigia2": watchdogs e recuperacao (o 2 e a ESP32 depois do reset)
static void cen_vigia1() {
  WiFi.no_ar = true;
  hora_falsa = HORA;
  liga();
  vigia_inscreve();
  confere(n_boot == 1 && tem(novo(), "boot numero 1 | ultimo reset: energia_ou_pino_en"), "primeiro boot: contador em 1 e motivo do reset mostrado");
  confere(wdt_tempo_ms == 8000 && wdt_inscritas == 1, "Task Watchdog em 8 s, com a tarefa critica inscrita");
  roda(30000);
  int a0 = wdt_alimentado;
  roda(1000);
  confere(wdt_alimentado - a0 >= 990 && mqtt.connected(), "funcionando: o watchdog e alimentado a cada ciclo de 1 ms");

  // a tarefa critica trava: para o heartbeat, e o FPGA aperta o reset
  critica_roda = false;
  a0 = wdt_alimentado;
  delay(2400);
  confere(fpga.viva && wdt_alimentado == a0, "tarefa critica travada: o watchdog deixa de ser alimentado (a ESP32 real reinicia em 8 s)");
  delay(700);
  confere(!fpga.viva && fpga.resets == 0, "3 s sem borda no heartbeat: o FPGA da a ESP32 como travada (LD15 apaga)");
  delay(9300);
  confere(fpga.resets == 0, "12,4 s travada: o FPGA ainda nao apertou o reset");
  delay(900);
  confere(fpga.resets == 1 && fpga.ms_em_reset == 200 && !fpga.rst, "13 s sem heartbeat: o FPGA aperta o reset da ESP32 por 200 ms (REINICIA_ESP)");
  delay(40000);
  confere(fpga.resets == 3 && fpga.ms_em_reset == 600, "se a ESP32 nao volta, o FPGA tenta 3 vezes e para");
  critica_roda = true;
  delay(600);
  confere(fpga.viva, "heartbeat de volta: o FPGA volta a aceitar pedidos");

  // teste de travamento pedido pelo monitor: guarda a hora para medir a recuperacao
  hora_falsa = HORA + 100;
  rede_viva_ms = millis();
  tecla('t');
  roda(100);
  confere(trava == 1 && guardado.getUInt("trava", 0) == HORA + 100, "tecla t: a hora do travamento fica guardada na flash");
  trava = 0;

  // a tarefa da rede trava: a tarefa critica percebe e reinicia
  delay(89000);
  confere(!reiniciou, "rede parada por 89 s: ainda espera");
  delay(2000);
  confere(reiniciou && guardado.getUChar("causa", 0) == 1 && tem(novo(), "VIGIA: a tarefa da rede parou"), "rede parada por mais de 90 s: guarda o motivo e reinicia a ESP32");
}

static void cen_vigia2() {
  motivo_falso = ESP_RST_SW;
  WiFi.no_ar = true;
  hora_falsa = HORA + 100 + 14;                      // 14 s depois do travamento
  liga();
  std::string s = novo();
  confere(n_boot == 2 && tem(s, "boot numero 2 | ultimo reset: rede_travada"), "depois do reset: boot 2 e o motivo guardado (rede_travada)");
  confere(guardado.getUChar("causa", 9) == 0 && hora_da_trava == HORA + 100, "o motivo e apagado da flash e a hora do travamento e lida");
  roda(15000);
  s = novo();
  confere(tem(s, "sincronizou") && tem(s, "FPGA: primeiro quadro"), "a ESP32 rele o estado inteiro do FPGA no primeiro quadro");
  confere(mqtt.connected() && tem(s, "RECUPERACAO MEDIDA:"), "MQTT reconectado e recuperacao medida");
  const Publicado *c = ultimo("conexao");
  long rec = atol(campo(c->texto, "recuperacao_s").c_str());
  confere(campo(c->texto, "boot") == "2" && campo(c->texto, "reset") == "rede_travada" && rec >= 14 && rec <= 16,
          "o conexao leva o boot, o motivo do reset e a recuperacao medida (14 s)");
  manda_cmd("antigo", "armar", HORA + 60);            // pedido de antes do reset, ja vencido
  roda(1500);
  confere(campo(ultimo("resposta")->texto, "resultado") == "vencido" && fpga.pedidos_arme == 0, "comando antigo depois do reset: vencido, nao e executado");
  motivo_falso = ESP_RST_TASK_WDT;
  confere(std::string(nome_do_reset(esp_reset_reason())) == "watchdog_de_tarefa", "reset pelo Task Watchdog: o motivo sai como watchdog_de_tarefa");
}
#endif

// ---------------------------------------------------------------------------------
// Cenario "simulado": MODO_SIMULADO = 1, sem Basys e sem rede
#if MODO_SIMULADO
static void cen_simulado() {
  liga();
  roda(3500);
  std::string s = novo();
  confere(tem(s, "MODO SIMULADO") && tem(s, "sincronizou | desarmada") && quadros_ok >= 3 && quadros_ruins == 0,
          "o FPGA de mentira manda quadros validos e a ESP32 sincroniza");
  tecla('A');
  roda(200);
  confere(tem(novo(), "armou | armada | motivo: painel_local"), "tecla A: arma pelo painel");
  tecla('1');
  roda(200);
  s = novo();
  confere(tem(s, "zona_alarme zona 1 | confirma | motivo: sensor_a | incidente 1") && tem(s, "atraso zona 1"), "tecla 1: sensor A da zona 1 e inicio do atraso");
  roda(1000);
  confere(tem(novo(), "zona_confirmou zona 1 | alarme | motivo: a_e_b | incidente 1"), "1 s depois: o sensor B confirma");
  roda(5000);
  confere(tem(novo(), "disparo zona 1 | disparo"), "5 s depois: disparo");
  tecla('D');
  roda(200);
  confere(tem(novo(), "desarmou | desarmada | motivo: painel_local"), "tecla D: desarma pelo painel");
  tecla('a');
  roda(400);
  s = novo();
  confere(tem(s, "[comando tecla-1] aceito | central: armada") && tem(s, "armou | armada | motivo: comando_remoto"), "tecla a: pedido remoto de arme aceito");
  tecla('6');
  roda(2500);
  s = novo();
  confere(tem(s, "zona_alarme zona 2") && tem(s, "zona_degradou zona 2 | alarme_deg | motivo: sem_confirmacao | DEG | incidente 2"),
          "tecla 6: zona 2 sem confirmacao degrada depois de 2 s");
  tecla('d');
  roda(400);
  confere(tem(novo(), "[comando tecla-2] aceito | central: desarmada"), "tecla d: desarme remoto aceito");
  tecla('R');
  roda(200);
  confere(tem(novo(), "deg_reconhecido zona 2"), "tecla R: DEG reconhecido");
  tecla('f');
  roda(200);
  confere(tem(novo(), "zona_falha zona 2"), "tecla f: falha na zona 2");
  tecla('a');
  roda(400);
  confere(tem(novo(), "[comando tecla-3] aceito | central: armada"), "arme com falha na zona: aceito, como no FPGA (a zona fica com DEG)");
  tecla('6');
  roda(200);
  s = novo();
  confere(tem(s, "zona_alarme zona 2") && tem(s, "zona_degradou zona 2 | alarme_deg | motivo: falha_na_zona"),
          "zona com falha e evidencia: degradada na hora, sem esperar o Tcorr");
  tecla('d');
  roda(400);
  confere(tem(novo(), "[comando tecla-4] aceito | central: desarmada"), "desarme remoto");
  tecla('f');
  roda(200);
  confere(tem(novo(), "zona_recuperou zona 2"), "tecla f de novo: falha some");
  tecla('R');
  roda(200);
  confere(tem(novo(), "deg_reconhecido zona 2"), "R depois da falha: o DEG guardado e reconhecido");
  tecla('p');
  roda(200);
  novo();
  tecla('a');
  roda(400);
  confere(tem(novo(), "[comando tecla-5] recusado | central: desarmada"), "porta da sala aberta: arme recusado");
  tecla('p');
  roda(200);
  tecla('a');
  roda(400);
  confere(tem(novo(), "[comando tecla-6] aceito | central: armada"), "porta fechada: arme aceito");
  tecla('p');
  roda(2500);
  s = novo();
  confere(tem(s, "zona_alarme zona 2 | confirma | motivo: sensor_a") && tem(s, "zona_degradou zona 2 | alarme_deg | motivo: sem_confirmacao"),
          "porta aberta com a central armada: alarme so com o sensor A, degradado depois do Tcorr");
}
#endif

int main(int argc, char **argv) {
  if (argc < 2) { printf("uso: %s <cenario> [arquivo]\n", argv[0]); return 2; }
  std::string c = argv[1];
  a_cada_ms = passo_ms;
  if (c != "vigia2") remove(arquivo_guardado.c_str());      // cada cenario comeca do boot 1; o vigia2 e o boot seguinte ao vigia1
  if (c == "quadros") cen_quadros(argv[2]);
  else if (c == "vhdl") cen_vhdl(argv[2]);
#if MODO_SIMULADO
  else if (c == "simulado") cen_simulado();
#else
  else if (c == "ligacao") cen_ligacao();
  else if (c == "rede") cen_rede();
  else if (c == "vigia1") cen_vigia1();
  else if (c == "vigia2") cen_vigia2();
#endif
  else { printf("cenario desconhecido: %s\n", c.c_str()); return 2; }
  printf("FIM: %s passou (%d casos)\n", c.c_str(), casos);
  return 0;
}
