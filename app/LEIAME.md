# App G6: painel da central

O painel mostra o estado da central, guarda e mostra o histórico e pede armar e desarmar. Quem decide o alarme é o FPGA: com o painel fechado, sem internet ou sem o backend, o alarme continua funcionando igual.

É uma página só, em HTML, CSS e JavaScript puros (sem framework e sem build). O backend serve a pasta `app/` em `/`, e o app fala **só com a API do backend** (`/api`), nunca com o Adafruit IO.

## Como abrir

1. Deixe o backend rodando. A instalação e o `.env` estão em [`backend/LEIAME.md`](../backend/LEIAME.md); com tudo pronto, a partir de `backend/`:

   ```bash
   uvicorn g6.app:cria_app --factory --host 0.0.0.0 --port 8000
   ```

2. No PC, abra `http://localhost:8000` e entre com um usuário do `G6_USUARIOS` do `.env` do backend (o hash sai de `python3 -m g6.auth`). A senha nunca fica no repositório.
3. No celular, pelo túnel (https): instale o [`cloudflared`](https://developers.cloudflare.com/tunnel/downloads/) e, com o backend rodando, em outro terminal:

   ```bash
   cloudflared tunnel --url http://localhost:8000
   ```

   Ele imprime um endereço `https://….trycloudflare.com`: abra-o no celular e entre com o mesmo login. Não precisa de conta, e o celular pode estar no 4G. Com https o Chrome libera o **microfone**, e a voz do agente funciona. O endereço **muda toda vez** que o túnel liga: abra o túnel no dia e mande o endereço no grupo. Fechar o `cloudflared` encerra o acesso. Se o backend só precisa do túnel, use `--host 127.0.0.1` no passo 1: assim a porta não fica aberta para a rede.

   Alternativa sem o túnel: mesmo Wi-Fi do PC e `http://IP-DO-PC:8000` (por isso o `--host 0.0.0.0` do passo 1). O painel abre, mas **sem o microfone**: o Chrome só libera o microfone em `localhost` ou em https.

### Cuidados com o túnel

- Quem tem o endereço vê a tela de login e a rota `/api/saude`; o resto de `/api` pede o token. O login não limita tentativas: no `G6_USUARIOS`, use uma frase longa, de quatro palavras ou mais (o `python3 -m g6.auth` aceita 8 caracteres, e isso é pouco), nunca a senha de teste, e não divulgue o endereço.
- Para pedir também um código por e-mail antes da tela de login, ligue o túnel com `--allowed-mail seu@email.com` (pode repetir; `cloudflared` 2026.9.2 ou mais novo). A Cloudflare manda um PIN de uso único para esses e-mails, e só depois o pedido chega ao painel. Só funciona em navegador, não em `curl`. Ainda não foi testado com o painel e uma caixa de e-mail de verdade.
- É um túnel de teste: a Cloudflare não garante que fique no ar, e ele serve só para teste e demonstração. Se existir um `~/.cloudflared/config.yml` (de um túnel antigo), o `cloudflared` pode ignorar o `--url`: renomeie o arquivo.
- O alarme não depende do túnel: se ele cair, o FPGA continua decidindo, e o e-mail e o WhatsApp do backend seguem valendo.

## Telas

As abas são **Estado**, **Histórico**, **Números** e **Agente**. No PC o Estado fica sempre na coluna da esquerda e a direita mostra a aba escolhida; no celular, uma aba por vez.

| Tela | O que faz | Arquivo | Rotas da API |
|---|---|---|---|
| Login e abas | entra, guarda a sessão, troca de aba | `api.js` | `POST /api/login` |
| Estado | central, as 4 zonas e a conexão; faixa vermelha de disparo (com bipes e vibração) ou de central fora do ar, em qualquer aba | `estado.js` | `GET /api/estado` a cada 2 s |
| Armar e desarmar | botão (o desarme pede a senha de novo), situação do pedido e os 10 últimos comandos | `comandos.js` | `POST /api/comandos`; `GET /api/comandos/{cmd_id}` a cada 1 s enquanto pendente; `GET /api/comandos?limite=10` a cada 5 s |
| Histórico | eventos com filtro de período, zona, tipo e teste | `historico.js` | `GET /api/eventos` a cada 10 s |
| Números | estatísticas por zona e por período (dias, ou de uma data a outra) | `estatisticas.js` | `GET /api/estatisticas` a cada 30 s |
| Agente | pergunta por texto ou por voz, resposta com as consultas que a produziram e proposta de comando | `agente.js` | `POST /api/agente`; a confirmação usa `POST /api/comandos` |

O Estado e o Armar e desarmar ficam na mesma tela (`comandos.js` se registra na tela do Estado). A leitura do estado não para ao trocar de aba, para o aviso de disparo chegar em qualquer uma, mas só com a página aberta e visível: fora dela valem o e-mail e o WhatsApp do backend. O navegador só toca o som depois do primeiro toque na página.

Arquivos compartilhados:

| Arquivo | Para quê |
|---|---|
| `index.html` | as telas e a política de segurança do navegador |
| `api.js` | `pede()` (chamada com o token), login, sessão e troca de abas |
| `estilo.css` | todo o visual, com as variáveis do [`DESIGN.md`](../DESIGN.md) |
| `fontes/` | a fonte Rubik (licença em `OFL.txt`), guardada aqui: nada vem de fora |
| `icone.svg` | o ícone da aba do navegador |

## O agente

O agente é um modelo de linguagem: o **Claude Haiku 5.5** pela API da Anthropic, com o **Ollama** no PC do grupo como reserva, pela mesma interface. Ele só consulta o backend e **propõe**: nada é enviado antes de a pessoa tocar em Confirmar (e o desarme pede a senha no cartão). A configuração fica no `.env` do backend, nas variáveis `G6_LLM_URL`, `G6_LLM_MODELO` e `G6_LLM_CHAVE` (veja [`backend/LEIAME.md`](../backend/LEIAME.md)); a chave nunca vai para o app nem para o repositório.

Sem `G6_LLM_URL` ou `G6_LLM_MODELO`, o backend responde 503 e o app mostra o aviso "Agente desligado: falta G6_LLM_URL ou G6_LLM_MODELO no .env. A sua pergunta continua na caixa." e a pergunta fica na caixa. Se o modelo não responde (502), o aviso pede para tentar de novo. O resto do painel não depende do agente.

O agente foi testado só com um modelo falso: falta o teste com o modelo de verdade (#27). O túnel foi testado pelo PC, com o login e as telas pelo endereço https; falta abri-lo num celular de verdade, no 4G, e falar com o microfone (#29).

## Testar sem a placa

O backend traz um banco de exemplo, com as mensagens que o firmware publicou no teste de rede dele. Com o `.env` já preenchido, como nos passos 1 e 2 (o login continua pedindo `G6_SEGREDO` e `G6_USUARIOS`), a partir de `backend/`:

```bash
G6_BANCO=exemplo.sqlite3 python3 ferramentas/carrega_exemplo.py
G6_BANCO=exemplo.sqlite3 uvicorn g6.app:cria_app --factory --port 8000
```

O Histórico e os Números mostram esses eventos e o incidente de disparo. As mensagens têm cerca de 10 minutos: o Estado mostra a central **fora do ar** (a última notícia passou de 50 s) e armar e desarmar ficam desligados, como na vida real quando a ESP32 some.

## Segurança

- O token do login fica só no `sessionStorage` e vale 12 h; fechar a aba apaga.
- Resposta 401 apaga a sessão e volta para o login.
- Todo texto vindo da API entra na tela por `textContent`, nunca como HTML.
- Nada é carregado de fora: o `index.html` define `default-src 'self'` numa tag `<meta>`, e a fonte e o ícone são arquivos desta pasta.
- Nenhuma senha, chave ou token está nesta pasta; eles ficam no `.env` do backend.

## Mais

- [`PRODUCT.md`](../PRODUCT.md): para quem é o painel e o que ele promete.
- [`DESIGN.md`](../DESIGN.md): as regras visuais (cores, componentes, telas).
- [`docs/relatorio.md`](../docs/relatorio.md): o painel dentro do projeto, com o que já foi testado.
