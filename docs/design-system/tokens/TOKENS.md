# KadAssist · Design Tokens

Stand: 10.12.2026 · fasst die Entscheidungen **E-01 bis E-25** aus `ENTSCHEIDUNGEN.md` zusammen.

| Datei | Inhalt |
|---|---|
| `tokens.css` | alle Tokens für Hell (`:root`) und Dunkel (`[data-theme="dark"]`) |
| `tokens_uebersicht.png` | Farbfelder und Beispielkomponenten, nur aus `tokens.css` gerendert |
| `tokens_testseite_hell.html` / `_dunkel.html` | dieselbe Übersicht als HTML (Tokens eingebettet, offline lauffähig) |

---

## 1 · Einbindung

1. **E-01 zuerst umsetzen.** `data-theme` ist danach immer `light` oder `dark`. Deshalb kennt die Datei nur zwei Blöcke und keine `@media(prefers-color-scheme)`-Kopien.
2. Den Inhalt von `tokens.css` als **ersten** `<style>`-Block in `index.html` einfügen. Er ersetzt `:root{--bg…}` (Z. 17) und die beiden Dark-Variablenblöcke (Z. 453 ff., Z. 1017 ff.).
3. Komponenten verwenden nur noch Tokens, keine Hex-Werte und kein `!important`.
4. Reihenfolge der Umsetzung: E-01/E-02 → Tokens → E-06 → E-04 → E-03 → E-05 → E-07 → E-10 → E-09 → E-08 → E-11.

Die Tokens sind in **drei Ebenen** aufgebaut. Komponenten greifen nur auf Ebene 3 zu, oder auf Ebene 2, wenn es kein Komponenten-Token gibt.

```
Ebene 1  Rohwerte          #2563eb, 10px, 16px …        (nur in tokens.css)
Ebene 2  Bedeutung         --accent-fill, --radius-control, --fs-body …
Ebene 3  Komponente        --btn-primary-bg, --field-r, --chip-fs …
```

---

## 2 · Farben

### Basis

| Token | Hell | Dunkel | Verwendung |
|---|---|---|---|
| `--bg` | `#f5f7fb` | `#0b1220` | Seitenhintergrund |
| `--card` | `#ffffff` | `#111827` | Karte, Dialog |
| `--surface-2` | `#f8fafc` ★ | `#1e293b` | Box in Karte (E-09) |
| `--surface-3` | `#f1f5f9` ★ | `#263449` | Hover, gedrückt (E-07) |
| `--text` | `#172033` | `#f1f5f9` | Text |
| `--text-soft` | `#475569` ★ | `#cbd5e1` | Sekundärtext, Icons, Segment-Text |
| `--muted` | `#667085` | `#a7b3c5` | Meta, Platzhalter |
| `--line` | `#dbe1ea` | `#334155` | Kartenränder, Trennlinien |
| `--line-strong` | `#cbd5e1` ★ | `#475569` ★ | Ränder von Feldern, neutralen Buttons, Chips |
| `--header-bg` / `--header-fg` | `#0f172a` / `#f8fafc` ★ | gleich | App-Kopf |

★ = neu in der Token-Datei. Die Werte stammen aus den Entscheidungen; dort waren sie als Hex-Werte notiert (z. B. `#cbd5e1` in E-04/E-05/E-10). `--surface-2/-3` und `--text-soft` fehlten bisher im Hellmodus (Nebenbefund).

### Akzent und Destruktiv (E-02, E-06)

| Token | Hell | Dunkel | Verwendung |
|---|---|---|---|
| `--accent` | `#2563eb` | `#3b82f6` | Text, Links, Ränder (Kontrast dunkel auf `--card` 4,8:1) |
| `--accent-fill` | `#2563eb` | `#60a5fa` | gefüllte Flächen: primary, aktive Tabs/Chips |
| `--on-accent` | `#ffffff` | `#0b1220` | Text auf `--accent-fill` |
| `--danger-fill` / `--on-danger` | `#dc2626` / `#fff` | gleich | destruktive Buttons, in beiden Themes rot |

