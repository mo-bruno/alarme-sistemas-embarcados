---
version: alpha
name: G6-painel
description: The G6 alarm panel's design language, an operate adaptation of a Sentry-inspired marketing system (the original analysis is in git history, commit 0e98915). One dark midnight-violet canvas on every screen, night panels with violet hairlines, white inverted action buttons with uppercase caps, self-hosted Rubik for every role, a single electric-lime keyword chip per viewport, hot pink for attention, and a red reserved for the two emergencies, alarm triggered and central offline. Data older than 50 s turns grey so it never passes for fresh.

colors:
  primary: "#150f23"
  surface-canvas-dark: "#1f1633"
  surface-night: "#150f23"
  surface-field: "#ffffff"
  surface-press-light: "#f0f0f0"
  ink-deep: "#1f1633"
  ink-press: "#1a1a1a"
  on-primary: "#ffffff"
  on-dark-muted: "#bdb8c0"
  on-dark-faint: "#3f3849"
  accent-lime: "#c2ef4e"
  accent-pink: "#fa7faa"
  accent-violet-mid: "#79628c"
  accent-violet-deep: "#422082"
  hairline-violet: "#362d59"
  ring-focus: "#9dc1f5"
  danger: "#e0242f"
  stale: "#8c8699"

typography:
  display-medium:
    fontFamily: "Rubik, -apple-system, system-ui, sans-serif"
    fontSize: 40px
    fontWeight: 700
    lineHeight: 1.1
    letterSpacing: -0.02em
  heading-md:
    fontFamily: "Rubik, -apple-system, system-ui, sans-serif"
    fontSize: 24px
    fontWeight: 600
    lineHeight: 1.25
    letterSpacing: 0
  heading-sm:
    fontFamily: "Rubik, -apple-system, system-ui, sans-serif"
    fontSize: 20px
    fontWeight: 600
    lineHeight: 1.25
    letterSpacing: 0
  body-strong:
    fontFamily: "Rubik, -apple-system, system-ui, sans-serif"
    fontSize: 16px
    fontWeight: 600
    lineHeight: 1.5
    letterSpacing: 0
  body-md:
    fontFamily: "Rubik, -apple-system, system-ui, sans-serif"
    fontSize: 16px
    fontWeight: 500
    lineHeight: 1.5
    letterSpacing: 0
  label-md:
    fontFamily: "Rubik, -apple-system, system-ui, sans-serif"
    fontSize: 14px
    fontWeight: 500
    lineHeight: 1.29
    letterSpacing: 0
  button-cap:
    fontFamily: "Rubik, -apple-system, system-ui, sans-serif"
    fontSize: 14px
    fontWeight: 700
    lineHeight: 1.14
    letterSpacing: 0.2px
  button-cap-light:
    fontFamily: "Rubik, -apple-system, system-ui, sans-serif"
    fontSize: 14px
    fontWeight: 500
    lineHeight: 1.29
    letterSpacing: 0.2px
  caption:
    fontFamily: "Rubik, -apple-system, system-ui, sans-serif"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 1.43
    letterSpacing: 0
  micro-cap:
    fontFamily: "Rubik, -apple-system, system-ui, sans-serif"
    fontSize: 10px
    fontWeight: 600
    lineHeight: 1.8
    letterSpacing: 0.25px
  code-sm:
    fontFamily: "Monaco, Menlo, Ubuntu Mono, monospace"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 1.43
    letterSpacing: 0

rounded:
  xs: 4px
  sm: 6px
  md: 8px
  xl: 12px
  full: 9999px

spacing:
  xxs: 2px
  xs: 4px
  sm: 8px
  md: 12px
  lg: 16px
  xl: 24px
  xxl: 32px

