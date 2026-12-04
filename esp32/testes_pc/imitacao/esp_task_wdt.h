#pragma once
#include <cstdint>
#define ESP_OK 0
extern int wdt_tempo_ms, wdt_inscritas, wdt_alimentado;
#if ESP_ARDUINO_VERSION_MAJOR >= 3
typedef struct { uint32_t timeout_ms; uint32_t idle_core_mask; bool trigger_panic; } esp_task_wdt_config_t;
inline int esp_task_wdt_reconfigure(const esp_task_wdt_config_t *c) { wdt_tempo_ms = (int)c->timeout_ms; return 0; }
inline int esp_task_wdt_init(const esp_task_wdt_config_t *c) { wdt_tempo_ms = (int)c->timeout_ms; return 0; }
#else
inline int esp_task_wdt_init(uint32_t s, bool) { wdt_tempo_ms = (int)s * 1000; return 0; }
#endif
inline int esp_task_wdt_add(void *) { wdt_inscritas++; return 0; }
inline int esp_task_wdt_delete(void *) { wdt_inscritas--; return 0; }
inline int esp_task_wdt_reset() { wdt_alimentado++; return 0; }
