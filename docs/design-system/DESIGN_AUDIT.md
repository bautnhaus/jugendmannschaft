# KadAssist – UI-Audit `index.html` (Jugendmannschaft-dev, Stand `main` b7a7590, 05.12.2026)

Ziel: Grundlage für ein konsistentes Design System.
Methode: Statische Analyse aller CSS-Blöcke und der im JS erzeugten Markups. Die App selbst wurde nicht gerendert, weil sie einen Supabase-Login braucht.
Zeilenangaben beziehen sich auf `index.html`.

---

## 1. Ausgangslage in Zahlen

| Kennzahl | Wert | Bewertung |
|---|---|---|
| `<style>`-Blöcke | **39** (davon 6 hinter `</body>`/`</html>`, ab Z. 5688) | CSS wächst als „Patch-Schichten“; jede Feature-Korrektur hängt einen neuen Block an |
| CSS-Regeln | ~1.575 | |
| Deklarationen mit `!important` | **952 von 4.763 (20 %)** | Spezifitäts-Wettrüsten; Reihenfolge entscheidet über Optik |
| CSS-Variablen (Tokens) | **15**, davon nur 8 im Light Mode definiert | Fast alle Werte sind hart codiert |
| Verschiedene Farbwerte (roh) | **155** (1.098 Verwendungen) | Großteil sind Tailwind-Paletten-Werte (slate/blue/green/red/amber) |
| Verschiedene `border-radius` | **16** (0, 2, 3, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 18, 50 %, 999px) | |
| Verschiedene `font-size` | **28** (9–64px + 1× `clamp`) | |
| Verschiedene `font-weight` | 7 (400, 500, 600, **650**, 700, **750**, 800) | |
| Verschiedene `padding`-Werte | **93** | |
| Verschiedene Höhen (`min-height`/`height`) | **48** | |
| Verschiedene `box-shadow` | 21 | |
| Inline-`style="…"` im Markup/JS | 178 | v. a. `margin-top` an Toolbars, `width:100%` |
| Native Browser-Dialoge | 15× `confirm()`, 1× `prompt()` | neben eigenen Modal-Dialogen |
| Dark-Mode-Mechanismen | 4 verschiedene Selektor-Muster (s. 3.1) | |

---

## 2. Komponenten-Inventar: Funktion → Komponente

