# Backend G6 — nuvem do alarme

O backend fica entre o Adafruit IO e o app. Ele:

- escuta os feeds `eventos`, `estado`, `conexao` e `resposta` por **MQTT com TLS** e guarda tudo num **SQLite**;
- ignora evento repetido (mesmo `event_id`): o reenvio da ESP32 não duplica nada;
- junta os eventos de um disparo num **incidente** (o segundo sensor que confirma atualiza o mesmo incidente; o disparo conta uma vez);
- manda **alerta** no disparo por e-mail e/ou WhatsApp, uma vez por incidente, e um segundo aviso quando a zona confirma ou degrada;
- recebe do app os pedidos de **armar e desarmar**, cria o `cmd_id` e a validade e publica no feed `comando` por MQTT com QoS 1;
- calcula as **estatísticas** (alarmes, confirmados, degradados, tempo em falha, quedas de conexão);
- tem o **agente**: um modelo de linguagem que responde perguntas por texto ou voz usando as consultas do backend.

```
ESP32 <──MQTT (TLS)──> Adafruit IO <──MQTT (TLS)──> backend <──HTTP + token──> app (celular / PC)
```

O app conversa **só com o backend**. A chave do Adafruit IO fica no `.env` do backend e nunca vai para o app.

## Rodar

Precisa de Python 3.11 ou mais novo (testado no 3.13).

Linux / Mac:

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp .env.exemplo .env          # e preencher (abaixo)
uvicorn g6.app:cria_app --factory --host 0.0.0.0 --port 8000
```

Windows (PowerShell):

```powershell
py -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
copy .env.exemplo .env
uvicorn g6.app:cria_app --factory --host 0.0.0.0 --port 8000
```

Abra `http://localhost:8000/api/saude`. A lista `problemas` diz o que falta no `.env` (o backend liga mesmo assim, com a parte que falta desligada).

O painel (a pasta `app/` da raiz do repositório) abre em `http://localhost:8000`, servido pelo próprio backend. Sem a pasta, a API funciona igual.

Para o celular acessar: pelo túnel https do `cloudflared` (com o microfone; passo a passo em [`app/LEIAME.md`](../app/LEIAME.md)) ou, na mesma rede, pelo endereço `http://IP-DO-PC:8000` (sem o microfone). Rode **um processo só** (sem `--workers`): cada processo abriria a sua própria conexão MQTT.

## O arquivo .env

| Variável | O que é |
|---|---|
| `G6_AIO_USUARIO`, `G6_AIO_CHAVE` | usuário e chave do Adafruit IO, os mesmos da ESP32 |
| `G6_BANCO` | arquivo do banco (padrão `g6.sqlite3`, criado sozinho) |
| `G6_SEGREDO` | segredo do token, 32 caracteres ou mais: `python3 -c "import secrets; print(secrets.token_hex(32))"` |
| `G6_USUARIOS` | `nome:hash;nome:hash`. O hash sai de `python3 -m g6.auth` (pede a senha duas vezes) |
| `G6_EMAIL_SMTP`, `G6_EMAIL_USUARIO`, `G6_EMAIL_SENHA`, `G6_EMAIL_PARA` | e-mail do alerta. No Gmail: `smtp.gmail.com:465` e uma **senha de app** (não a senha da conta) |
| `G6_WHATSAPP` | `+5511999999999:chave,+5511988888888:chave` (CallMeBot, abaixo) |
| `G6_LLM_URL`, `G6_LLM_MODELO`, `G6_LLM_CHAVE` | modelo do agente (abaixo) |
| `G6_MQTT_PORTA` | 8883 (TLS, padrão). Só se a rede bloquear a 8883: 1883, **sem criptografia** |

Coloque o `G6_USUARIOS` entre aspas simples (`G6_USUARIOS='bruno:pbkdf2_sha256$...'`): o hash tem `$`.

O `.env` está no `.gitignore` e **não vai para o GitHub**.

### WhatsApp (CallMeBot)

Cada pessoa que vai receber o alerta ativa a própria chave, do próprio celular:

1. Pegue o número do bot no site do CallMeBot (página da API de WhatsApp). O número muda de vez em quando, então use o que estiver lá.
2. Salve o número nos contatos e mande pelo WhatsApp: `I allow callmebot to send me messages`.
3. O bot responde com a chave (`APIKEY`). Se não chegar em 2 minutos, o site pede para tentar de novo em 24 h.
4. Coloque `+55DDDNÚMERO:CHAVE` no `G6_WHATSAPP`.