components:
  button-inverted:
    backgroundColor: "{colors.on-primary}"
    textColor: "{colors.ink-deep}"
    typography: "{typography.button-cap}"
    rounded: "{rounded.md}"
    padding: 12px 16px
  button-inverted-pressed:
    backgroundColor: "{colors.surface-press-light}"
    textColor: "{colors.ink-press}"
    typography: "{typography.button-cap}"
    rounded: "{rounded.md}"
    padding: 12px 16px
  button-ghost-on-dark:
    backgroundColor: "{colors.on-dark-faint}"
    textColor: "{colors.on-primary}"
    typography: "{typography.button-cap}"
    rounded: "{rounded.md}"
    padding: 8px 12px
  button-disabled:
    backgroundColor: "{colors.on-dark-faint}"
    textColor: "{colors.on-dark-muted}"
    typography: "{typography.button-cap}"
    rounded: "{rounded.md}"
    padding: 12px 16px
  button-mic:
    backgroundColor: "{colors.on-dark-faint}"
    textColor: "{colors.on-primary}"
    rounded: "{rounded.full}"
    size: 44px
  button-mic-listening:
    backgroundColor: "{colors.accent-violet-mid}"
    textColor: "{colors.on-primary}"
    rounded: "{rounded.full}"
    size: 44px
  nav-tab:
    backgroundColor: "{colors.surface-night}"
    textColor: "{colors.on-dark-muted}"
    typography: "{typography.label-md}"
    rounded: "{rounded.xl}"
    padding: 8px
  nav-tab-pressed:
    backgroundColor: "{colors.on-dark-faint}"
    textColor: "{colors.on-primary}"
    typography: "{typography.label-md}"
    rounded: "{rounded.xl}"
    padding: 8px
  nav-tab-active:
    backgroundColor: "{colors.accent-violet-mid}"
    textColor: "{colors.on-primary}"
    typography: "{typography.label-md}"
    rounded: "{rounded.xl}"
    padding: 8px
  text-input:
    backgroundColor: "{colors.surface-field}"
    textColor: "{colors.ink-deep}"
    typography: "{typography.body-md}"
    rounded: "{rounded.sm}"
    padding: 10px 12px
  text-input-focused:
    backgroundColor: "{colors.surface-field}"
    textColor: "{colors.ink-deep}"
    typography: "{typography.body-md}"
    rounded: "{rounded.sm}"
    padding: 10px 12px
  select-violet:
    backgroundColor: "{colors.accent-violet-deep}"
    textColor: "{colors.on-primary}"
    typography: "{typography.label-md}"
    rounded: "{rounded.md}"
    padding: 8px 12px
  chip-lime-keyword:
    backgroundColor: "{colors.accent-lime}"
    textColor: "{colors.ink-deep}"
    typography: "{typography.display-medium}"
    rounded: "{rounded.xs}"
    padding: 0 12px
  chip-stale:
    backgroundColor: "{colors.surface-night}"
    textColor: "{colors.stale}"
    typography: "{typography.display-medium}"
    rounded: "{rounded.xs}"
    padding: 0 12px
  chip-pink-keyword:
    backgroundColor: "{colors.accent-pink}"
    textColor: "{colors.ink-deep}"
    typography: "{typography.display-medium}"
    rounded: "{rounded.xs}"
    padding: 0 12px
  chip-attention:
    backgroundColor: "{colors.accent-pink}"
    textColor: "{colors.ink-deep}"
    typography: "{typography.micro-cap}"
    rounded: "{rounded.xs}"
    padding: 2px 6px
  chip-attention-stale:
    backgroundColor: "{colors.primary}"
    textColor: "{colors.stale}"
    typography: "{typography.micro-cap}"
    rounded: "{rounded.xs}"
    padding: 2px 6px
  zone-state-alarm:
    backgroundColor: "{colors.accent-pink}"
    textColor: "{colors.ink-deep}"
    typography: "{typography.body-strong}"
    rounded: "{rounded.xs}"
    padding: 0 8px
  card-panel-compact:
    backgroundColor: "{colors.primary}"
    textColor: "{colors.on-primary}"
    typography: "{typography.body-md}"
    rounded: "{rounded.xl}"
    padding: 12px 16px
  command-status-neutral:
    backgroundColor: "{colors.on-dark-faint}"
    textColor: "{colors.on-primary}"
    typography: "{typography.body-strong}"
    rounded: "{rounded.xs}"
    padding: 0 8px
  command-status-problem:
    backgroundColor: "{colors.accent-pink}"
    textColor: "{colors.ink-deep}"
    typography: "{typography.body-strong}"
    rounded: "{rounded.xs}"
    padding: 0 8px
  value-attention:
    backgroundColor: "{colors.accent-pink}"
    textColor: "{colors.ink-deep}"
    typography: "{typography.body-md}"
    rounded: "{rounded.xs}"
    padding: 0 8px
  sensor-tag:
    backgroundColor: "{colors.primary}"
    textColor: "{colors.on-dark-muted}"
    typography: "{typography.caption}"
    rounded: "{rounded.xs}"
    padding: 2px 8px
  sensor-tag-active:
    backgroundColor: "{colors.on-dark-faint}"
    textColor: "{colors.on-primary}"
    typography: "{typography.caption}"
    rounded: "{rounded.xs}"
    padding: 2px 8px
  pill-neutral-dark:
    backgroundColor: "{colors.surface-night}"
    textColor: "{colors.on-primary}"
    typography: "{typography.caption}"
    rounded: "{rounded.xs}"
    padding: 4px 8px
  banner-danger:
    backgroundColor: "{colors.danger}"
    textColor: "{colors.on-primary}"
    typography: "{typography.body-strong}"
    rounded: 0px
    padding: 12px 16px
  banner-attention:
    backgroundColor: "{colors.accent-pink}"
    textColor: "{colors.ink-deep}"
    typography: "{typography.body-strong}"
    rounded: "{rounded.md}"
    padding: 12px 16px
  notice-attention:
    backgroundColor: "{colors.accent-pink}"
    textColor: "{colors.ink-deep}"
    typography: "{typography.body-md}"
    rounded: "{rounded.md}"
    padding: 12px 16px
  card-panel:
    backgroundColor: "{colors.primary}"
    textColor: "{colors.on-primary}"
    typography: "{typography.body-md}"
    rounded: "{rounded.xl}"
    padding: 24px
  card-panel-stale:
    backgroundColor: "{colors.primary}"
    textColor: "{colors.stale}"
    typography: "{typography.body-md}"
    rounded: "{rounded.xl}"
    padding: 24px
  link-on-dark:
    backgroundColor: "{colors.surface-canvas-dark}"
    textColor: "{colors.on-primary}"
    typography: "{typography.body-md}"
    rounded: "{rounded.xs}"
    padding: 0px
  divider:
    backgroundColor: "{colors.hairline-violet}"
    height: 1px
  focus-ring:
    backgroundColor: "{colors.ring-focus}"
    size: 2px
---

## Overview

The G6 panel is an operate surface. Four students check the alarm central on a phone held in one hand at the lab bench, under fluorescent light or at home at night, and on a PC during the 10/12 demo while the professor watches. That scene sets the rules: one dark canvas on every screen, so the alarm red and the lime state chip carry across a room and nothing glares at night; short, dense copy that reads like a console log; and every state written as words, never shown only as color.

The language comes from a Sentry-inspired marketing system (kept in git history, commit `0e98915`) and keeps its recognizable atoms: the midnight-violet canvas, night panels with violet hairlines, white inverted buttons with uppercase caps and a 0.2px tracking lift, Rubik for every role, and the electric-lime keyword chip. The adaptation turns marketing devices into operating signals: the lime chip marks the one word to read first, hot pink marks attention, and a new red marks the two emergencies.