| Funktion in der UI | Verwendete Komponente(n) / Klassen | Anmerkung |
|---|---|---|
| **Hauptaktion** (Speichern, Einladen, Anlegen) | `button.primary` (40×), `.btn.primary` | Solid blau. **Ausnahme:** In der Spieltagsdetailansicht ist `.primary` hellblau mit Rahmen (Z. 5723) |
| **Nebenaktion** (Abbrechen, Zurück) | `<button>` ohne Klasse (73×), `.secondary` (7×), `.photoSheetCancel` | `.secondary` hat **keinen Stil**, nur `order:-1` (dreht die Reihenfolge um) |
| **Destruktive Aktion** | `button.danger` (6×), `.dangerText` im Menü (5×) | Im Dark Mode blau, siehe 4.1 |
| **Positive Sonderaktion** | `.reactivatePlayerButton` (grün, `!important`) | Eigene Variante nur für einen einzigen Fall |
| **Outline-Akzent-Button** | `.jsonButton`, `.backupVerifyChooseButton`, `.dashboardEventEmpty button` | 3 Implementierungen für dieselbe Optik (blauer Rahmen/Text bzw. hellblau gefüllt) |
| **Große Kachel-Aktion** | `.trainingBulkAction`, `.trainingBuildTeamsButton`, `.matchdayBulkSelect button`, `.matchdayActionStack button` | Höhen 40/48/58/64px |
| **Auswahl-Kachel** | `.choiceButton` (68px, r=11) | |
| **Icon-Button: Zurück** | `.iconBack` + `arrow_back` (17×) | Einheitlich, aber 4× ohne `aria-label` (Z. 3100, 3113, 3178, 3191) |
| **Icon-Button: Mehr/Optionen** | `.iconMore`, `.matchdayPlayerOptionsButton`, Inline-Button (Z. 2032) + `more_vert` | 3 Varianten; Z. 3623: `more_vert` wird für „Bearbeiten“ benutzt |
| **Icon-Button: Hinzufügen** | `.iconAddButton` | 2× definiert: 42px/r11 (Z. 14 ff.) und 40px/r10 `!important` (Z. 339 ff.) |
| **Icon-Button: Schließen** | `.iconButton` + `close` (nur 2 Dialoge, Z. 3419/3428), `.playerSearchClear`, `.photoRemoveButton` (rot, rund) | Die meisten Modals haben **kein** Schließen-X, sondern einen Text-Button „Abbrechen“ oder „Zurück“ |
| **Tabs / Segmented Control** | `.tabs`, `.trainingOverviewTabs`, `.trainingSegmented`, `.trainingTeamTabs`, `.trainingDetailTabs`, `.matchdayDetailTabs`, `.rosterViewTabs`, `.playerListModeTabs` | **8 Varianten** für dasselbe Muster, siehe 3.2 |
| **Filter-Chip** | `.playerFilterChip` (32px), `.trainingFilterChip` (34px → 32px), `.weekdayChip` (36px), `.trainingTrainerChip` (32px, `!important`) | 4 Varianten |
| **Status-Chip / Badge** | `.chip`, `.badge`, `.positionBadge`, `.trainingStatus`, `.inactiveStatusChip`, `.matchdayStatusChip`, `.matchdayNominationBadge`, `.matchdaySuspensionBadge`, `.matchdaySuspensionExceptionBadge`, `.dashboardRolePill`, `.participationBadge`, `.playerEventMarker`, `.trainingEventChip`, `.playerCardSquadBadge` | **14 Klassen**, zwei Formen (Pill vs. abgerundetes Rechteck), siehe 3.3 |
| **Karte / Container** | `.card` (r14), `.playerCardTile`, `.trainingCompactCard`, `.trainingNextCard`, `.playerListRow`, `.matchdaySquadTile`, `.backupVerifyStatus` (r12) … | Radien 9–15px |
| **Listenzeile** | `.playerListRow`, `.trainingItem`, Team-/Vereinsmitglieder-Zeilen | |
| **Modal** | `.modal` + `.modalbox` (Bottom Sheet, r=18 oben) | Gemeinsamer Container, aber uneinheitlicher Kopf und Fuß, siehe 3.5 |
| **Action Sheet** | `#photoSheet` / `.photoSheetBackdrop` | Eigener Overlay-Typ, nur für Fotos |
| **Kontextmenü** | `.matchdayOptionsMenu` (r12, Items r8) | Wird auch für Training, Teammitglieder und Admin-Teams benutzt; Name passt nicht mehr |
| **Seitenkopf / Detailkopf** | `.detailHeader`, `.trainingDetailHeader`, `.mehrPageHeader`, `.modalHeader`, `.sectionHeading` | 5 Varianten |
| **Formularfeld** | `input[type=…]` (r9, 42px), `textarea` (r9, 70px), `select`, `label.matchdayCreateField` | Sonderhöhen 36/38/40px in Filter-/Suchfeldern |
| **Rückmeldung / Toast** | `showStatus(msg,'ok'/'error')`, Hinweisboxen mit `#bfdbfe`- bzw. `#ead18a`-Rahmen | |
| **Bestätigung** | `confirm()` nativ (15×) **und** eigene Modals mit Begründungsfeld (Ausnahme, Vormerkung, Sperre) | 2 Interaktionsmuster |
| **Navigation** | `.appBottomNav` (5 Tabs, Material Symbols) | |
| **Icons** | Material Symbols Outlined (über `materialIcon()` **und** direkt per `<span>`) + Unicode ★ ☆ ✓ → ⚠ | 2 Icon-Quellen |

---

## 3. Inkonsistenzen auf Komponentenebene

