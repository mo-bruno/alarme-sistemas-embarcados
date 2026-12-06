---
version: 1
slug: "app-index-html"
primary_target: "app/index.html"
related_targets: []
---

# Surface: app/index.html (painel G6, login and the shell of every screen)

Mode: Operate.

## Scope

Issue #28: the page the backend serves at `/`. Login, the session, and the shell every later screen plugs into: header, tabs, the Estado column and the right-hand screens. Later issues fill the screens: estado (#30), comandos (#31, #66), aviso de disparo (#65), histórico (#32), números (#33), agente (#34, #35).

## Audience and task

The four G6 members, on a phone at the bench or on a PC in the 10/12 demo. Task: log in once, read the central's state at a glance, switch screens with the thumb. Only real API data appears; no invented readings.

## Constraints

Plain HTML, CSS and JS, no build, one `.js` per screen, only `/api`, no external requests, token in `sessionStorage`, 401 back to the login, API text through `textContent`, interface strings in pt-BR.

## Direction contract

THESIS: A status console, not a dashboard. One written sentence about the central leads the Estado screen (the phone's first tab and the PC's left column) and everything else is subordinate to it. It refuses the category default of a grid of equal metric cards under an icon sidebar.

OWN-WORLD: Flat midnight-violet canvas (#1f1633), midnight panels with 1px violet hairlines, white inverted buttons in uppercase Rubik caps, white fields straight on the canvas, sentence-case text tabs with a mid-violet active fill, one lime keyword chip per viewport, pink fills for attention, red only as the disparo / fora do ar banner, grey for stale data. Self-hosted Rubik; monospace only for IDs and times.

STORY: The member logs in once, sees right away whether the central is calm, delaying or triggered and how fresh that reading is, and moves between Estado, Histórico, Números and Agente with the thumb. Every request reads as pending until the central answers.

FIRST VIEWPORT: Login on the phone: one column; the title "Alarme G6" at 40px with G6 in the lime chip; one line naming the four rooms; Usuário and Senha fields; the attention-notice slot; a full-width white ENTRAR within thumb reach; a hairline and the note that the Basys decides alone. On the PC, the same 400px column centered on the canvas. Shell: header with the wordmark, the user and SAIR; on the phone the tab bar is fixed at the bottom; on the PC two columns, Estado on the left (up to 400px), tabs over the selected screen on the right. Signature interaction: tabs switch instantly by the address (#estado, #historico...), the active tab fills mid-violet; no motion on data that refreshes every 2 s, only the press color swap.

FORM: Status console, the approved plan's layout; seed: none (pinned). The world was pinned by the user's words (06/12): "Siga o new-work do Impeccable para adaptar o DESIGN.md, que é de marketing, a um app de operação", with "o vermelho "perigo" (só para disparo e fora do ar)", and the answers "Vermelho só para alarme" and "Escuro em todas as telas". The layout was pinned by "Plano aprovado", which approves: "Phone: one column, with tabs at the bottom (Estado, Histórico, Números, Agente). PC (800 px or wider): two columns. Status and arm/disarm stay on the left; the selected tab is on the right."

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance

## Decided

- #30: the state sentence opens the Estado screen, under the banners, at display-medium (40px) on the phone and on the PC; the data-age pill follows it, then the Armar e desarmar slot (#31), then Zonas (one panel, one row per zone) and Conexão. Composition recorded in DESIGN.md, "Estado screen".
- #65: the two red banners (disparo and fora do ar) live in one global region right below the header (`#faixas`), sticky at the top, full width: above both columns on the PC, and on every tab on the phone, so a trigger is never hidden behind Histórico, Números or Agente. It takes no space while both banners are hidden and it is hidden on the login. The pink TESTE banner and the read-error notice stay in the Estado screen. Outside the Estado tab the central's one-line state is not repeated: only the two emergencies interrupt, and Estado is one tap away. The trigger also beeps (Web Audio) and vibrates once per transition into disparo. Recorded in DESIGN.md, "Estado screen" and `banner-danger`.
- #32: the Histórico tab is one real table that becomes two-line rows through a container query below 40rem (the phone, and a PC window under about 1115px); explicit ARIA table roles keep it a table for screen readers in both layouts. The zone filter has a "Central" option for the events that belong to the central itself (zone 0). The time reads day/month and clock, without the year. Past events carry no red: only the pink DEG and TESTE chips mark a row, since the red banners belong to the emergency in progress. Recorded in DESIGN.md, "Histórico screen".
- #33: the Números tab writes its answer as three sentences (triggers, share of degraded triggers, most degraded zone) instead of big-number cards, which the craft floor refuses as the hero-metric template. The zones are the same table-that-becomes-blocks pattern as the Histórico, with eight columns tight enough in the PC's right column (about 680px) to need 4px cell sides and soft hyphens in the long headers; on a narrow panel each number carries its own label and Tempo em falha takes the last line. The period reuses the history's toggles plus De and Até date fields and a ghost APLICAR, so the screen takes no second white button beside the Estado column's. Recorded in DESIGN.md, "Números screen".

## Open decisions

None.
