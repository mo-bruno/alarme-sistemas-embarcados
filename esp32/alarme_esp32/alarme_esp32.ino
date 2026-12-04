// alarme_esp32.ino
// Alarme perimetral de 4 zonas - Grupo G6 - firmware da ESP32
//
// A ESP32 e a ponte entre o FPGA, que decide o alarme, e a nuvem (Adafruit IO, MQTT com TLS).
// Ela NUNCA aciona sirene, estrobo ou cerca: so le o estado e pede arme ou desarme.
//
// Sao duas tarefas, que so conversam por filas:
//   tarefa_fpga  (critica, um ciclo por ms)  serial do FPGA, EVT_ACK, heartbeat e pedidos   fpga.h
//   loop()       (rede)                      Wi-Fi, relogio, MQTT e teclas do monitor       rede.h
// Assim a rede pode demorar ou cair a vontade, que a conversa com o FPGA nao atrasa.
//
// Os outros arquivos: configuracao.h (pinos e tempos), quadro.h (os 13 bytes do FPGA),
// eventos.h (o que mudou de um quadro para o outro), comandos.h (pedido vindo da nuvem),
// vigia.h (watchdogs), simulador.h (FPGA de mentira), certificado.h (TLS) e
// segredos.h (voce cria a partir do segredos_exemplo.h).
//
// Placa: ESP32 Dev Module. Biblioteca a instalar: "MQTT", de Joel Gaehwiler.
// Monitor serial: 115200. Mande ? para ver as teclas.

#include "configuracao.h"
#include "quadro.h"
#include "eventos.h"
#include "comandos.h"
#include "simulador.h"
#include "vigia.h"
#include "fpga.h"
#include "certificado.h"
#include "rede.h"

static uint32_t t_aviso = 0, t_espia = 0;
static bool espiando = false;

// Tarefa critica: um ciclo por milissegundo.
void tarefa_fpga(void *) {
  vigia_inscreve();                         // esta tarefa passa a ser vigiada pelo Task Watchdog
  for (;;) {
    if (trava == 2) esp_task_wdt_delete(NULL);            // teste: sem o watchdog interno
    if (trava == 1 || trava == 2) vigia_trava_aqui();     // teste: trava de proposito
    fpga_ciclo();                           // serial, eventos, heartbeat e pedidos
    vigia_confere_rede();                   // a tarefa da rede continua viva?
    esp_task_wdt_reset();                   // alimenta o watchdog: so chega aqui quem fez o ciclo inteiro
    vTaskDelay(1);
  }
}

void ajuda() {
  Serial.println("Teclas:  a = pede ARME   d = pede DESARME   e = mostra o estado   x = bytes crus da serial   ? = esta ajuda");
  Serial.println("Testes de travamento:  t = trava a tarefa critica   T = idem, sem o watchdog interno   r = trava a rede");
#if MODO_SIMULADO
  Serial.println("MODO SIMULADO (sem Basys):  A/D = arma/desarma no painel   1-4 = intrusao confirmada");
  Serial.println("                            5-8 = intrusao sem confirmacao   p = abre/fecha a porta da sala");
  Serial.println("                            f = falha na zona 2 (arma com DEG)   R = reconhece");
#endif
}