### 3.1 Theming-Architektur (4 Varianten)
| Muster | Vorkommen | Problem |
|---|---|---|
| `html[data-theme="dark"] …` | 434 | ok (expliziter Dark Mode) |
| `@media (prefers-color-scheme:dark) { html:not([data-theme="light"]) … }` | 361 | ok, aber jede Regel ist **doppelt** gepflegt (identische Werte für „dark“ und „system dark“) |
| `… html:not([data-theme="light"]):not([data-theme="dark"]) …` | 35 | dritte Schreibweise für dasselbe |
| `html:not([data-theme]) …` | 20 | vierte Schreibweise; 8× **ohne** Media Query → Fehler, siehe 4.2 |
| `body.dark …` (Z. 169–173) | 5 | **Toter Code**: `body.dark` wird nirgends gesetzt |

Die JS-Logik setzt bei „System“ gar kein Attribut (Z. 5505: `removeAttribute('data-theme')`).

### 3.2 Tabs / Segmented Controls – 8 Implementierungen
| Klasse | Container-Radius | Button-Radius | Höhe | Aktiv-Farbe (Light / Dark) |
|---|---|---|---|---|
| `.tabs` | – | 10 (global) | 44 | `#dbeafe` / `var(--accent)` |
| `.trainingOverviewTabs`, `.trainingSegmented` | 999 | 999 | 38 | `#2563eb` / `var(--accent)` = `#3b82f6` |
| `.trainingTeamTabs` | 999 | – | – | – |
| `.playerListModeTabs` | **13** | **10** | 40 | `var(--primary,#2563eb)` (`--primary` **nicht definiert**) / **`#3569e8`** (nur hier) |
| `.matchdayDetailTabs`, `.trainingDetailTabs` | – | – | – | Schrift 11/12/14px bzw. `clamp(11px,2.8vw,14px)` |
| `.rosterViewTabs` | – | – | – | nur Dark-Overrides vorhanden |

→ Derselbe Zweck („zwischen Ansichten wechseln“) erscheint mal als Pill-Segment, mal als abgerundetes Rechteck und mal als Tab-Leiste, jeweils mit einem anderen Aktiv-Blau.

### 3.3 Chips & Badges – zwei Formen, zwei Gewichte
| Klasse | Radius | Schrift | Gewicht | Padding |
|---|---|---|---|---|
| `.chip` | 999 | 14 | – | 5/9 |
| `.badge`, `.positionBadge` | 999 | 13 → 11 (im Spieltag) → 10 (mobil) | – | 4/8 → 3/6 |
| `.trainingStatus` | 999 | 12 | 600 | 4/9 |
| `.inactiveStatusChip` | 999 | 12 | 700 | 3/8 |
| `.matchdayNominationBadge` | 999 | 11 | 700 | 3/8 → 4/8 |
| `.dashboardRolePill` | 999 | 10 | 700 | 2/7 |
| `.matchdayStatusChip` | **7** (`!important`) | 12 | **750** | 4/9 |
| `.matchdaySuspensionBadge` | **6** (Z. 5699); die zweite Definition mit 7/12px/750 in Z. 6443 ist wirkungslos, siehe 4.4 | 11 | 700 | 3/7 |
| `.trainingEventChip` | **6** | 13 | – | 0/4 |

→ Auf derselben Spieltagskachel steht ein Nominierungs-Badge als Pill (999) neben einem Sperr- bzw. Status-Chip als Rechteck (7px).

### 3.4 Buttons – Größen und Radien
- **Höhen für normale Buttons:** 44 (Default), 42, 40, 36, 34, 32, 30, 29 sowie Kachel-Buttons mit 48/58/64/68.
- **Radien:** 10 (Default), 11 (`.choiceButton`, `.iconAddButton` v1), 8 (`.matchdayPlayedToggle`, Menü-Items), 12 (Bottom-Nav), 999 (Segmented), 50 % (Foto entfernen), 0 (`.matchdayPlayerOptionsButton` v2).
- **Primärfarbe:** `var(--accent)`, aber im Spieltag `.primary` = hellblau `#eff6ff` mit Text `#2563eb` (Z. 5723). Dieselbe Klasse sieht also je nach Ort unterschiedlich aus.
- **Danger-Farbe:** `var(--danger)` (Z. 14) bzw. hart `#dc2626 !important` (Z. 5313). Im Dark Mode wäre `--danger` `#f87171`, wird dort aber übersteuert.
- **Button-Reihenfolge im Dialog-Fuß:** meist `[Primär][Abbrechen]`. Im Backup-Dialog (Z. 4080/4140) ist der Hauptbutton **nicht** `.primary`, und `.secondary` wird per `order:-1` nach vorne geholt. Die Einladung (Z. 3869) nutzt gestapelte Vollbreiten-Buttons mit Inline-Styles.
- **`.matchdayPlayerOptionsButton`** zweimal komplett unterschiedlich definiert: 36px, Rahmen, r10 (Z. 14 ff.) vs. 32px, rahmenlos, r0, transparent (`!important`, Z. 1801 ff.).
- **`.personalProfilePhotoButton`** zweimal direkt hintereinander mit 48px und 46px definiert.