### Töne (E-05) und Zahlenfarben (E-09)

| Ton | Hell bg / border / fg | Dunkel bg / border / fg |
|---|---|---|
| `--tone-neutral-*` | `#f1f5f9` / `#e2e8f0` / `#475569` | `#263449` / `#475569` / `#cbd5e1` |
| `--tone-info-*` | `#eff6ff` / `#bfdbfe` / `#1d4ed8` | `#1e3a5f` / `#315781` / `#bfdbfe` |
| `--tone-success-*` | `#f0fdf4` / `#bbf7d0` / `#15803d` | `#123524` / `#166534` / `#86efac` |
| `--tone-warning-*` | `#fef3c7` / `#fde68a` / `#92400e` | `#422006` / `#a16207` / `#fde68a` |
| `--tone-danger-*` | `#fef2f2` / `#fecaca` / `#b91c1c` | `#451a1a` / `#7f1d1d` / `#fecaca` |
| `--yes` / `--no` | `#15803d` / `#dc2626` | `#4ade80` / `#f87171` |

---

## 3 · Form und Maß

### Radien – nur vier Werte

| Token | Wert | Für |
|---|---|---|
| `--radius-control` | 10px | Buttons (E-04), Icon-Buttons (E-07), Felder (E-10), Boxen und Hinweise (E-09) |
| `--radius-card` | 14px | Karten, Listenkarten, Kacheln (E-09) |
| `--radius-sheet` | 18px | Dialog / Bottom Sheet, nur oben (E-08) |
| `--radius-pill` | 999px | Segmented Control (E-03), Chips, Badges, Tags (E-05) |

Ausnahme: der runde Overlay-Button auf Fotos (E-07, 28px, `border-radius:50%`).

### Höhen – sieben Stufen

| Token | Wert | Für |
|---|---|---|
| `--size-lg` | 44px | Button lg, Feld md, Dialog-Fuß |
| `--size-md` | 40px | Button md, Icon-Button md |
| `--size-seg` | 38px | Segment |
| `--size-sm` | 36px | Feld sm (Listen) |
| `--size-xs` | 32px | Chip, Icon-Button sm |
| `--size-badge` | 22px | Badge |
| `--size-tag` | 20px | Tag klein |

### Abstände

`--space-1` 4 · `--space-2` 6 · `--space-3` 8 · `--space-4` 10 · `--space-5` 12 · `--space-6` 16 px

---

## 4 · Typografie (E-11)

| Token | px | Stärke | Für |
|---|---|---|---|
| `--fs-display` | 24 | 700 | große Kennzahlen |
| `--fs-title-l` | 22 | 700 | Seitentitel, Spielername |
| `--fs-title-m` | 18 | 700 | Abschnitte, Dialogtitel, App-Kopf |
| `--fs-title-s` | 16 | 600 | Karten-, Listen-, Kacheltitel |
| `--fs-body` | 16 | 400 | Fließtext, Felder, Button lg |
| `--fs-body-s` | 14 | 400 / 600 | Sekundärtext, Label, Button md, Tabs |
| `--fs-caption` | 13 | 400 / 500 | Meta, Kennzahl-Labels, Chips |
| `--fs-micro` | 12 | 500 / 600 | Navigation, Badges, 4er-Tabs – **Minimum** |
| `--fs-tag` | 11 | 500 | einzige Ausnahme: Tag klein (Position) |

Stärken `--fw-regular` 400 · `--fw-medium` 500 · `--fw-semibold` 600 · `--fw-bold` 700.
Zeilenhöhen `--lh-tight` 1.15 · `--lh-title` 1.25 · `--lh-body` 1.45 · `--lh-ui` 1.2.
Eingabefelder nie unter 16px (iOS-Zoom, E-10).

---

## 5 · Komponenten-Tokens → Entscheidung

