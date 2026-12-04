// Memoria que "sobrevive ao reset": aqui, um arquivo de texto.
#pragma once
#include <map>
#include <string>
#include <cstdio>
#include <cstdint>
extern std::string arquivo_guardado;
class Preferences {
  std::map<std::string, uint32_t> v;
  void salva() {
    FILE *f = fopen(arquivo_guardado.c_str(), "w");
    if (!f) return;
    for (auto &p : v) fprintf(f, "%s %u\n", p.first.c_str(), p.second);
    fclose(f);
  }
public:
  bool begin(const char *, bool) {
    FILE *f = fopen(arquivo_guardado.c_str(), "r");
    if (!f) return true;
    char k[32]; unsigned x;
    while (fscanf(f, "%31s %u", k, &x) == 2) v[k] = x;
    fclose(f);
    return true;
  }
  uint32_t getUInt(const char *k, uint32_t d) { return v.count(k) ? v[k] : d; }
  void putUInt(const char *k, uint32_t x) { v[k] = x; salva(); }
  uint8_t getUChar(const char *k, uint8_t d) { return v.count(k) ? (uint8_t)v[k] : d; }
  void putUChar(const char *k, uint8_t x) { v[k] = x; salva(); }
};