### 3.5 Modals & Seitenköpfe
- Kopfbereich: `.modalHeader` (Backup), `.detailHeader` (Spielerkarte), `.trainingDetailHeader`, Kopf mit `.iconButton`-X (Ereignis-Dialoge) oder gar kein Kopf.
- Schließen: per X, „Abbrechen“, „Zurück“ oder Tippen auf den Hintergrund – je nach Dialog unterschiedlich.
- Abstand der Toolbar über Inline-Style: `margin-top` 12, 14 oder 16px.
- Bestätigungen: native `confirm()`/`prompt()` (ohne Theme, ohne Begründungsfeld) neben eigenen, gestalteten Modals.

### 3.6 Karten, Container, Overlays
- Radien: `.card` 14, `.modalbox` 18, `.matchdayOptionsMenu` 12, Hinweisboxen 10, `.backupVerifyStatus` 12, Kacheln 9/11/12/13/15.
- Schatten: 21 verschiedene Werte; Karten teils mit `0 1px 2px #00000008`, teils `0 1px 3px #0f172a08`, teils ohne. Menüs `0 8px 24px #0f172a1f` (light) vs. `0 12px 30px rgba(0,0,0,.4)` (dark).
- Ränder: 1px vs. 2px für Hervorhebungen (`2px solid #93c5fd`, `2px solid #86efac`) – kein gemeinsames „selected/highlighted“-Muster.

---

## 4. Echte Darstellungsfehler (beim Audit gefunden)

### 4.1 Danger-Buttons im Dark Mode blau
Z. 557 und 1121: `button.danger` steht in derselben Selektorliste wie `button.primary` und bekommt `background: var(--accent)` (blau).
Repariert wurde das nur für `.playerCardActions` und `.modalbox .toolbar` (Z. 5313). **„Foto/Wappen löschen“ im Foto-Sheet (Z. 2762) bleibt im Dark Mode blau.**

### 4.2 Theme-Regeln greifen im Modus „System“ im falschen Theme
Bei „System“ fehlt das Attribut `data-theme`. Deshalb passen folgende Regeln **unabhängig von der OS-Einstellung**:
- **Z. 5662 ff.:** `html:not([data-theme="light"]) …hasSuspensionException.isNominated` → dunkelgrüne Kachel `#102f24` **auch im hellen System-Modus**. Die Regel steht nach der hellen Variante (Z. 5654) und gewinnt deshalb.
- **Z. 5679:** Statuschip derselben Kachel → dunkelrot `#5b2029` im hellen System-Modus.
- **Z. 1906 ff.:** Nominierte Kacheln bekommen helle Schrift `#e2e8f0` auch im hellen System-Modus (geringer Kontrast).
- **Z. 311–312:** `.rosterViewTabs` nutzt `var(--surface-2)`, das im Light Mode nicht definiert ist.
- **Z. 1742 ff., 5304, 5308:** helle Varianten mit `html:not([data-theme])` ohne Media Query greifen auch im dunklen System-Modus. Ob spätere Regeln das überdecken, hängt von der Reihenfolge der Blöcke ab.

### 4.3 Nicht definierte Variablen
`--primary`, `--surface`, `--card-bg` und `--progress` werden benutzt, aber nie definiert. `--surface-2`, `--surface-3` und `--text-soft` gibt es nur im Dark Mode. Im Light Mode greift deshalb der Fallback oder gar nichts.

