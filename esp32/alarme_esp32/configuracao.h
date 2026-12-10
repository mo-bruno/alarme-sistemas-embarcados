// configuracao.h
// Pinos, tempos e nomes. Para mudar um tempo ou um pino, e so aqui.
#pragma once

// 1 = sem a Basys: a propria ESP32 imita o FPGA (para testar em casa, pelo monitor serial).
// 0 = ligada na Basys de verdade.
#ifndef MODO_SIMULADO
#define MODO_SIMULADO 0
#endif

// ---- pinos (os mesmos do PROTOCOLO_ESP32.txt) --------------------------------
// Todos do lado do EN da placa (de 30 ou de 38 pinos): na de 38, e o unico lado
// com furo livre na protoboard. Por isso o RX e o GPIO14, e nao o 16 (RX2).
#define PINO_DADOS_RX    14   // JC1  DADOS_TX do FPGA -> RX da Serial2
#define PINO_EVT_REQ     34   // JC2  FPGA -> ESP32
#define PINO_CMD_ACK     32   // JC3  FPGA -> ESP32
#define PINO_CMD_RES     33   // JC4  FPGA -> ESP32
#define PINO_EVT_ACK     25   // JC7  ESP32 -> FPGA
#define PINO_ARM_REQ     26   // JC8  ESP32 -> FPGA
#define PINO_DISARM_REQ  27   // JC9  ESP32 -> FPGA
#define PINO_HB          13   // JC10 ESP32 -> FPGA (heartbeat)
#define PINO_MODO_DEG    35   // JXADC1 FPGA -> ESP32
#define PINO_LED          2   // LED da placa: aceso = MQTT conectado

// ---- tempos, em ms ------------------------------------------------------------
#define T_HEARTBEAT          500     // o pino HB inverte a cada 500 ms
#define T_CMD_SEM_RESPOSTA   500     // desiste do comando se o FPGA nao responder
#define T_FPGA_MUDO         3000     // sem quadro por 3 s = FPGA mudo
#define T_ESTADO_MINIMO     2000     // intervalo minimo entre dois "estado" na nuvem
#define T_CONEXAO          20000     // "conexao" sai a cada 20 s: e por ela que a nuvem sabe que a ESP32 esta viva
#define T_REDE_TRAVADA     90000     // tarefa da rede parada por 90 s = reinicia (uma conexao TLS ruim pode levar 50 s)
#define T_WATCHDOG_S           8     // watchdog interno (Task Watchdog), em segundos

// ---- nuvem (Adafruit IO) ------------------------------------------------------
#define MQTT_SERVIDOR      "io.adafruit.com"
#define MQTT_PORTA         8883      // MQTT com TLS
#define LIMITE_POR_MINUTO  24        // o plano gratuito aceita 30 pontos por minuto; ficamos em 24
#define RESERVA_ENVIOS      4        // desses 24, 4 ficam guardados para "resposta" e "conexao"
#define TAM_FILA_EVENTOS   32        // eventos guardados enquanto a rede esta fora
#define VALIDADE_MAXIMA   300        // um comando nao pode valer por mais de 300 s
#define FEED_ESTADO    "estado"      // nomes (keys) dos feeds no Adafruit IO
#define FEED_EVENTOS   "eventos"
#define FEED_COMANDO   "comando"
#define FEED_RESPOSTA  "resposta"
#define FEED_CONEXAO   "conexao"