**Key Characteristics:**
- One polarity: the dark canvas (`{colors.surface-canvas-dark}`) on every screen, chosen by the group. There is no light page.
- The central's state leads the Estado screen (the phone's first tab, the PC's left column) as a sentence ("Central **armada**"), with the state word in the lime chip while the central is calm and in the pink chip during the delay or the alarm.
- Color is a signal, never decoration: lime is the word to read first, pink is attention, red is emergency, grey is stale.
- Midnight panels (`{colors.primary}`) with a 1px `{colors.hairline-violet}` border hold related content; depth is fill and hairline, never shadow.
- One primary action per screen, always `button-inverted` (white fill, ink caps).
- Self-hosted fonts and no external requests: the panel works on localhost or through a tunnel, with no CDN.

### Left out of the app

From the source system, the app drops:
- **Sticker mascots**: no illustration layer at all. The panel shows the house's real zones and states instead.
- **Starfield hero texture**: the canvas is flat `{colors.surface-canvas-dark}`.
- **Lime squiggly footer divider**: there is no marketing footer; separators are the 1px `divider`.
- **The light canvas** (pricing, contact and docs pages) with its nav, footer, pricing cards and light-only pieces: the near-black `button-primary` (on the dark canvas the primary action is the white `button-inverted`), `ink`, `accent-violet`, `surface-press-stronger`, `hairline-cloud` and `hairline-cool`. The white of the light canvas survives only as `{colors.surface-field}`, the fill of text inputs.
- **Marketing type**: `display-hero` (88px), `display-large` (60px), `body-lg` (2.0 leading), `heading-xl`, `heading-lg`, and `code` and `code-strong` at 16px.
- **The eyebrow above headings**: banned in the app. The heading carries its own weight.
- **The glow halo around the CTA**, tilted window-chrome mocks, and the 10px and 18px radii.

## Colors

### Brand & Accent
- **Midnight Violet** (`{colors.primary}`, `#150f23`): the brand's deepest tone. In the app it fills the panels, the source's "strongest dark cards". It is never a button fill here: on the dark canvas the primary action is white.
- **Electric Lime** (`{colors.accent-lime}`, `#c2ef4e`): the keyword chip, one per viewport: the product name on the login, the central's state word on the panel. Ink on lime measures 12.90:1. Never a button, never body text.
- **Hot Pink** (`{colors.accent-pink}`, `#fa7faa`): attention that is not an emergency (see State colors).
- **Mid Violet** (`{colors.accent-violet-mid}`, `#79628c`): the active tab, the selected filter and the microphone while it listens. White on it measures 5.33:1.
- **Deep Violet** (`{colors.accent-violet-deep}`, `#422082`): select fills for the history and statistics filters.

### Surface
- **Dark Canvas** (`{colors.surface-canvas-dark}`, `#1f1633`): the background of every screen.
- **Night** (`{colors.surface-night}`, `#150f23`): the tab bar, pills and the stale chip. Same value as `primary`, as in the source.
- **Field** (`{colors.surface-field}`, `#ffffff`): text-input fill.
- **Press Light** (`{colors.surface-press-light}`, `#f0f0f0`): the hovered or pressed inverted button.
- **Hairline Violet** (`{colors.hairline-violet}`, `#362d59`): 1px panel borders and dividers.

### Text
- **On Primary** (`{colors.on-primary}`, `#ffffff`): text on dark, and the fill of the inverted button.
- **Ink Deep** (`{colors.ink-deep}`, `#1f1633`): text on white, lime and pink fills.
- **On Dark Muted** (`{colors.on-dark-muted}`, `#bdb8c0`): secondary text, labels and inactive tabs.
- **On Dark Faint** (`{colors.on-dark-faint}`, `#3f3849`): ghost and disabled button fills. Never text.
- **Ink Press** (`{colors.ink-press}`, `#1a1a1a`): text of the pressed inverted button.

### State colors
- **Danger red** (`{colors.danger}`, `#e0242f`), new in the app: only two situations, the alarm triggered (`disparo`) and the central offline (`fora do ar`: no news of the central for more than 50 s, either because the ESP32 went silent, as the backend reports, or because the panel itself cannot reach the backend). Always a full-width `banner-danger`, red fill with white text (4.71:1), on every tab. The fill stands out from the canvas at 3.66:1, which is enough for a shape and not enough for text, so red never colors text on the canvas. It never marks a login error, a validation message or decoration: two emergencies, one color.
- **Pink for attention**: entry delay running (`atraso`), a zone degraded (DEG) or in fault, test mode (TESTE), a login error, a refused or expired command, and the state word while the delay runs or the alarm is triggered (the red banner carries the emergency itself). Always a fill with ink text (7.11:1): `chip-attention` for short labels, `notice-attention` for sentences. Pink measures 7.11:1 on the canvas but stays off body-size text: in this system it is a fill, and a pink sentence would compete with the chips.
- **Stale grey** (`{colors.stale}`, `#8c8699`), new in the app: data older than 50 s, the backend's online limit. The panel's text switches to stale grey (4.90:1 on the canvas, 5.32:1 on night), the lime chip loses its fill (`chip-stale`), and the age is written next to it ("atualizado há 73 s"). Grey is never the only cue.
- **Polarity rule**: red fills carry white text; pink and lime fills carry ink text. The flip keeps red and pink apart for color-blind readers, since the two measure only 1.95:1 against each other.

### Focus
- **Focus Ring** (`{colors.ring-focus}`, `#9dc1f5`): a 2px keyboard-focus outline with a 2px offset on every interactive element. The only blue in the system.

### Measured contrast