### 4.4 Wirkungslose Regeln durch wörtliches `\n` (im Browser bestätigt)
Z. 6443 enthält die Zeichenfolge `\n` als Text im CSS. Der Browser liest daraus die Selektoren `n.matchdaySuspensionBadge` und `n .playerListRow.matchdaySquadTile.isSuspended`. Diese passen auf kein Element, die jeweils ersten Selektoren dieser Regeln sind also tot. Ebenfalls ungenutzt: `.matchdayPlayedToggle` (nur CSS, kein Markup) und `body.dark` (wird nie gesetzt).

---

## 5. Feingranulare Token-Streuung → Vorschlag

| Token-Gruppe | Ist (Auswahl) | Vorschlag |
|---|---|---|
| **Radius** | 0, 2, 3, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 18, 50 %, 999 | `--r-xs: 6px` (kleine Chips/Marker) · `--r-sm: 8px` (Menü-Items, Toggles) · `--r-md: 10px` (Buttons, Inputs) · `--r-lg: 14px` (Karten, Kacheln, Menüs) · `--r-xl: 18px` (Sheets/Modals) · `--r-full: 999px` (Pills, Avatare) |
| **Schriftgröße** | 28 Werte | `11 · 12 · 14 · 16 · 18 · 20 · 24` (+ Display für Platzhalter-Icons) |
| **Schriftgewicht** | 400–800 inkl. 650/750 | `400 · 600 · 700` (800 nur Header) |
| **Abstand** | 93 Padding-, 16 Gap-Werte | 4er-Raster: `4 · 8 · 12 · 16 · 20 · 24` (2 nur für Mikro-Padding) |
| **Control-Höhe** | 48 Werte | `--h-sm: 32px` (Chips, Inline-Toggles) · `--h-md: 40px` (sekundäre Controls, Tabs) · `--h-lg: 44px` (Standard-Touch-Target, Inputs, Buttons) · `--h-xl: 56px` (Kachel-Aktionen) |
| **Schatten** | 21 Werte | `--shadow-sm` (Karte) · `--shadow-md` (Menü/Popover) · `--shadow-lg` (Sheet), je Theme |
| **Farben** | 155 Rohwerte | Semantische Tokens statt Hex: `--color-bg`, `--surface-1/2/3`, `--text`, `--text-muted`, `--border`, `--accent` (+ `-subtle`, `-on`), `--danger`, `--success`, `--warning`, `--info` (je `-subtle`, `-border`, `-text`), dazu die bestehenden Kategoriefarben `--training`, `--matchday`, `--events`. **Alle** Tokens in Light **und** Dark definieren. |

---

## 6. Empfohlene Reihenfolge

1. **Fehler aus Kapitel 4 beheben** (klein, unabhängig, sofort sichtbar).
2. **Token-Schicht** in genau einem `:root`- und einem Dark-Block anlegen. Ein einziges Dark-Muster wählen, z. B. `:root[data-theme="dark"], @media(dark){:root:not([data-theme="light"])}`, oder die JS-Logik bei „System“ ein aufgelöstes `data-theme` setzen lassen. Dann entfällt die doppelte Pflege komplett.
3. **Komponenten konsolidieren**, in dieser Reihenfolge, weil sie am häufigsten vorkommen:
   Button (`primary` / `secondary` / `ghost` / `danger` × `sm` / `md` / `lg`, `icon`) → Segmented Control (1 Komponente statt 8) → Chip (`filter`) und Badge (`status`, mit Varianten `neutral` / `info` / `success` / `warning` / `danger`) → Card/Tile → Modal (fester Kopf mit Titel + X, fester Fuß mit `[Abbrechen][Primär]`) → Menü.
4. **`confirm()`/`prompt()`** durch ein eigenes Bestätigungs-Modal ersetzen.
5. **Die 39 Style-Blöcke** in eine CSS-Datei bzw. geordnete Abschnitte überführen: Tokens → Base → Komponenten → Views. Ziel ist, `!important` weitgehend zu entfernen.
