#pragma once
#include "Arduino.h"
#define WL_CONNECTED 3
#define WIFI_STA 1
struct WiFiFalso {
  bool no_ar = false;                // a rede Wi-Fi existe?
  bool ligado = false, tentando = false;
  uint32_t t_begin = 0;
  std::vector<uint32_t> tentativas;  // hora de cada WiFi.begin()
  void persistent(bool) {}
  void mode(int) {}
  void setAutoReconnect(bool) {}
  void begin(const char *, const char * = nullptr) { tentativas.push_back(millis()); tentando = true; t_begin = millis(); }
  void disconnect() { ligado = false; tentando = false; }
  int status() {
    if (!no_ar) ligado = false;
    else if (tentando && millis() - t_begin >= 2000) { ligado = true; tentando = false; }
    return ligado ? WL_CONNECTED : 6;
  }
  int RSSI() { return -61; }
  IPFalso localIP() { return IPFalso(); }
};
extern WiFiFalso WiFi;
