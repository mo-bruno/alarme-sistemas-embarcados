// Arduino de mentira: so o que o firmware usa, para rodar a logica dele no PC (g++).
// Nao e para a ESP32. O relogio e falso: so anda quando alguem chama delay().
#pragma once
#include <cstdint>
#include <cstdio>
#include <cstdarg>
#include <cstring>
#include <cstdlib>
#include <ctime>
#include <string>
#include <deque>
#include <vector>
#include <map>

#ifndef ESP_ARDUINO_VERSION_MAJOR
#define ESP_ARDUINO_VERSION_MAJOR 3
#endif

#define HIGH 1
#define LOW 0
#define INPUT 0
#define OUTPUT 1
#define INPUT_PULLDOWN 2
#define SERIAL_8N1 0

extern uint32_t relogio_ms;          // o "millis" de mentira
extern void (*a_cada_ms)();          // roda a cada ms que passa (faz o papel da tarefa critica)
extern int pinos[40];                // nivel de cada pino
extern bool reiniciou;               // alguem chamou ESP.restart()
extern uint32_t hora_falsa;          // relogio do NTP (0 = ainda nao acertou)

inline uint32_t millis() { return relogio_ms; }
inline void delay(uint32_t ms) {
  for (uint32_t i = 0; i < ms; i++) {
    relogio_ms++;
    if (a_cada_ms) a_cada_ms();
  }
}
inline void pinMode(int, int) {}
inline void digitalWrite(int p, int v) { pinos[p] = v; }
inline int digitalRead(int p) { return pinos[p]; }
inline void configTime(long, int, const char *, const char *) {}

class String {
  std::string s;
public:
  String(const char *c = "") : s(c) {}
  const char *c_str() const { return s.c_str(); }
  bool operator==(const char *c) const { return s == c; }
};

struct IPFalso { String toString() const { return String("10.0.0.2"); } };

class SerialFalsa {
public:
  std::deque<uint8_t> entrada;       // bytes chegando
  std::string saida;                 // tudo o que o firmware imprimiu
  void begin(unsigned long, int = 0, int = -1, int = -1) {}
  int available() { return (int)entrada.size(); }
  int read() {
    if (entrada.empty()) return -1;
    int b = entrada.front();
    entrada.pop_front();
    return b;
  }
  void printf(const char *fmt, ...) __attribute__((format(printf, 2, 3))) {
    char b[1024];
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(b, sizeof(b), fmt, ap);
    va_end(ap);
    saida += b;
  }
  void print(const char *t) { saida += t; }
  void println(const char *t = "") { saida += t; saida += "\n"; }
};
extern SerialFalsa Serial, Serial2;

struct EspFalso {
  uint64_t getEfuseMac() { return 0x112233445566ULL; }
  void restart() { reiniciou = true; }
};
extern EspFalso ESP;

// ---- FreeRTOS de mentira: so as filas -----------------------------------------
struct FilaFalsa {
  size_t tam, cabe;
  std::deque<std::vector<uint8_t>> itens;
};
typedef FilaFalsa *QueueHandle_t;
typedef void *TaskHandle_t;
#define pdTRUE 1
#define pdFALSE 0
inline QueueHandle_t xQueueCreate(size_t n, size_t tam) { return new FilaFalsa{tam, n, {}}; }
inline int xQueueSend(QueueHandle_t f, const void *item, int) {
  if (f->itens.size() >= f->cabe) return pdFALSE;
  const uint8_t *p = (const uint8_t *)item;
  f->itens.push_back(std::vector<uint8_t>(p, p + f->tam));
  return pdTRUE;
}
inline int xQueueReceive(QueueHandle_t f, void *item, int) {
  if (f->itens.empty()) return pdFALSE;
  memcpy(item, f->itens.front().data(), f->tam);
  f->itens.pop_front();
  return pdTRUE;
}
inline int xQueueOverwrite(QueueHandle_t f, const void *item) {
  f->itens.clear();
  return xQueueSend(f, item, 0);
}
inline unsigned uxQueueMessagesWaiting(QueueHandle_t f) { return (unsigned)f->itens.size(); }
inline int xTaskCreatePinnedToCore(void (*)(void *), const char *, int, void *, int, TaskHandle_t *, int) { return 1; }
inline void vTaskDelay(int) {}

// relogio do NTP: o firmware chama time(nullptr)
inline time_t tempo_falso(time_t *) { return (time_t)hora_falsa; }
#define time(x) tempo_falso(x)
