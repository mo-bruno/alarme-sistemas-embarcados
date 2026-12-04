// vigia.h
// Quem vigia a ESP32. Sao tres niveis, do mais rapido para o mais lento:
//   1. Task Watchdog (interno): a tarefa critica esta inscrita e precisa "alimentar"
//      o watchdog a cada ciclo completo. Se ela travar, a ESP32 reinicia em 8 s.
//   2. A tarefa critica vigia a tarefa da rede: se a rede ficar 90 s sem dar uma volta
//      completa, a ESP32 guarda o motivo e reinicia.
//   3. Heartbeat (externo): se tudo acima falhar, o pino HB para de piscar e o FPGA
//      aperta o reset da ESP32 depois de 13 s (ate 3 vezes).
// Em nenhum caso o alarme desarma: quem decide e o FPGA, que continua rodando.
#pragma once
#include <Arduino.h>
#include <esp_system.h>
#include <esp_task_wdt.h>
#include <Preferences.h>
#include "configuracao.h"

static uint32_t hora_agora();                 // definida em rede.h

static Preferences guardado;                  // memoria que sobrevive ao reset (flash)
static uint32_t n_boot = 0;                   // quantas vezes a ESP32 ja ligou
static const char *motivo_reset = "?";        // por que ela reiniciou da ultima vez
static uint32_t hora_da_trava = 0;            // hora do teste de travamento (0 = nao houve)
static volatile uint32_t rede_viva_ms = 0;    // ultima volta completa da tarefa da rede
static volatile uint8_t trava = 0;            // teste: 1 e 2 travam a tarefa critica, 3 trava a rede

static const char *nome_do_reset(esp_reset_reason_t r) {
  switch (r) {
    case ESP_RST_POWERON:  return "energia_ou_pino_en";     // ligou agora, ou o FPGA apertou o EN
    case ESP_RST_EXT:      return "pino_de_reset";
    case ESP_RST_SW:       return "reinicio_pedido";
    case ESP_RST_PANIC:    return "erro_do_programa";
    case ESP_RST_INT_WDT:  return "watchdog_de_interrupcao";
    case ESP_RST_TASK_WDT: return "watchdog_de_tarefa";
    case ESP_RST_WDT:      return "watchdog";
    case ESP_RST_BROWNOUT: return "queda_de_tensao";
    default:               return "outro";
  }
}

// Le o motivo do reset e conta mais um boot. Chamada no setup().
static void vigia_inicia() {
  guardado.begin("alarme", false);
  n_boot = guardado.getUInt("boot", 0) + 1;
  guardado.putUInt("boot", n_boot);

  esp_reset_reason_t r = esp_reset_reason();
  motivo_reset = nome_do_reset(r);
  if (r == ESP_RST_SW && guardado.getUChar("causa", 0) == 1) motivo_reset = "rede_travada";
  if (guardado.getUChar("causa", 0) != 0) guardado.putUChar("causa", 0);

  hora_da_trava = guardado.getUInt("trava", 0);
  if (hora_da_trava != 0) guardado.putUInt("trava", 0);

  rede_viva_ms = millis();
  Serial.printf("\n=== Alarme G6 - ESP32 | boot numero %lu | ultimo reset: %s ===\n",
                (unsigned long)n_boot, motivo_reset);
}

// Liga o Task Watchdog e inscreve a tarefa que chamou. Chamada pela tarefa critica.
static void vigia_inscreve() {
#if ESP_ARDUINO_VERSION_MAJOR >= 3
  esp_task_wdt_config_t cfg;                  // pacote esp32 3.x ou mais novo
  cfg.timeout_ms = T_WATCHDOG_S * 1000;
  cfg.idle_core_mask = 0;
  cfg.trigger_panic = true;                   // estourou: reinicia a ESP32
  if (esp_task_wdt_reconfigure(&cfg) != ESP_OK) esp_task_wdt_init(&cfg);
#else
  esp_task_wdt_init(T_WATCHDOG_S, true);      // pacote esp32 2.x
#endif
  bool ok = esp_task_wdt_add(NULL) == ESP_OK;
  Serial.printf("Task Watchdog: %s (%d s)\n", ok ? "tarefa critica inscrita" : "NAO consegui inscrever a tarefa critica", T_WATCHDOG_S);
}

// A tarefa critica confere se a tarefa da rede continua dando voltas.
static void vigia_confere_rede() {
  uint32_t ultima = rede_viva_ms;
  uint32_t agora = millis();
  if (agora - ultima > T_REDE_TRAVADA) {
    Serial.println("VIGIA: a tarefa da rede parou. Reiniciando a ESP32.");
    guardado.putUChar("causa", 1);            // para saber o motivo depois do reset
    delay(100);
    ESP.restart();
  }
}

// Teste de travamento pedido pelo monitor serial.
//   modo 1: trava a tarefa critica            -> o Task Watchdog reinicia em 8 s
//   modo 2: idem, com o Task Watchdog desligado -> so o FPGA salva (reset pelo pino EN)
//   modo 3: trava a tarefa da rede            -> a tarefa critica reinicia em 90 s
static void vigia_pede_trava(uint8_t modo) {
  guardado.putUInt("trava", hora_agora());    // para medir a recuperacao depois
  Serial.printf("TESTE: travando de proposito (modo %u). Hora guardada.\n", (unsigned)modo);
  delay(50);
  trava = modo;
}

// Fica presa aqui para sempre (so nos testes de travamento).
static void vigia_trava_aqui() {
  volatile uint32_t gira = 0;
  for (;;) gira = gira + 1;
}