| Foreground on background | Ratio | Use |
| --- | --- | --- |
| `on-primary` on `surface-canvas-dark` | 17.20:1 | body text |
| `on-dark-muted` on `surface-canvas-dark` | 8.83:1 | secondary text |
| `on-dark-muted` on `surface-night` | 9.59:1 | inactive tabs, panel captions |
| `accent-pink` on `surface-canvas-dark` | 7.11:1 | (fill only, see above) |
| `ink-deep` on `accent-pink` | 7.11:1 | chips and notices |
| `ink-deep` on `accent-lime` | 12.90:1 | keyword chip |
| `on-primary` on `danger` | 4.71:1 | danger banner text |
| `danger` on `surface-canvas-dark` | 3.66:1 | banner shape against the canvas |
| `stale` on `surface-canvas-dark` | 4.90:1 | stale text |
| `stale` on `surface-night` | 5.32:1 | stale text in panels |
| `on-primary` on `accent-violet-mid` | 5.33:1 | active tab |
| `on-dark-muted` on `on-dark-faint` | 5.76:1 | disabled button |
| `ring-focus` on `surface-canvas-dark` | 9.32:1 | focus ring |

## Typography

### Font Family

Rubik is the only UI face, self-hosted from `app/fontes/` under the SIL Open Font License, so the panel makes no request to another site. The source's proprietary display face is replaced by Rubik 700, its documented fallback. Data (`cmd_id`, `event_id`, times) uses the system monospace stack `Monaco, Menlo, Ubuntu Mono, monospace`; nothing else does.

### Hierarchy

| Token | Size | Weight | Line Height | Letter Spacing | Use |
| --- | --- | --- | --- | --- | --- |
| `{typography.display-medium}` | 40px | 700 | 1.1 | -0.02em | Login title; the central's state sentence |
| `{typography.heading-md}` | 24px | 600 | 1.25 | 0 | Screen titles |
| `{typography.heading-sm}` | 20px | 600 | 1.25 | 0 | Panel titles, the wordmark in the header |
| `{typography.body-strong}` | 16px | 600 | 1.5 | 0 | Banner text, emphasized values |
| `{typography.body-md}` | 16px | 500 | 1.5 | 0 | Default UI text, field labels, table cells |
| `{typography.label-md}` | 14px | 500 | 1.29 | 0 | Tabs and filters, sentence case |
| `{typography.button-cap}` | 14px | 700 | 1.14 | 0.2px | Button labels, uppercase |
| `{typography.button-cap-light}` | 14px | 500 | 1.29 | 0.2px | Light button labels, uppercase |
| `{typography.caption}` | 14px | 400 | 1.43 | 0 | Helper text, data age, fine print |
| `{typography.micro-cap}` | 10px | 600 | 1.8 | 0.25px | Chip labels, uppercase |
| `{typography.code-sm}` | 14px | 400 | 1.43 | 0 | IDs and times |

### Principles
- **Functional leading only**: 1.5 on body text, tighter on headings. The marketing 2.0 leading is gone.
- **Caps with tracking on buttons**: `button-cap` and `button-cap-light` are uppercase with a 0.2px lift. Everything else is sentence case, tabs included.
- **No eyebrow above headings.**
- **Tabular figures**: counters and times use tabular numerals so they do not jitter as they update. Only there: Rubik's tabular set also widens parentheses (20.5px against 11.6px for "()" at 16px), so prose keeps proportional figures.

## Layout

### Spacing System
- **Base unit**: 8px.
- **Tokens**: `{spacing.xxs}` 2px · `{spacing.xs}` 4px · `{spacing.sm}` 8px · `{spacing.md}` 12px · `{spacing.lg}` 16px · `{spacing.xl}` 24px · `{spacing.xxl}` 32px.
- **Panel padding**: `{spacing.lg}` on the phone, `{spacing.xl}` on the PC.
- **Fields**: `{spacing.sm}` between a label and its field, `{spacing.lg}` between fields.

