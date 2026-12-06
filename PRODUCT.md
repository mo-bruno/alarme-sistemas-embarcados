# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

## Stack

HTML, CSS e JavaScript puros, sem framework e sem build, na pasta `app/`, servidos pelo próprio backend (Starlette) em `/`. Um `.js` por tela. O app fala só com `/api`. Decidido no `CLAUDE.md` e na issue #28.

## Users

- Os quatro integrantes do grupo G6, que operam e testam a central: no celular (pelo endereço HTTPS do túnel da Cloudflare, no 4G ou no hotspot) e no PC (`http://localhost:8000`). Nos ensaios e na demonstração, olham a maquete e o painel ao mesmo tempo: acionam um sensor e conferem a mudança na tela (#30, #65).
- O Prof. Newton Licciardi, que assiste à demonstração de 10/12 e avalia o projeto (rubricas: documentação 30, protótipo 40 e arguição 30 pontos; a integração remota vale 8). Precisa ver no painel o que a Basys está fazendo.

## Product Purpose

Painel do alarme perimetral G6: uma casa em maquete com 4 zonas (hall, sala, quarto e escritório) e 2 sensores por zona. O painel mostra o estado da central, das zonas e da conexão, pede arme e desarme e consulta o histórico, as estatísticas e o agente por texto ou voz.

Sucesso, na demonstração de 10/12: o estado muda no painel junto com a Basys; um comando aparece como pendente e depois aceito; o disparo chega ao celular; com a ESP32 sem Wi-Fi, o painel mostra "central fora do ar" em até 50 s; o agente responde com os mesmos números da API.

## Positioning

O painel não decide nada. O FPGA (Basys 3) decide o alarme sozinho e continua funcionando sem ESP32, rede, nuvem ou agente; o painel só observa e pede. Todo comando é um pedido com `cmd_id` e validade curta (30 s), que a central aceita ou recusa, e o desarme pede a senha de novo. O agente só consulta e propõe: quem confirma é a pessoa, no app.

## Operating Context

- Caminho dos dados: FPGA → ESP32 → Adafruit IO (MQTT com TLS) → backend (SQLite) → painel. O comando faz o caminho inverso, e a resposta volta pelo feed `resposta`.
- O estado é lido a cada 2 s; um comando, a cada 1 s até sair de `pendente`. Sem mensagem da ESP32 por mais de 50 s, a central está fora do ar.
- Datas: lab com a Basys em 9/12; apresentação e arguição em 10/12. A rede da demonstração é o hotspot de 2,4 GHz de um celular.
- O endereço do túnel muda toda vez que ele liga e vai para o grupo no dia.
- Zonas: 1 hall (PIR e laser), 2 sala (reed e ultrassom), 3 quarto (vibração e força), 4 escritório (som e toque).

## Capabilities and Constraints

- Telas, por issue: login (#28); estado da central, das 4 zonas e da conexão (#30); armar e desarmar com operação pendente (#31); aviso de disparo (#65); últimos comandos (#66); histórico (#32); estatísticas (#33); agente por texto (#34) e por voz (#35); instalar no celular (#68, opcional).
- Login com token no `sessionStorage`; toda chamada leva `Authorization: Bearer`; resposta 401 volta para o login. O desarme pede a senha de novo.
- Nenhuma dependência externa: fontes e scripts saem do próprio backend. Nenhuma chave, senha ou token no repositório.
- Voz: Web Speech API em pt-BR, só em HTTPS. Sem suporte, o botão some e o ditado do teclado fica de plano B.
- Termos: central (`desarmada`, `armada`, `atraso`, `disparo`); zona (`isolada`, `monitora`, `vigia`, `confirma`, `alarme`, `alarme_deg`); degradado (DEG) = só um dos dois sensores acusou até o Tcorr; falha = defeito diagnosticado na zona; TESTE = injeção de falhas ligada; status de comando (`pendente`, `aceito`, `recusado`, `vencido`, `ocupado`, `invalido`, `sem_relogio`, `sem_resposta`, `sem_confirmacao`, `erro_envio`).
- Código simples, que cada integrante consegue explicar na arguição.

## Brand Commitments

- Nome: alarme perimetral G6 (painel G6). Textos da interface em português do Brasil.
- Pedidos do grupo para o visual (respostas de 06/12): fundo escuro em todas as telas; vermelho só para disparo e central fora do ar.
- Não há logotipo: a marca é o nome escrito.

## Evidence on Hand

- `backend/testes/publicados_firmware.txt`: 157 mensagens reais publicadas pelo firmware; `backend/ferramentas/carrega_exemplo.py` enche um banco de exemplo com elas.
- `docs/relatorio.md` (requisitos, MEFs e roteiro de ensaios) e `backend/LEIAME.md` (a API e o caminho de um comando).
- Ainda não há fotos da maquete pronta (#52) nem medidas dos ensaios: não inventar.

## Product Principles

1. O FPGA manda; o painel observa e pede. Nada na tela sugere que um toque aciona a sirene ou desarma direto.
2. Dado antigo nunca se passa por dado novo: a idade do dado fica sempre à vista, e "fora do ar" é explícito (slide 30).
3. Comando é pedido: fica pendente até a central responder, e o resultado real aparece (aceito, recusado, vencido, sem confirmação).
4. O agente propõe; a pessoa confirma.
5. Cada tela é simples o bastante para ser explicada na arguição.

## Accessibility & Inclusion

O enunciado não traz requisito específico. Padrão adotado (inferido, a confirmar com o grupo): contraste WCAG AA, alvos de toque de 44 px no celular, estado sempre escrito em texto (nunca só pela cor) e foco de teclado visível.