void mostra_estado() {
  if (!tem_estado) {
    Serial.println("Ainda nao chegou nenhum quadro do FPGA.");
  } else {
    const Quadro &q = ult_estado;
    Serial.printf("CENTRAL: %s", NOME_CENTRAL[q.central]);
    if (q.central == 2) Serial.printf(" (faltam %u s)", (unsigned)q.resta);
    if (q.primeira) Serial.printf(" | primeira zona: %u", (unsigned)q.primeira);
    if (q.modo_deg) Serial.print(" | modo degradado");
    if (q.teste) Serial.print(" | TESTE");
    Serial.println();
    for (int i = 0; i < 4; i++) {
      const Zona &z = q.z[i];
      Serial.printf("  zona %d: %s%s%s%s%s%s\n", i + 1, NOME_ZONA[z.estado], z.deg ? " | DEG" : "",
                    z.falha ? " | FALHA" : "", z.a ? " | sensor A" : "", z.b ? " | sensor B" : "",
                    z.em_teste ? " | em teste" : "");
    }
  }
  Serial.printf("FPGA: %s | quadros bons: %lu | ruins: %lu | eventos perdidos: %lu\n", fpga_ok ? "falando" : "MUDO",
                (unsigned long)quadros_ok, (unsigned long)quadros_ruins, (unsigned long)eventos_perdidos);
#if !MODO_SIMULADO
  Serial.printf("Pinos agora: EVT_REQ=%d CMD_ACK=%d CMD_RES=%d MODO_DEG=%d\n", digitalRead(PINO_EVT_REQ),
                digitalRead(PINO_CMD_ACK), digitalRead(PINO_CMD_RES), digitalRead(PINO_MODO_DEG));
#endif
  if (!rede_ligada) Serial.println("Rede: desligada (sem segredos.h)");
  else Serial.printf("Rede: Wi-Fi %s | MQTT %s | enviados: %lu | falhas: %lu | no ultimo minuto: %d de %d\n",
                     WiFi.status() == WL_CONNECTED ? "ok" : "fora", mqtt.connected() ? "ok" : "fora",
                     (unsigned long)enviados, (unsigned long)falhas_envio, envios_no_minuto(millis()), LIMITE_POR_MINUTO);
}

void teclas() {
  while (Serial.available()) {
    char t = Serial.read();
    if (t == 'a') comando_local(ACAO_ARMAR);
    else if (t == 'd') comando_local(ACAO_DESARMAR);
    else if (t == 'e') mostra_estado();
    else if (t == '?') ajuda();
    else if (t == 'x') { espia_n = 0; espia_falta = sizeof(espia_buf); espiando = true; t_espia = millis(); }
    else if (t == 't') vigia_pede_trava(1);
    else if (t == 'T') vigia_pede_trava(2);
    else if (t == 'r') vigia_pede_trava(3);
#if MODO_SIMULADO
    else if (t > ' ') sim_tecla = t;        // as outras teclas vao para o FPGA de mentira
#endif
  }
}

void setup() {
  Serial.begin(115200);
  delay(300);
  vigia_inicia();                           // motivo do ultimo reset e contador de boots
  fpga_inicia();                            // pinos, serial do FPGA e filas
  rede_inicia();                            // Wi-Fi e MQTT (se houver segredos.h)
  xTaskCreatePinnedToCore(tarefa_fpga, "fpga", 8192, NULL, 3, NULL, 1);   // prioridade 3, nucleo 1
  ajuda();
}

void loop() {
  rede_viva_ms = millis();                  // a tarefa critica confere este relogio
  if (trava == 3) vigia_trava_aqui();       // teste: trava a tarefa da rede
  teclas();
  rede_ciclo();
  if (espiando && (espia_falta == 0 || millis() - t_espia >= 4000)) {      // tecla x: mostra o que chegou
    espiando = false;
    espia_falta = 0;
    Serial.printf("Serial do FPGA, %u bytes crus (um quadro tem 13 e comeca com A5):", (unsigned)espia_n);
    for (int i = 0; i < espia_n; i++) Serial.printf("%s%02X", i % 13 == 0 ? "\n  " : " ", (unsigned)espia_buf[i]);
    Serial.println(espia_n == 0 ? " nenhum. O fio JC1 -> GPIO16 esta ligado? O FPGA esta gravado?" : "");
  }
  if (!fpga_ok && millis() - t_aviso >= 5000) {           // ajuda na bancada
    t_aviso = millis();
    Serial.printf("FPGA: sem quadros (bons: %lu, ruins: %lu). Confira JC1 -> GPIO16 e o GND em comum.\n",
                  (unsigned long)quadros_ok, (unsigned long)quadros_ruins);
  }
  delay(5);
}