### Grid & Container
- One breakpoint, 800px (issue #28).
- **Phone (under 800px)**: one column with 16px side padding. The tab bar (Estado, Histórico, Números, Agente) is fixed at the bottom, within reach of the thumb, padded by the safe-area inset.
- **PC (800px and up)**: two columns in a 1152px container with 24px gaps: status and commands on the left (up to 400px), the selected tab on the right, with the tabs on top of it. The Estado tab hides because the status never leaves the screen.
- **Emergency banners**: one sticky strip right below the header, full width on both layouts, above the two columns on the PC and above whichever tab is open on the phone.
- **Login**: one 400px column, centered across and anchored 20vh from the top, fields directly on the canvas, no panel around them. It never re-centers: a notice that appears pushes only the button and the note down, so the fields stay under the thumb.

### Whitespace Philosophy
Dense, like a log. Related items sit 8px apart, groups 24px apart, and a heading always has more space above it than below it.

## Elevation & Depth

| Level | Treatment | Use |
| --- | --- | --- |
| 0 | Flat `{colors.surface-canvas-dark}` | Every screen |
| 1 | `#150f23` fill (`{colors.primary}` on panels, `{colors.surface-night}` on the tab bar) and a 1px `{colors.hairline-violet}` border | Panels, the tab bar |

No shadows on the dark canvas: elevation is declared once, by fill and hairline. The source's decorative depth (starfield, mascots, glow halo) is left out.

## Shapes

### Border Radius Scale

| Token | Value | Use |
| --- | --- | --- |
| `{rounded.xs}` | 4px | Chips and pills |
| `{rounded.sm}` | 6px | Text inputs |
| `{rounded.md}` | 8px | Buttons, the TESTE banner, notices, selects |
| 0 | 0px | The emergency banners (`banner-danger`), full width |
| `{rounded.xl}` | 12px | Panels, tabs |
| `{rounded.full}` | 9999px | Round controls (the microphone button, #35) |

## Components

> The source documented no hover states. The app adds hover, focus-visible, disabled and busy states to every control.

### Buttons

**`button-inverted`**: the single primary action on a screen (ENTRAR, ARMAR, DESARMAR, CONFIRMAR). White fill, ink `button-cap` label, `{rounded.md}`, at least 48px tall, so it never reads as a third white field next to the 46px inputs. Hover (on devices with a mouse) and press swap to `button-inverted-pressed`.

**`button-ghost-on-dark`**: secondary actions (SAIR, CANCELAR, DESCARTAR, PERGUNTAR). Faint fill, white caps, `{rounded.md}` like the primary, so the two sit side by side with the same corners, at least 44px tall.

**`button-disabled`**: faint fill and muted caps (5.76:1). A busy button (`aria-busy`) takes the pressed fill and changes its label ("ENTRANDO…", "ARMANDO…").

**`button-mic`** and **`button-mic-listening`**: the Agente's microphone, the only round control (`{rounded.full}`), 44px square, with a 24px SVG icon in one 2px stroke (a capsule, an arc and a stand). It is a ghost control like `button-ghost-on-dark`: faint fill and a white icon, so it is never a second white button. It is a toggle (`aria-pressed`) with the fixed accessible name "Falar a pergunta"; pressed, it takes the mid-violet fill of a chosen filter (`button-mic-listening`), and the caption "Ouvindo…" says it in words. Disabled, the icon turns muted.

### Navigation

**`nav-tab`**, **`nav-tab-pressed`** and **`nav-tab-active`**: text tabs in sentence case (`label-md`). Inactive: muted text, on the night tab bar on the phone and straight on the canvas on the PC. Pressed: faint fill and white text. Active: mid-violet fill and white text, marked with `aria-current="page"`. On the PC the active tab names the screen, so the screen's own title is kept only for screen readers.

### Panels and messages

**`card-panel`**: `{colors.primary}` fill, 1px hairline border, `{rounded.xl}`, 16px padding on the phone and 24px on the PC. Panels are never nested.

**`card-panel-stale`**: the same panel with stale-grey text, when its data is older than 50 s.

**`banner-danger`**: full-width red banner with white `body-strong` text, for `disparo` and `fora do ar` only. Both live in one global region right below the header, stuck to the top edge while the page scrolls and visible on every tab, so an emergency is never hidden behind another screen. It runs edge to edge with square corners (the sticky strip would show scrolling content behind rounded ones), its text aligned with the page's content column, and it takes no space while both banners are hidden. It stays until the condition ends. The transition into `disparo` also beeps (two short 880 Hz tones, Web Audio) and vibrates (`[300, 100, 300]`) once; it needs the page open and visible, because the panel only reads the central while it is on screen (outside it, the alert is the backend's e-mail and WhatsApp). The browser only plays sound after the first tap, click or key press on the page, so a page reloaded with a saved session stays silent until then.

**`notice-attention`**: pink fill and ink text, for a sentence that needs attention (a login error, a refused command). Announced with `role="alert"`.

**`chip-attention`**: pink `micro-cap` label (TESTE, DEG, FALHA, ATRASO).

**`chip-lime-keyword`** and **`chip-stale`**: the keyword chip inside a display heading, and its grey form for stale data. The chip fills the display type's line box: no vertical padding, 12px on the sides.

**`pill-neutral-dark`**: small night pill for metadata (data age, origin of a command).

**`divider`**: a 1px `{colors.hairline-violet}` rule.

### Estado screen

Top to bottom, in the phone's Estado tab and in the PC's left column:
1. **Banners**: `banner-danger` for `fora do ar` and for `disparo` (with the first zone) sit outside this screen, in the global sticky region above both columns (the PC) and above every panel tab (the phone), while the page is open and visible; only `banner-attention` for TESTE opens the Estado screen. Their text changes only when the cause changes, so a screen reader announces each cause once; the data age lives in the pill. The `fora do ar` banner says only what the panel knows: the ESP32 when the backend reports the silence, the backend when the panel cannot reach it. One failure, one alert: while the banner names the backend, the pink read-error notice stays hidden.
2. **The state sentence** in `display-medium`: "Central **desarmada**" and "Central **armada**" in `chip-lime-keyword`; "Central em **atraso**" and "Central em **disparo**" in `chip-pink-keyword`. The chip always sits on its own line, so the sentence keeps one height in every state and nothing under it jumps when the central arms or disarms. Red stays in the banner.
3. **Detail line** in muted text: the delay countdown ("A sirene toca em cerca de **27 s**", the seconds in white `body-strong` with tabular figures, so they read first and do not shake as they tick), or what the trigger switched on; the `Modo degradado` chip when some zone is isolated or degraded.
4. **Data-age pill** (`pill-neutral-dark`): "Atualizado há 3 s", or "Última notícia há 7 min" when stale.
5. **Armar e desarmar** (#31), right under the state it changes:
   - One full-width `button-inverted` naming the action the central accepts now: ARMAR while `desarmada`, DESARMAR otherwise. While there is no news it is disabled, with the reason in a caption ("Central fora do ar: o pedido não chegaria."), since the backend would refuse it anyway.
   - DESARMAR opens an inline password form, not a modal: the field, CONFIRMAR DESARME (the screen's only primary while the form is open, so the action button hides) and CANCELAR as `button-ghost-on-dark`. While the request is in flight, CONFIRMAR DESARME reads DESARMANDO… and a second submit does nothing. A wrong password says so in the pink notice ("Senha errada. Digite de novo para desarmar.") and selects the field.
   - While a request is in flight or pending, the button reads ARMANDO… or DESARMANDO… (`aria-busy`) and ignores taps: one tap, one request. After a network failure the next tap resends the same `pedido_id`, for as long as the command could still be alive (35 s); after that a tap is a new request.
   - Under it, a `card-panel-compact` shows the last command: the status word (`command-status-neutral` for pendente and aceito, `command-status-problem` for recusado, vencido, ocupado, inválido, sem relógio, sem resposta, sem confirmação and não saiu), one sentence on what it means, and a caption with the action, who asked and how, the pending age and the `cmd_id` in `code-sm`.
6. **Zonas**: one `card-panel` holding a list, one row per zone split by `divider`s, never four separate cards. Each row: number, room, the FPGA state name (`Vigia`, `Confirma`, `Alarme degradado`...; `zone-state-alarm` for the three alarm states; a zone switched off says "Isolada" in muted text, whatever its FSM state), the two `sensor-tag`s named after the real sensors (`sensor-tag-active` and the word "acusou" once a sensor fired since arming), and `chip-attention`s for DEG, Falha and Teste.
7. **Conexão**: a two-column definition list; a value that needs attention (FPGA without answer, backend without MQTT) becomes `value-attention`.
8. **Últimos comandos** (#66): the last 10 requests in one `card-panel` list, one row per command split by `divider`s, two lines each. Line one, with 8px gaps: the time only (`HH:MM:SS`, São Paulo) in `code-sm`, the action in `body-strong` and the status word in the same chip as the command panel (`command-status-neutral` or `command-status-problem`); the chip is a single line and wraps only as a last resort, when a very long word meets a very narrow screen. Line two, the full row width: who asked, how (painel or voz), the route (via MQTT, via HTTP, or "sem envio") and the `cmd_id` in `code-sm`, which never breaks and, when it does not fit, moves down whole with no separator left behind. When the list mixes days, a day row (`caption`, muted, "Hoje" or "05/12") comes before the first command of each day, so the time cell keeps one width and every action lines up; when all commands are from today there are no day rows. It reads "Lendo os comandos…" until the first answer and "Nenhum comando ainda." when empty. It refreshes every 5 s and whenever a command changes, so a double tap shows up as one row.

Stale (no news for more than 50 s): every text in the screen turns `{colors.stale}`, labels and section titles included, keyword chips lose their fill (`chip-stale`), pink chips become a 1px stale ring on the midnight fill (`chip-attention-stale`), and only the age pill keeps white text, since it explains the grey. Tag fills hang 8px outside the text column, so plain sensor names line up with the room name and plain state words with the panel edge.

**`focus-ring`**: the 2px `{colors.ring-focus}` outline, offset 2px from the element.

### Histórico screen

The Histórico tab (the PC's default right column, under the tabs) is a filter bar over one `card-panel` of events:
1. **Filters**, in one block above the list: the period toggles (1, 7 or 30 days; 7 by default), the Zona and Evento `select-violet`s side by side, each with its label above, and the "Mostrar eventos de teste" checkbox, on by default like the API. Every control is 44px tall. A change empties the list and reads again at once, so the rows never belong to the previous filter.
2. **Summary line** in muted `caption`: "Os 100 eventos mais recentes nos últimos 7 dias." or "3 eventos no último dia."
3. **The list**, one `card-panel` holding a real `<table>`: Hora, Zona, Evento, Estado, Motivo and Marcas, rows split by `divider`s, no zebra. Hora in `code-sm` muted (day/month and time, São Paulo, year left out); Evento in `body-strong`, the one column that reads first; Zona, Estado and Motivo in `caption`, Motivo muted. Zones read "1 · hall", and "Central" for the events that belong to the central itself (armou, desarmou, teste ligado...). A `disparo` row shows the first zone and "primeira zona"; a zone alarm shows the sensor that fired by the zone's own name ("sensor PIR", "sensor ultrassom"), and a test alarm says which injection ("teste: só A"). Marcas holds `chip-attention`s: DEG and TESTE, pink with ink text. Red never appears: the history is past events, and the red banners are for the emergency in progress.
4. **The same table becomes a list when it is narrow** (a container query on the panel: under 40rem, which is the phone and also a PC window below about 1115px, where the right column is too narrow for six columns). Two lines per event: line one is the time, the marks pushed to the right edge and the event title, which takes the full line under the time when it does not fit beside it (its basis is 10rem, so it never wraps in a sliver); line two is zona, estado and motivo. The header row stays for screen readers only. It is one markup. Changing `display` on table elements can drop their table meaning in some browsers, so the table, its row groups, rows, headers and cells carry explicit ARIA roles (`table`, `rowgroup`, `row`, `columnheader`, `cell`): a screen reader announces the same table in both layouts. A DEG chip on a "Disparo" row is the event's own flag: the central was in degraded mode when it fired.
5. **States**: "Lendo os eventos…" until the first answer; "Nenhum evento nesse período. Mude o período ou tire um filtro." when empty; a `notice-attention` with the API's message when the read fails ("Os eventos abaixo são da última leitura." when rows are on screen). While the tab is open it reads again every 10 s and redraws only when the list changed.

### Números screen

The Números tab (the PC's right column, behind its tab) reads `/api/estatisticas` and writes the answer, with no big-number cards (a row of cards with one huge figure each is the hero-metric template the system refuses):
1. **Period**, in the same filter block as the Histórico: the 1, 7 or 30-day toggles (7 by default), then two date fields, De and Até, and APLICAR. The fields are `text-input`s (white, ink text, 44px tall) with the browser's own date picker, side by side with their labels above; APLICAR is a `button-ghost-on-dark`, content-sized on the PC and full width on the phone, because the screen never takes a second white button next to the Estado column's ARMAR. A period button clears the dates, and APLICAR with both dates drops the toggles. The range counts the whole "Até" day, in Brasília time. A wrong range (start after end) shows the API's own message in the pink notice ("O inicio do periodo vem depois do fim."); one date missing says so locally, and that notice stays until the period changes (the 30 s refresh does not clear it). Every change hides the numbers and reads again, so nothing on screen belongs to the previous period.
2. **Context line** in muted `caption`: "De 29/11/2026 15:23 a 06/12/2026 15:23. Sem os eventos de teste." The API leaves test events out of the statistics by default, and the line says so once.
3. **Three sentences** at the body size (16px) in weight 400, a step lighter than `body-md`, with the value of each in `body-strong` (600) and tabular figures, so the figures are what the eye finds: "Nesse período, a central disparou **2 vezes**." (triggers, counted by incident), "Disparos em modo degradado: **50%**." and "Zona mais degradada: **1 · hall**." ("nenhuma" when no zone degraded). With no trigger in the period there is no share to show, so the second sentence is replaced by a plain one, "Sem disparos para medir a proporção de degradados.", rather than a dash. No chip, no color: the numbers are the emphasis.
4. **Por zona**: one `card-panel` holding a real `<table>`, built like the Histórico's (same panel, same `divider` rows, same container query, same explicit ARIA roles). Columns: Zona, Alarmes, Confirmados, Degradados, % degradados, Falhas, Tempo em falha and Isolamentos. Zona in `body-strong`; every other column right-aligned in tabular figures, headers included, so the digits line up. `% degradados` is a percent ("33,3%") or "—" when the zone had no confirmation or degradation; `Tempo em falha` reads "0 s", "42 s", "3 min" or "1 h 5 min", always on one line. Eight columns are tight in the PC's right column (about 680px), so the cells sit closer than the Histórico's (4px sides) and long header words carry a soft hyphen ("Confir-mados"): they break only when the room runs out. The Falhas column takes 12px on its left, so a hyphenated "% degra-dados" never reads as one line with "Falhas". **When the panel is narrow** (under 40rem: the phone, and a PC window below about 1115px) each zone becomes a block: the zone name on line one, then the numbers in two columns, each with its own name (taken from `data-rotulo`, hidden from screen readers, which keep the table's headers), label on the left in muted `caption` and value on the right. Tempo em falha takes the last line whole, since it can run to hundreds of hours when a fault is still open.
5. **Conexão**: the same definition list as the Estado screen, with Quedas, Tempo fora and Reinícios da ESP32.
6. **States**: "Lendo os números…" until the first answer; a `notice-attention` with the API's message when the read fails ("Os números abaixo são da última leitura." when numbers are on screen). While the tab is open it reads again every 30 s and keeps only the newest answer.

### Agente screen

The Agente tab (the PC's right column, behind its tab) is a conversation log over one question form, with no avatars and no chat bubbles:
1. **The log**, newest at the bottom, in the order of the page. Each exchange is the question in `body-strong` straight on the canvas, then one `card-panel-compact` with the answer in weight 400 (the agent's text goes in with `textContent` and `white-space: pre-wrap`, so line breaks survive and nothing is read as markup) and, under it, a muted `caption` naming what the backend consulted: "Consultou: estatísticas", "Consultou: estado da central e eventos" (estatísticas, estado da central, eventos, comandos), or "Não consultou o backend." when the model answered with no tool. That caption is the evidence that the numbers came from the backend. Asking for a command (`propor_comando`) is not a consultation, so it adds no caption; the proposal appears instead. After an answer the page scrolls only if the exchange does not fit on screen, so on the PC the Estado column stays where it was.
2. **The proposal** lives inside the answer's panel, split from the text by a `divider`, because panels are never nested: "O agente propõe **armar** a central." in `body-strong`, then CONFIRMAR and DESCARTAR side by side, equal width. Proposing runs nothing: only a tap on CONFIRMAR calls the same function as the Estado column's button, with origin `painel`. DESARMAR shows the password field in the card from the start (label "Sua senha, para confirmar o desarme", the same `text-input`), with the same copy for a wrong password in a `notice-attention` inside the card ("Senha errada. Digite de novo para desarmar.", field selected) and for an empty field ("Digite a sua senha para desarmar."). While the request is in flight CONFIRMAR reads ARMANDO… or DESARMANDO… (`aria-busy`) and a second tap does nothing. When another command is already pending (one started from the Estado column, for instance), CONFIRMAR sends nothing, whatever the action: the card says "Já há um pedido em andamento na central. Espere ele terminar e confirme de novo." in its notice and stays open. Once the command exists the card follows it with the Estado column's words: the sentence turns into "Você confirmou: armar a central.", the status chip (`command-status-neutral` for pendente and aceito, `command-status-problem` for the rest) and the sentence of what it means, the `cmd_id` in `code-sm` below, until the status leaves "pendente". One proposal is open at a time: the next answer that arrives closes the open one, which stays in the log as a muted line, "Proposta de armar descartada: você fez outra pergunta." (DESCARTAR leaves "Proposta de armar descartada."). A proposal already confirmed is never closed: it keeps following its command.
3. **The form**, under the log (a `divider` above it once there is a log): a "Pergunta" label, a `text-input` textarea of three lines (Enter sends, Shift+Enter breaks the line; up to 1000 characters, which is what the backend reads) with the `button-mic` at its right edge, level with the box's bottom, and PERGUNTAR as `button-ghost-on-dark`, full width on the phone and content-sized on the PC. While the model thinks the button reads PENSANDO… (`aria-busy`, muted caps), the box is read-only, the microphone is disabled, a caption says "O modelo pode levar alguns segundos." and a second send does nothing: one question, one request. The question leaves the box only when the answer arrives; after any error it stays there, so a tap sends it again.
   - **By voice** (#35): a tap on the microphone starts the browser's speech recognition in Brazilian Portuguese (one phrase, no partial text). While it listens the microphone is pressed (`button-mic-listening`), the caption says "Ouvindo…" (the same live region as the "thinking" caption, so it is announced), the box is read-only and PERGUNTAR is disabled, so a typed send and a spoken one never race. A second tap cancels with no request and no notice. What was heard fills the box and goes out at once, as a question with origin `voz`; the log then shows the muted caption "Por voz" under that question, with no new color. If the request fails, the phrase stays in the box and keeps the origin `voz` until the person edits it.
   - A proposal born from a spoken question confirms with origin `voz`, so the central's command list says "pela voz"; a typed question keeps `painel`. The command is still the same function and the same CONFIRMAR: voice only replaces the keyboard, and the agent still proposes while the person decides.
   - The microphone exists only where the browser has the Web Speech API: with no support (Firefox, some iPhones) the button is not drawn and the box takes the full width; the keyboard's own dictation is the fallback. Leaving the tab closes the microphone.
4. **Weights of the buttons.** The screen's one white button is CONFIRMAR, because it is the only control here that changes the central, and it exists only while a proposal waits for a decision. PERGUNTAR is ghost: a question reads and changes nothing, and on the PC the Estado column's white ARMAR or DESARMAR is already in view (the same reason as APLICAR on Números). The microphone is ghost too (a round `button-mic`): speaking only fills the question box. DESCARTAR is ghost, beside CONFIRMAR. On the PC a proposal puts a second white button in the viewport next to the Estado column's, and it is the same act by another route; the phone never has more than one.
5. **Empty state**: a muted paragraph says what to ask and that the agent only proposes ("Pergunte pelo estado da central, pelos eventos e pelos números, ou peça para armar ou desarmar. O agente consulta o backend e só propõe: quem confirma é você. Por exemplo:") and two example questions as filter-style buttons ("Qual zona mais entrou em modo degradado?", "Como está a central?"). A tap fills the box and does not send. The block goes away with the first answer.
6. **Errors**, always in the `notice-attention` above the box, with the API's own words and what to do next: 503 "Agente desligado: falta G6_LLM_URL ou G6_LLM_MODELO no .env." (names the variables, never their values), 502 "O modelo não respondeu. Tente de novo em instantes." (only the text before the colon: the rest is the model client's error, which can carry the model's address), and "O backend não respondeu. Confira se ele está rodando e tente de novo." when the network fails, each followed by "A sua pergunta continua na caixa."; an empty box says "Escreva a pergunta." with no request. The microphone's errors use the same notice and never clear the box: "O navegador bloqueou o microfone. No celular, abra pelo endereço https do túnel." (permission denied; the browser only grants the microphone on https or localhost), "Não ouvi nada. Toque no microfone e fale de novo." (silence, or an empty result), and "Não consegui ouvir agora. Toque no microfone e tente de novo, ou escreva a pergunta." for anything else (network, no microphone).
7. **Memory**: the conversation lives only in the open page. Leaving the account (or a new login) starts a clean one; changing tabs keeps it.

### Inputs

**`text-input`**: (also the De and Até date fields of the Números screen and the Agente's question box, a three-line textarea that resizes vertically) white field, ink text, `{rounded.sm}`, at least 44px tall, with a transparent 1px border so forced-colors mode still draws a frame. Focus adds an inset shadow of `{colors.ink-press}` at 15% (`0 2px 10px inset`) and the `focus-ring`.

**`select-violet`**: deep-violet select for filters, `label-md` text, at least 44px tall, `{rounded.md}`. The browser's own arrow is replaced by a 16px inline SVG chevron at the right edge (a data-URI background would break the panel's `default-src 'self'` policy); the label sits above it in muted `label-md`, `{spacing.xs}` apart. The first option names the unfiltered state ("Todas as zonas", "Todos os eventos").

**Filter toggles** (the 1, 7 and 30-day period): the `nav-tab` states on a `button` with `aria-pressed`, `{rounded.xl}`, at least 44px tall. Unpressed: night fill, muted text; pressed: `nav-tab-active` (mid violet, white text). They are one group labelled "Período", three equal columns on the phone and content-sized on the PC.

**Checkbox**: the native box, 20px, `accent-color` mid violet, inside a label row at least 44px tall, so the whole row is the touch target.

**`link-on-dark`**: white and underlined; the underline is the whole affordance.

### Browser surfaces

Text selection in mid violet with white text, a dark caret in fields, thin violet scrollbars, autofilled fields kept white, and `color-scheme: dark` for native controls.

## Do's and Don'ts

### Do
- Lead the Estado screen with the central's state written as a sentence, the state word in the lime chip (pink during the delay or the alarm).
- Keep `{colors.accent-lime}` to one element per viewport.
- Use `{colors.danger}` only for `disparo` and `fora do ar`, as a full-width `banner-danger` with white text, visible on every tab.
- Use pink fills with ink text for attention: delay, DEG, fault, TESTE, login errors, refused commands.
- Show the age of every live reading, and switch to stale grey past 50 s.
- Write every state in words; color only reinforces it.
- Give each screen one `button-inverted`; everything else is ghost or text.
- Keep touch targets at 44px or more.

### Don't
- Don't use red for errors, validation or decoration; that is pink's job.
- Don't put an eyebrow above a heading.
- Don't add accent colors beyond lime and pink; red and grey are state signals, not accents.
- Don't put body text in lime or pink.
- Don't add shadows to panels, and don't nest panels.
- Don't use monospace for anything but data (IDs, times, counts).
- Don't stand emoji or Unicode glyphs in for icons: draw SVG in one stroke weight, or use words.
- Don't load fonts, scripts or styles from another site.

## Responsive Behavior

### Breakpoints

| Name | Width | Key Changes |
| --- | --- | --- |
| Phone | under 800px | One column, tab bar fixed at the bottom, 16px panel padding |
| PC | 800px and up | Two columns (status left, tabs and the selected screen right), 24px panel padding |

### Touch Targets
- Buttons, tabs and fields are at least 44px tall at every width.
- The bottom tab bar adds `env(safe-area-inset-bottom)` so it clears the iPhone home indicator.

### Collapsing Strategy
- The status column and the selected screen stack into one column under 800px, and the tab bar moves to the bottom.
- Tables (history, statistics) become lists when their panel is narrow, on the phone and in a small PC window, instead of scrolling sideways.

## Iteration Guide

1. Focus on one component at a time; extend the system, don't rebuild it.
2. Reference tokens by name (`{colors.danger}`, `card-panel-stale`). The CSS variables in `app/estilo.css` carry the same names.
3. Run `npx @google/design.md lint DESIGN.md` after edits.
4. New states are new component entries (`-pressed`, `-stale`, `-disabled`), not prose buried in a paragraph.
5. Keep `{colors.accent-lime}` scarce: one per viewport.
6. Before adding a color, try saying the state in words.