A API gratuita do CallMeBot é para uso pessoal, que é o caso do projeto. O e-mail fica como segundo canal.

### Agente (modelo de linguagem)

Qualquer API no formato `chat/completions` da OpenAI serve, desde que o modelo aceite ferramentas (*tools*).

Claude, pela API da Anthropic (gasta os créditos do Console e precisa de internet):

```
G6_LLM_URL=https://api.anthropic.com/v1/chat/completions
G6_LLM_MODELO=claude-haiku-5-5
G6_LLM_CHAVE=a chave criada no Console (platform.claude.com)
```

A Anthropic aceita esse formato por uma camada de compatibilidade com o SDK da OpenAI, que ela descreve como feita para testar e comparar modelos, e não como solução de produção. Para o projeto serve; se der problema, o Ollama usa o mesmo código.

Ollama no PC do grupo (de graça, sem internet):

```bash
ollama pull qwen2.5:7b
```

```
G6_LLM_URL=http://localhost:11434/v1/chat/completions
G6_LLM_MODELO=qwen2.5:7b
```

Azure OpenAI ou OpenAI: a URL completa do `chat/completions`, o modelo (no Azure, o nome da implantação) e a chave em `G6_LLM_CHAVE`.

## A API

Tudo em `/api` pede o cabeçalho `Authorization: Bearer <token>`, menos `saude` e `login`.

| Método e caminho | O que faz |
|---|---|
| `GET /api/saude` | backend no ar, MQTT conectado e o que falta no `.env` |
| `POST /api/login` | `{"usuario", "senha"}` → `{"token", "valido_por_s"}` (token de 12 h) |
| `GET /api/estado` | central, as 4 zonas e a conexão da ESP32 (`online` = mandou algo nos últimos 50 s) |
| `GET /api/eventos?zona=&dias=&tipo=&limite=&incluir_teste=` | eventos, do mais novo para o mais velho |
| `GET /api/incidentes?dias=&limite=` | um item por disparo: zonas, primeira zona, confirmado, degradado |
| `GET /api/estatisticas?zona=&dias=&incluir_teste=` | contagens por zona, disparos por incidente, quedas de conexão |

O período das três consultas é `dias=7` (padrão) ou `desde=2026-11-01&ate=2026-11-30`, datas na hora de Brasília (o dia do `ate` entra inteiro).
| `POST /api/comandos` | `{"acao": "armar"}` ou `{"acao": "desarmar", "senha": "..."}`, com `pedido_id` opcional |
| `GET /api/comandos` | os últimos comandos, do mais novo para o mais velho |
| `GET /api/comandos/{cmd_id}` | situação de um comando |
| `POST /api/agente` | `{"pergunta": "...", "origem": "texto" ou "voz"}` → resposta e, se for o caso, uma proposta de comando |

Exemplo:

```bash
TOKEN=$(curl -s -X POST localhost:8000/api/login -H 'Content-Type: application/json' \
        -d '{"usuario":"bruno","senha":"SUA_SENHA"}' | python3 -c "import sys,json; print(json.load(sys.stdin)['token'])")
curl -s localhost:8000/api/estado -H "Authorization: Bearer $TOKEN"
curl -s -X POST localhost:8000/api/comandos -H "Authorization: Bearer $TOKEN" \
     -H 'Content-Type: application/json' -d '{"acao":"armar","pedido_id":"teste-1"}'
```

### O caminho de um comando

1. O app manda `POST /api/comandos`. **Desarmar pede a senha de novo**; armar não.
2. Se a central não mandou nada nos últimos 50 s, o backend responde **503** e não publica: o comando não chegaria.
3. O backend cria `cmd_id` (ex. `c-3fa91c0b2d7e`) e `expira` (agora + 30 s) e publica no feed `comando` **por MQTT com QoS 1**, esperando a confirmação do broker (PUBACK). Se o MQTT do backend estiver caído, publica pelo HTTP do Adafruit IO, que chega à ESP32 do mesmo jeito; o campo `via` do comando diz qual caminho foi usado. Responde **201** com `status: pendente` (ou **502** com `erro_envio` se nenhum dos dois caminhos aceitou).
4. A ESP32 executa e responde no feed `resposta` com o mesmo `cmd_id`. O status vira `aceito`, `recusado`, `vencido`, `ocupado`, `invalido`, `sem_relogio` ou `sem_resposta` (o que a central disse).
5. Sem resposta até `expira` + 5 s, o status vira `sem_confirmacao`. Se a resposta chegar depois, ela ainda corrige o status.

