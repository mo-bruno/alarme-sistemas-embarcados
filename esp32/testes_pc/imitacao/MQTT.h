// Cliente MQTT de mentira, com as mesmas chamadas da biblioteca "MQTT" (256dpi) que o firmware usa.
#pragma once
#include "Arduino.h"
#include "WiFiClientSecure.h"
typedef void (*MQTTClientCallbackSimple)(String &topic, String &payload);
struct Publicado { uint32_t ms; std::string topico, texto; int qos; bool retido, ok; };
class MQTTClient {
public:
  bool aceita_conexao = true, aceita_envio = true, ligado = false;
  int demora_ms = 80;                                   // ida e volta ate o servidor
  std::string recusa;                                   // nao confirma envios para topicos com este trecho
  int keep = 0, espera = 0; bool limpa = false;
  std::string servidor, usuario; int porta = 0;
  std::vector<Publicado> publicados;
  std::vector<std::string> inscritos;
  std::vector<uint32_t> tentativas;
  std::deque<std::pair<std::string, std::string>> chegando;
  MQTTClientCallbackSimple cb = nullptr;
  explicit MQTTClient(int = 128) {}
  void begin(const char *h, int p, Client &) { servidor = h; porta = p; }
  void setOptions(int k, bool c, int t) { keep = k; limpa = c; espera = t; }
  void onMessage(MQTTClientCallbackSimple c) { cb = c; }
  bool connect(const char *, const char *u, const char *) {
    usuario = u;
    tentativas.push_back(millis());
    delay(aceita_conexao ? 900 : 3000);
    ligado = aceita_conexao;
    if (ligado) inscritos.clear();
    return ligado;
  }
  bool connected() { return ligado; }
  bool subscribe(const char *t, int) { inscritos.push_back(t); return ligado; }
  bool publish(const char *t, const char *p, bool retido, int qos) {
    delay(demora_ms);
    bool ok = ligado && aceita_envio && (recusa.empty() || std::string(t).find(recusa) == std::string::npos);
    publicados.push_back({millis(), t, p, qos, retido, ok});
    if (!ok) ligado = false;                            // a biblioteca fecha a conexao quando falha
    return ok;
  }
  bool loop() {
    while (ligado && !chegando.empty()) {
      String a(chegando.front().first.c_str()), b(chegando.front().second.c_str());
      chegando.pop_front();
      if (cb) cb(a, b);
    }
    return ligado;
  }
  int lastError() { return -9; }
  int returnCode() { return 0; }
};
