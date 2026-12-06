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

THESIS: A status console, not a dashboard. One written sentence about the central leads every panel viewport and everything else is subordinate to it. It refuses the category default of a grid of equal metric cards under an icon sidebar.

OWN-WORLD: Flat midnight-violet canvas (#1f1633), midnight panels with 1px violet hairlines, white inverted buttons in uppercase Rubik caps, white fields straight on the canvas, sentence-case text tabs with a mid-violet active fill, one lime keyword chip per viewport, pink fills for attention, red only as the disparo / fora do ar banner, grey for stale data. Self-hosted Rubik; monospace only for IDs and times.

STORY: The member logs in once, sees right away whether the central is calm, delaying or triggered and how fresh that reading is, and moves between Estado, Histórico, Números and Agente with the thumb. Every request reads as pending until the central answers.

FIRST VIEWPORT: Login on the phone: one column; the title "Alarme G6" at 40px with G6 in the lime chip; one line naming the four rooms; Usuário and Senha fields; the attention-notice slot; a full-width white ENTRAR within thumb reach; a hairline and the note that the Basys decides alone. On the PC, the same 400px column centered on the canvas. Shell: header with the wordmark, the user and SAIR; on the phone the tab bar is fixed at the bottom; on the PC two columns, Estado on the left (up to 400px), tabs over the selected screen on the right. Signature interaction: tabs switch instantly by the address (#estado, #historico...), the active tab fills mid-violet; no motion on data that refreshes every 2 s, only the press color swap.

FORM: Status console, the approved plan's layout; seed: none (pinned) "Plano aprovado" (user, 06/12), pinning the plan's layout: "Phone: one column, with tabs at the bottom (Estado, Histórico, Números, Agente). PC (800 px or wider): two columns. Status and arm/disarm stay on the left; the selected tab is on the right."

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance

## Open decisions

- Where the central's state sentence sits in the Estado column and how large it gets on the PC (#30).
- Whether the trigger banner (#65) pins above the header or opens the Estado column.