O app consulta `GET /api/comandos/{cmd_id}` a cada segundo até sair de `pendente`. Mandar o mesmo `pedido_id` de novo (o app repetiu o toque ou a rede repetiu o pedido) devolve o mesmo comando, sem publicar outro.

### O agente

O modelo **não calcula e não executa nada**. Ele escolhe uma ferramenta (`estado_atual`, `consultar_eventos`, `calcular_estatisticas`, `consultar_comandos`), o backend faz a conta e devolve o número, e o modelo escreve a resposta. Para armar ou desarmar ele só pode usar `propor_comando`, que devolve uma **proposta**: quem executa é o usuário, confirmando no app (desarmar com senha). Assim um erro do modelo nunca mexe na central.

## Testes

```bash
python3 -m pytest -q testes
```

São 53 testes, sem rede e sem a central. O arquivo `testes/publicados_firmware.txt` tem as **157 mensagens que o firmware publicou no teste de rede dele**: o coletor e a API são testados contra o formato real (inclusive o `b1-30` que a ESP32 reenviou 6 vezes na queda de rede, que vira 1 evento só).

Para desenvolver o app sem a central ligada, encha um banco com essas mensagens:

```bash
G6_BANCO=exemplo.sqlite3 python3 ferramentas/carrega_exemplo.py
G6_BANCO=exemplo.sqlite3 uvicorn g6.app:cria_app --factory --port 8000
```

## Decisões

- **Starlette** (a biblioteca em que o FastAPI é construído): o mesmo jeito de escrever rotas, com menos dependências, e os testes chamam a aplicação direto, sem abrir porta.
- **SQLite**: um arquivo, sem servidor de banco. O volume é pequeno (dezenas de eventos por dia).
- **Hora do evento**: a hora que a ESP32 mandou. Se a ESP32 ainda não tinha relógio (`hora` 0), vale a hora de chegada menos o tempo que o evento esperou na fila (`espera_ms`).
- **Histórico**: ao ligar e toda vez que o MQTT volta depois de cair, o backend busca no HTTP do Adafruit IO os eventos das últimas 24 h. O `event_id` impede duplicar; a conexão é identificada por `boot` + `ligada_s`.
- **Alerta**: só para disparo recente (até 10 min). Evento antigo recuperado do histórico entra no banco mas não manda WhatsApp de madrugada. Textos na hora de Brasília, mesmo com o servidor em UTC.
- **Segurança**: acessos separados (a ESP32 e o backend usam a chave do Adafruit IO; a pessoa usa só o login do app e nunca vê essa chave), senha guardada como hash PBKDF2 (200 mil iterações), token JWT de 12 h, desarme com senha de novo, chaves só no `.env`. O CORS fica aberto porque o app usa token, não cookie. Para abrir o backend na internet, use HTTPS na frente (um túnel ou proxy com certificado). O login não limita tentativas, e cada senha errada de um usuário existente ocupa o backend por uns 0,3 s: com o túnel aberto, use uma frase longa, de quatro palavras ou mais, e nunca a senha de teste.

## Limites conhecidos

- A ligação MQTT ao vivo (paho-mqtt) foi escrita pela documentação do paho 2.x e testada com um cliente falso: o primeiro teste na bancada é ver `"mqtt": true` em `/api/saude` e um evento da ESP32 chegando.
- O Adafruit IO devolve no máximo 1000 pontos por pedido e o plano gratuito guarda 30 dias. Sobra para o projeto.
- O plano gratuito aceita 30 publicações por minuto na conta toda (ESP32 + backend).
- O CallMeBot gratuito às vezes atrasa. O e-mail é o segundo canal.

## Arquivos

```
g6/config.py        variáveis do .env e a hora de Brasília
g6/banco.py         tabelas do SQLite
g6/coletor.py       mensagens dos feeds -> banco, incidentes e alertas
g6/comandos.py      armar e desarmar: cmd_id, validade, resposta
g6/estatisticas.py  consultas e contas
g6/alertas.py       e-mail e WhatsApp
g6/agente.py        modelo de linguagem com ferramentas
g6/auth.py          hash de senha e token
g6/adafruit.py      MQTT ao vivo e histórico pelo HTTP
g6/app.py           as rotas da API
testes/             53 testes (pytest)
ferramentas/        carrega_exemplo.py
```
