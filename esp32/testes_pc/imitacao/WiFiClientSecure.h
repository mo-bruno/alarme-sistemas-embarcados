#pragma once
#include "Arduino.h"
class Client {};
class WiFiClientSecure : public Client {
public:
  const char *ca = nullptr;
  unsigned long espera = 0;
  void setCACert(const char *c) { ca = c; }
  void setHandshakeTimeout(unsigned long s) { espera = s; }
  int lastError(char *b, size_t n) { snprintf(b, n, "(erro TLS de mentira)"); return -1; }
};