| Präfix | Entscheidung | Kern |
|---|---|---|
| `--btn-*` | E-04 | lg 44/16, md 40/14, r10, 600; primary · neutral · tonal · danger |
| `--icbtn-*` | E-07 | md 40 (Icon 24), sm 32 (Icon 20), r10, grau |
| `--seg-*` | E-03 | 38px Pille, 14px (4 Segmente 12px), aktiv `--accent-fill` |
| `--chip-*`, `--badge-*`, `--tag-*` | E-05 | Chip 32/13, Badge 22/12, Tag 20/11, Töne |
| `--card-*`, `--box-*`, `--chev` | E-09 | Karte r14/12, Box r10/10 gefüllt, Hervorhebung = Ton info |
| `--field-*`, `--label-*` | E-10 | md 44, sm 36, r10, 16px, Fokus Rand + Ring |
| `--dlg-*` | E-08 | r18, Padding 16, Titel 18, Fuß-Lücke 8 |
| `--focus-*` | E-10 | Fokusfarbe und Ring, für alle fokussierbaren Elemente nutzbar |

---

### Ergänzung T-02 (E-12 – E-25, 10.12.2026)

| Token | Wert | Für |
|---|---|---|
| `--font-mono` | `ui-monospace, SFMono-Regular, Menlo, monospace` | technische Details, 12px (E-21) |
| `--hero-icon` | 56px | Ergebnis-Ansicht (E-14) |
| `--check-size` | 22px | Checkbox (E-18) |
| `--progress-h` | 4px | Fortschrittsbalken (E-24) |
| `--toast-bg` / `--toast-fg` / `--toast-border` | hell `--header-bg` / `--header-fg` / transparent; dunkel `--surface-3` / `--header-fg` / `--line-strong` | Toast (E-24) |
| `--notice-r` / `--notice-pad` | 10px / 12px ringsum | Hinweis (E-12, Innenabstand E-36) |
| `--stat-fs` | `--fs-display` (24) | Kennzahl-Kachel (E-13) |
| `--list-row-min` | 44px | Zeile in Listengruppe (E-15) |

Alle Farben der neuen Komponenten kommen aus den bestehenden Tönen (`--tone-*`). Es gibt keine neuen Farbwerte.

## 6 · Kompatibilität

Am Ende von `:root` stehen Aliase für Namen, die `index.html` heute verwendet:

| Alt | Neu | Hinweis |
|---|---|---|
| `--danger` | `--no` | identische Werte |
| `--ok` | `--yes` | identische Werte |
| `--primary` | `--accent` | war undefiniert |
| `--surface`, `--card-bg` | `--card` | waren undefiniert |

Nach der Umsetzung ersetzen und die Aliase löschen. `--tile-*` (Spielerkarten-Kacheln) und `--progress` (inline gesetzt) bleiben komponentenlokal.

---

## 7 · Abgleich mit den Entscheidungen

Beim Zusammenführen sind zwei Unstimmigkeiten aufgefallen. Beide sind in `ENTSCHEIDUNGEN.md` korrigiert:

1. **E-10** hatte „Höhe 44 wie Button **md**“. In E-04 heißt 44px **lg** (md = 40px). Nur der Text war falsch, der Wert stimmt.
2. **E-11** nannte als 11px-Ausnahme „Badges“. Laut E-05 sind Badges aber 12px/600, und 11px/500 gilt für **„Tag klein“** (`.positionBadge`, `.trainingPosition`). Das Token heißt daher `--fs-tag`. E-11-CSS, Skala-Bild und Prüfkriterium sind angepasst.

## 8 · Prüfung

- `tokens_uebersicht.png` ist ausschließlich aus `tokens.css` gerendert. Alle Komponenten-Tokens lösen in Hell und Dunkel korrekt auf (geprüft per `getComputedStyle`).
- Nach der Umsetzung sollten in `index.html` außerhalb des Token-Blocks keine Hex-Farben mehr vorkommen (Ziel; heute 155 verschiedene Farbwerte). Ausnahmen sind Spielerkarten-Kacheln und Karten-Symbole (Gelb/Rot).
