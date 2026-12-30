# KadAssist Design System – Entscheidungsprotokoll

Hier wird jede Design-Entscheidung festgehalten, **bevor** sie umgesetzt wird.
Grundlage: [`DESIGN_AUDIT.md`](DESIGN_AUDIT.md) (Analyse von `index.html`, Stand `b7a7590`, 05.12.2026).

> **Hinweis (10.12.2026):** Zeilenangaben („Z. …“) beziehen sich auf den Stand `b7a7590` und sind veraltet. Bei der Umsetzung nach Selektor oder Funktionsname suchen. In der E-08-Tabelle ist die Zeile „Backup wiederherstellen?“ entfallen (alter JSON-Import entfernt); heute gibt es 14× `confirm()` und 1× `prompt()`, siehe `ABGLEICH_BACKUP_RESTORE_2026-12-10.md`.

## Arbeitsweise
- Jede Abweichung bekommt eine ID (`E-xx`) mit Problem, Entscheidung, Begründung, Umsetzungsschritten und Prüfkriterien.
- Vorschläge werden mit dem **echten App-CSS** gerendert (Vorher/Nachher) und erst nach Freigabe als „entschieden“ markiert.
- Umsetzung erfolgt **später und gebündelt**, nicht während der Entscheidungsrunden.
- Reihenfolge: auffälligste Abweichungen zuerst.

### Status-Werte
| Status | Bedeutung |
|---|---|
| 🟡 Vorschlag | gerendert, wartet auf Entscheidung |
| 🟢 Entschieden | freigegeben, noch nicht umgesetzt |
| 🔵 Vorbereitet | entschieden **und** Code-Änderung liegt als Patch bereit |
| 🟣 In DEV | in `develop` gemergt und nach DEV ausgeliefert, Prüfung durch den Nutzer offen |
| ✅ Umgesetzt | in `develop` gemergt und auf DEV geprüft |

## PROD-Stand (13.12.2026)

Alle Entscheidungen mit ✅ in der Übersicht sind seit dem 13.12.2026 auch in **PROD** (Lauf „Deploy PROD“ 49085935164, `main` = `d7d36c8`), dazu C1–C7 und die Korrekturen aus `PRUEFUNG_APP_2026-12-11.md`. In PROD geprüft laut Deiner Rückmeldung „Passt“. Ablauf und Rückweg: `docs/prod-release/DESIGN_SYSTEM_PROD_UEBERSICHT_2026-12-13.md`.

## Übersicht

| ID | Thema | Typ | Status | Artefakte |
|---|---|---|---|---|
| E-01 | Theme „System“ in hell/dunkel auflösen | Fehler + Architektur | ✅ Umgesetzt (10.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | Patch, `RUNDE1_VORHER_NACHHER.html` |
| E-02 | Danger-Buttons immer rot | Fehler | ✅ Umgesetzt (10.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | Patch, `RUNDE1_VORHER_NACHHER.html` |
| E-03 | Eine Segmented Control für alle Tab-Leisten | Konsistenz | ✅ Umgesetzt (10.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | `E-03_TABS_VORSCHLAG.html`, `vorschlaege/E-03_segmented-control_vorschlag.css` |
| E-04 | Button-System: 4 Varianten, 2 Größen | Konsistenz | ✅ Umgesetzt (10.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | `E-04_BUTTONS_VORSCHLAG.html`, `vorschlaege/E-04_buttons_variante-A_tonal.css` |
| E-05 | Chips & Badges: 5 Tönungen, eine Form | Konsistenz + Fehler | ✅ Umgesetzt (10.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | `E-05_CHIPS_BADGES_VORSCHLAG.html`, `vorschlaege/E-05_chips-badges_vorschlag.css` |
| E-06 | Kontrast: aktive Flächen im Dark Mode | Barrierefreiheit | ✅ Umgesetzt (10.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | `E-06_DARK_AKZENT_VORSCHLAG.html`, `vorschlaege/E-06_dark-akzent_option2.css` |
| E-07 | Icon-Buttons: 3 Varianten, 2 Größen | Konsistenz + Fehler | ✅ Umgesetzt (10.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | `bilder/E-07_*.png`, `vorschlaege/E-07_icon-buttons_A_abgerundet.css` |
| E-08 | Dialoge: Kopf, Fuß, Bestätigungen (✕/Abbrechen nach Dialogtyp) | Konsistenz + UX | ✅ In DEV, auf DEV geprüft (11.12.2026) laut Deiner Rückmeldung | `bilder/E-08_*.png`, `vorschlaege/E-08_dialog_vorschlag.css` |
| E-09 | Karten & Kacheln: 2 Ebenen, ein Radius-Paar | Konsistenz + Fehler | ✅ Umgesetzt (11.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | `bilder/E-09_*.png`, `vorschlaege/E-09_karten_A_box-gefuellt.css` |
| E-10 | Formularfelder: 2 Größen, immer 16px, ein Fokus | Konsistenz + Fehler + Mobil | ✅ Umgesetzt (11.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | `bilder/E-10_*.png`, `vorschlaege/E-10_formularfelder_A_16px.css` |
| E-11 | Typografie: 8 Stufen, 4 Stärken, min. 12px | Konsistenz + Lesbarkeit | ✅ Umgesetzt (11.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | `bilder/E-11_*.png`, `vorschlaege/E-11_typografie_vorschlag.css` |
| T-01 | Token-Datei: alle Festlegungen E-01–E-11 | Grundlage Umsetzung | ✅ Umgesetzt (10.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | `tokens/tokens.css`, `tokens/TOKENS.md`, `tokens/tokens_uebersicht.png` |
| E-12 | Hinweis-Box: eine Komponente, 5 Töne, Icon/Titel/Liste | Konsistenz + Fehler | ✅ Umgesetzt (11.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | `ABGLEICH_BACKUP_RESTORE_2026-12-10.md`, `bilder/E-12-25_*.png`, `vorschlaege/E-12-25_vorschlag.css` |
| E-13 | Kennzahl-Kacheln mit Ton | Konsistenz | ✅ Umgesetzt (11.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | wie E-12 |
| E-14 | Ergebnis-Ansicht (Erfolg / nicht ausgeführt) | Neues Muster | ✅ Umgesetzt (11.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | wie E-12 |
| E-15 | Listengruppe als zweite Listenform | Neues Muster | ✅ Umgesetzt (11.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | wie E-12 |
| E-16 | Abschnittstitel und Statusgruppen | Konsistenz | ✅ Umgesetzt (11.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | wie E-12 |
| E-17 | Vergleichstabelle „Heute / Danach“ | Neues Muster | ✅ Umgesetzt (11.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | wie E-12 |
| E-18 | Checkbox, Checkbox-Gruppe, Zustimmung | Lücke | ✅ Umgesetzt (11.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | wie E-12 |
| E-19 | Datei-Auswahl | Lücke | ✅ Umgesetzt (11.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | wie E-12 |
| E-20 | Dialogtyp „Ablauf“ (Ergänzung E-08) | Konsistenz + UX | ✅ Umgesetzt (11.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | wie E-12 |
| E-21 | Aufklappbereich, technische Details, Rollenkennzeichen | Konsistenz | ✅ Umgesetzt (11.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | wie E-12 |
| E-22 | Schlüssel/Wert-Liste | Lücke | ✅ Umgesetzt (11.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | wie E-12 |
| E-23 | Button-Zustände: deaktiviert, beschäftigt, Hilfetext | Lücke | ✅ Umgesetzt (10.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | wie E-12 |
| E-24 | Fortschritt und Toast | Lücke | ✅ Umgesetzt (11.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | wie E-12 |
| E-25 | Sprache und Sicherheitsaussagen | Grundsatz | ✅ Umgesetzt (11.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | wie E-12, `E-25_textliste.md` |
| E-26 | Seitenaufbau und Abstände | Konsistenz | ✅ Umgesetzt (11.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | `bilder/E-26_seitenabstaende_{hell,dunkel}.png`, `vorschlaege/E-26_seitenabstaende_A.css` |
| E-27 | Pfeile Zurück und Vorwärts | Icons | ✅ Umgesetzt (11.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | `bilder/E-27_pfeile_vergleich_{hell,dunkel}.png`, `ABGLEICH_ICONS_2026-12-11.md` |
| E-28 | Icon-Katalog | Icons | ✅ Umgesetzt (11.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | `bilder/E-28_icons_fragen_{hell,dunkel}.png`, `DESIGN_SYSTEM.md` §7 |
| E-29 | Auswahl „Wie viele Teams?“ + Kaderempfehlung Spielerliste | Komponenten-Nutzung | ✅ Umgesetzt (11.12.2026, Teamanzahl, Spielerliste und Spieltags-Kader auf DEV geprüft laut Deiner Rückmeldung) | `bilder/E-29_teamanzahl_vorschlag_{hell,dunkel}.png`, `bilder/E-29_teamanzahl_umsetzung.png` |
| E-30 | Vereinsliste und Verwaltungsansichten ohne Karte in Karte | Komponenten-Nutzung | ✅ Umgesetzt (12.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | `bilder/E-30_vereine.png`, `bilder/E-30_verein.png`, `mockup/E-30_vereinsliste_umbau.py` |
| E-31 | Bereich „Mehr“: einheitlicher Seitenaufbau, Namen und Wege | Konsistenz + UX | ✅ in Etappen: E-31a ✅ (12.12.2026, auf DEV geprüft laut Deiner Rückmeldung), E-31b ✅, E-31c ✅, E-31d ✅ (auf DEV geprüft laut Deiner Rückmeldung „Passt“) | `bilder/E-31_heute_*.png` |
| E-32 | Ein Zurück-Pfeil je Seite (Vereins- und Mannschaftsverwaltung) | Navigation | ✅ Umgesetzt (12.12.2026, auf DEV geprüft laut Deiner Rückmeldung „Passt“) | `bilder/E-32_ein_zurueck_pfeil.png`, `mockup/C5-7_E-32_umbau.py` |
| E-33 | Benachrichtigungen (E22): Glocke mit Zähler, Benachrichtigungsliste, Symbole | Komponenten + Icons | ✅ Umgesetzt (16.12.2026, E22 P6: Glocke und Liste, auf dem iPhone in DEV geprüft laut Deiner Rückmeldung „Passt“). Entschieden 16.12.2026. Symbol-Umstellung Sperrausgleich ✅ auf DEV geprüft. **In PROD seit 18.12.2026** (Deploy R5, Stand `b01b40e`), Sichtprüfung R6 in PROD bestanden am 19.12.2026 | `../e22/E22_hifi_v1_{light,dark}.png`, `../e22/E22_hifi_v1.css`, `../E22_BENACHRICHTIGUNGEN_SPEZIFIKATION.md` §8–9 |
| E-34 | Hinweis „Neu in KADAssist“ auf der Startseite (einmalig, mit Tour) | Komponenten-Nutzung + Icon | ✅ Umgesetzt, in PROD seit 19.12.2026 (Deploy #36, `e49eb97`) | `bilder/E34_Neuigkeit_vorher_nachher_{hell,dunkel}.png`, `mockup/E34_neuigkeit_mockup.cjs`, `tools/e34-check/check.cjs` |
| E-35 | Hinweis „Neu in KADAssist“ stärker hervorheben (Etikett „Neu“, Haupt-Knopf) | Komponenten-Nutzung | ✅ Umgesetzt, in PROD seit 19.12.2026 (Deploy #37, `7ec4eea`), Sichtprüfung in PROD bestanden. Davor in DEV geprüft laut Deiner Rückmeldung. Entschieden 19.12.2026 (Variante „1+2“) | `bilder/E35_Neuigkeit_hervorheben_{hell,dunkel}.png`, `mockup/E35_neuigkeit_hervorheben_{mockup.cjs,compose.py}`, `tools/e34-check/check.cjs` |
| E-36 | Hinweise ringsum 12 px Innenabstand (wie Karten) | Tokens + Komponente | ✅ Umgesetzt, in PROD seit 20.12.2026 (Deploy #38, `d18ac28`), Sichtprüfung in PROD bestanden. Auf DEV geprüft laut Deiner Rückmeldung „Passt“, entschieden 20.12.2026 | `bilder/E36_Hinweis_Innenabstand{,_Ausschnitt}_{hell,dunkel}.png`, `mockup/E36_hinweis_innenabstand_{mockup.cjs,compose.py}` |
| E-37 | Hinweis „Neu in KADAssist“ je Rolle, Touren zu E04 Paket 5, Symbole „Geplante Wechsel“ | Komponenten-Nutzung + Icon | 🟣 In DEV, auf DEV geprüft (29.12.2026, „DEV-Test passt“). PROD offen | `bilder/E37_Neuigkeit_je_Rolle_{hell,dunkel}.png`, `bilder/E37_Geplante_Wechsel_Symbole.png`, `mockup/E37_neuigkeit_je_rolle_mockup.cjs`, `tools/e37-check/check.cjs` |
| T-02 | Token-Ergänzung für E-12 – E-25 | Grundlage Umsetzung | ✅ Umgesetzt (10.12.2026, auf DEV geprüft laut Deiner Rückmeldung) | `tokens/tokens.css`, `tokens/TOKENS.md` |

---

## E-01 · Theme „System“ in hell/dunkel auflösen
**Status:** 🔵 Vorbereitet (in Runde 1 gerendert und weitergegeben, nicht widersprochen)

**Problem:** Bei „System“ entfernt die App `data-theme`. Das CSS nutzt deshalb vier verschiedene Selektor-Muster (`html[data-theme="dark"]`, `html:not([data-theme="light"])`, `html:not([data-theme="light"]):not([data-theme="dark"])`, `html:not([data-theme])`). Einige Regeln greifen im falschen Theme:
- „Ausnahme + nominiert“ erscheint im hellen System-Modus dunkelgrün (Z. 5662 ff.).
- „nominiert“: Position und Sterne sind im hellen System-Modus fast unsichtbar (Z. 1906 ff.).

**Entscheidung:**
1. Das Theme-Script löst „System“ per `matchMedia('(prefers-color-scheme: dark)')` in `light` bzw. `dark` auf und setzt immer `data-theme`. Die gewählte Einstellung steht in `data-theme-preference`.
2. Wechselt das Gerät sein Erscheinungsbild, übernimmt die App das live (Listener auf `matchMedia`).
3. Die 35 Selektoren `html:not([data-theme="light"]):not([data-theme="dark"])` werden zu `html[data-theme="dark"]`. Sie stehen weiter im Dark-Media-Query, das Verhalten bleibt also gleich.

**Begründung:** Das CSS muss künftig nur noch **ein** Dark-Muster kennen (`[data-theme="dark"]`). Das ist die Voraussetzung für Tokens, die nur einmal pro Theme definiert werden.

**Folgearbeiten (später, eigene Entscheidung):** Die ~361 Regeln in `@media (prefers-color-scheme: dark)` sind danach Duplikate der `html[data-theme="dark"]`-Regeln und können entfallen. Die Regeln mit `html:not([data-theme])` sind wirkungslos und können gelöscht werden. Außerdem das Theme-Script in den `<head>` verschieben, damit beim Laden nichts aufflackert.

**Umsetzung:** `patches/E-01_E-02_theme-system_danger-rot.patch` (gemeinsam mit E-02), anwenden mit `git apply`.

**Umgesetzt am 10.12.2026 (develop):** Patch angewendet. Zusätzlich die 10 Selektoren `html:not([data-theme="light"]):not([data-theme="dark"])` der neuen Wiederherstellungs-Ansicht (`.rr*`) auf `html[data-theme="dark"]` umgestellt; danach kommt das Muster nirgends mehr vor. Automatisch geprüft für Einstellung Hell/Dunkel/System × Gerät hell/dunkel: `data-theme` immer aufgelöst, Systemwechsel live übernommen, `button.danger` überall `rgb(220,38,38)`, keine Skriptfehler, Inline-Skripte syntaktisch ok.

**Prüfkriterien:**
- [ ] „System“ + Gerät hell sieht pixelgleich aus wie „Hell“ (im Mockup bestätigt)
- [ ] „System“ + Gerät dunkel sieht pixelgleich aus wie „Dunkel“ (im Mockup bestätigt)
- [ ] „Hell“ ist vorher/nachher unverändert (im Mockup bestätigt)
- [ ] Auf DEV: Gerät zwischen hell und dunkel umschalten, während die App offen ist
- [ ] Auf DEV: Einstellungsseite zeigt weiterhin „System“ als Auswahl

---

## E-02 · Danger-Buttons immer rot
**Status:** 🔵 Vorbereitet

**Problem:** Im Dark Mode stand `button.danger` in derselben Selektorliste wie `button.primary` (Z. 557, 1121) und wurde blau. Rot war nur für `.playerCardActions` und `.modalbox .toolbar` nachträglich korrigiert. „Foto/Wappen löschen“ im Foto-Sheet blieb blau.

**Entscheidung:** `button.danger` wird aus den Primary-Listen entfernt. Die bestehende Rot-Regel (Z. 5313) gilt für alle `button.danger, .btn.danger`: Hintergrund `#dc2626`, Text weiß, in beiden Themes.

**Begründung:** Destruktive Aktionen müssen in jedem Theme und jedem Kontext gleich aussehen. Im Dark Mode bleibt es bewusst bei `#dc2626` statt `--danger` (`#f87171`), weil weißer Text auf `#f87171` zu wenig Kontrast hat.

**Hinweis für die Token-Phase:** Später als `--danger-solid` (Fläche) bzw. `--danger` (Text/Icon) trennen.

**Umsetzung:** im selben Patch wie E-01.

**Prüfkriterien:**
- [ ] Alle Danger-Buttons in Hell und Dunkel `rgb(220,38,38)` (im Mockup bestätigt)
- [ ] Auf DEV: Foto-Sheet → „Foto löschen“ im Dark Mode rot

---

## E-03 · Eine Segmented Control für alle Tab-Leisten
**Status:** ✅ Umgesetzt (10.12.2026, auf DEV geprüft laut Deiner Rückmeldung). Entschieden am 05.12.2026.

**Problem:** Sieben Tab-Leisten erfüllen denselben Zweck mit abweichender Optik, verteilt auf **51 CSS-Regeln**:

| Klasse | Ort | Abweichung heute |
|---|---|---|
| `.trainingOverviewTabs` | Trainingsübersicht | Referenz (Pille, 38px, 14px) |
| `.trainingSegmented.trainingDetailTabs` | Training-Detail (4 Tabs) | Schrift `clamp(11px,2.8vw,14px)` ≈ 11px |
| `.trainingSegmented.matchdayDetailTabs` | Spieltag-Detail (4 Tabs) | Schrift 12/11px |
| `.trainingSegmented.rosterViewTabs` | Kader aktiv/inaktiv | Dark: Aktiv `#2563eb` statt `#3b82f6` |
| `.trainingSegmented.playerListModeTabs` | Spielerliste Anwesenheit/Ereignisse | **Rechteck** r10 in Container r13 mit Rahmen, 40px, Dark-Aktiv `#3569e8`, nutzt undefiniertes `--primary` |
| `.trainingTeamTabs` / `.trainingTeamTab` | Teams im Training | 13/14px, eigene Klasse für Buttons |
| `.matchdayDetailTabs` (alt) | – | Regeln Z. 446/447 teilweise überholt |

**Vorschlag (gerendert, alle Werte im Browser gemessen):**

| Eigenschaft | Wert |
|---|---|
| Container | Radius 999, Padding 3px, Gap 2px; hell `#eef2f7` ohne Rahmen; dunkel `var(--surface-2)` + 1px `var(--line)` |
| Segment | Radius 999, Höhe 38px, Padding 6px 8px, Schrift 14px/500, Text `--seg-text` (hell `#475569`, dunkel `#cbd5e1`); lange Texte mit `…` |
| Segment aktiv | Hintergrund `var(--accent)` (hell `#2563eb`, dunkel `#3b82f6`), Text weiß, **600**, Schatten `0 1px 2px #0002` |
| 4 Segmente | Schrift 12px, Padding 6px 3px. Bei 390px und 360px Breite wird nichts abgeschnitten |
| Neue Tokens | `--seg-bg`, `--seg-border`, `--seg-text`, `--seg-active-bg`, `--seg-active-text` |

**Entscheidungen (05.12.2026):**
1. Aktiver Tab fett (**600**), inaktive 500, damit der Zustand nicht nur an der Farbe erkennbar ist. ✔
2. Höhe einheitlich **38px**. ✔
3. Leisten mit 4 Tabs: **12px** Schrift, Beschriftungen bleiben unverändert. Kürzere Texte sind vorerst nicht vorgesehen. ✔

**Umsetzungsschritte (nach Freigabe):**
1. Tokens `--seg-*` im `:root`- und Dark-Block definieren.
2. Einen Komponentenblock `/* Component: Segmented Control */` anlegen, Werte aus `vorschlaege/E-03_segmented-control_vorschlag.css`, aber **ohne** die Spezifitäts-Hilfen (`body:not(#_)`, `!important`).
3. Aus den 51 bestehenden Regeln nur die **visuellen** Eigenschaften entfernen (`background`, `color`, `border*`, `border-radius`, `padding`, `min-height`, `font-size`, `font-weight`, `box-shadow`). Layout (`grid-template-columns`, `margin`, `overflow`) bleibt.
4. Optional, als eigener Schritt: einheitliche Klasse `.segmented` im Markup (6 Stellen im JS) statt `trainingSegmented`/`trainingOverviewTabs`/`trainingTeamTabs`.
5. Prüfung per Pixelvergleich: alle Leisten pro Theme mit identischen gemessenen Werten. Danach auf DEV prüfen.

**Umgesetzt in DEV (10.12.2026):**
- Komponentenblock „Component: Segmented Control“ am Ende des letzten Style-Blocks, nur Tokens (`--seg-*`, neu `--seg-pad`, `--seg-gap`, `--seg-active-shadow`), ohne `!important`. Aktiv nutzt `--accent-fill` / `--on-accent` (E-06).
- Aus den alten Regeln die visuellen Eigenschaften entfernt: 33 Regeln ganz gelöscht, 8 auf Layout reduziert, 4 gemischte Regeln um die Tab-Selektoren gekürzt.
- Abweichung zum Vorschlag: Leisten mit 4 Tabs verteilen die Breite nach Textlänge (`display:flex`, `flex:1 1 auto`) statt in 4 gleiche Spalten. Sonst würden „Zu-/Absagen“ und „Anwesenheit“ bei 360px mit „…“ gekürzt.
- Gemessen (8 Leisten in ihrer echten Umgebung, hell und dunkel): überall Höhe 38, Radius 999, aktiv 600 / inaktiv 500, Schrift 14 bzw. 12 bei 4 Tabs; hell `#2563eb`/`#475569`, dunkel `#60a5fa`/`#cbd5e1`. Bei 340, 360 und 390px wird nichts abgeschnitten.
- Vorher/Nachher: `bilder/E-03_umsetzung_vorher-nachher_{hell,dunkel}.png`.

**Prüfkriterien:**
- [ ] Pro Theme genau **ein** Wert für Aktiv-Hintergrund, Radius, Höhe und Inaktiv-Textfarbe (im Mockup bestätigt: hell `#2563eb`/999/38/`#475569`, dunkel `#3b82f6`/999/38/`#cbd5e1`)
- [ ] Kein abgeschnittener Text bei 360px
- [ ] Auf DEV: Training-Detail, Spieltag-Detail, Kader, Spielerliste, Teams

---

## E-04 · Button-System: 4 Varianten, 2 Größen
**Status:** ✅ Umgesetzt (10.12.2026, auf DEV geprüft laut Deiner Rückmeldung). Entschieden am 05.12.2026. Abhängig von E-02 (Danger rot).

**Problem:** Text-Buttons mit gleichem Zweck sehen unterschiedlich aus:
- 8 Höhen (46 · 42 · 40 · 36 · 34 · 32 · 30 · 29) und 4 Schriftgewichte (400 · 600 · 750).
- Für die „betonte Nebenaktion“ gibt es drei Umsetzungen: `.jsonButton` (Rahmen, 46px, 400), `.backupVerifyChooseButton` (Rahmen, 42px, 600, im Dark ohne Rahmen) und `.dashboardEventEmpty button` (gefüllt, 36px, 12/750).
- `.primary` ist im Spieltag hellblau statt kräftig blau (Z. 5723).
- `.secondary` hat keinen eigenen Stil, nur `order:-1` (Z. 1942).
- `.reactivatePlayerButton` ist die einzige grüne Variante (Z. 310).

**Entscheidungen (05.12.2026):**

| Variante | Einsatz | Hell | Dunkel |
|---|---|---|---|
| **primary** | eine Hauptaktion je Ansicht/Dialog | `var(--accent)` `#2563eb`, Text weiß | `#3b82f6`, Text weiß |
| **neutral** (Default + `.secondary`) | Abbrechen, Zurück, Nebenaktionen | `#fff`, Rahmen `#cbd5e1`, Text `--text` | `var(--surface-2)`, Rahmen `--line` |
| **accent** (tonal, Variante **A**) ✔ | betonte Nebenaktion, Sammelaktionen | `#eff6ff`, Rahmen `#bfdbfe`, Text `#1d4ed8` | `#1e3a5f`, Rahmen `#315781`, Text `#bfdbfe` |
| **danger** | destruktiv | `#dc2626`, Text weiß | `#dc2626`, Text weiß |

| Größe | Höhe | Schrift | Padding | Einsatz |
|---|---|---|---|---|
| **lg** (Default) | 44px (`box-sizing:border-box`) | 16px | 0 16px | Formulare, Dialog-Fuß, eigenständige Aktionen |
| **md** | 40px | 14px | 0 12px | Aktionen innerhalb von Inhalten/Kacheln (Dashboard-Leerzustand, Spieltag-Sammelaktion) |

- Schriftgewicht für **alle** Buttons **600**. ✔
- Radius für alle Text-Buttons **10px**. Icon + Text mit `gap:6px`, zentriert.
- Akzent-Variante **A · hellblau gefüllt**. ✔
- `.reactivatePlayerButton` wird **primary** (blau), eine grüne Variante gibt es nicht. ✔
- Neue Tokens: `--btn-h-lg`, `--btn-h-md`, `--btn-r`, `--btn-fw`, `--btn-neutral-*`, `--btn-tonal-*`, `--btn-danger-bg`.

**Zuordnung heutiger Klassen → Variante:**

| Heute | Neu |
|---|---|
| `button.primary`, `.btn.primary` | primary · lg |
| `button` ohne Klasse, `button.secondary`, `.photoSheetCancel` | neutral · lg |
| `.jsonButton`, `.backupVerifyChooseButton` | accent · lg |
| `.dashboardEventEmpty button` | accent · md |
| `.matchdayDetail .matchdayActionRow button.primary`, `.matchdayBulkSelect button.primary` | accent · md (Klasse im Markup von `primary` auf die Akzent-Klasse ändern, da es keine Hauptaktion ist) |
| `button.danger`, `.btn.danger` | danger · lg |
| `.reactivatePlayerButton` (Z. 310, Markup Z. 3031) | primary · lg (Klasse im Markup auf `primary`, Regel Z. 310 löschen) |

**Umsetzungsschritte:**
1. E-02 einspielen (Voraussetzung).
2. Tokens `--btn-*` im `:root` und Dark-Block anlegen.
3. Komponentenblock `/* Component: Button */` mit Basis (`button, .btn`), Größe `md` (Klasse `.btn-md` oder Kontext-Selektoren) und Varianten. Werte aus `vorschlaege/E-04_buttons_variante-A_tonal.css`, **ohne** `body:not(#_)`, `#buttons` und `!important`.
4. Neue Klasse für die Akzent-Variante festlegen (Vorschlag: `.accent`) und an `.jsonButton`, `.backupVerifyChooseButton`, Dashboard-Leerzustand und Spieltag-Sammelaktionen im Markup setzen. Die Sonderklassen bleiben nur, wenn sie Layout tragen.
5. Visuelle Eigenschaften aus den alten Einzelregeln entfernen (u. a. Z. 14 ff. `.jsonButton`, `.backupVerifyChooseButton`, `.dashboardEventEmpty button` inkl. Dark-Varianten, Z. 310, Z. 5318 ff. und 5710 ff. Spieltag-Primary inkl. Dark).
6. Pixelvergleich: pro Theme und Variante genau ein Wertesatz. Danach auf DEV prüfen.

**Prüfkriterien:**
- [ ] Pro Theme je Variante genau ein Wertesatz für Hintergrund, Rahmen, Text, Radius 10, Gewicht 600 (im Mockup bestätigt)
- [ ] Alle lg-Buttons 44px, alle md-Buttons 40px hoch (im Mockup bestätigt)
- [ ] Auf DEV: Dialog-Fuß, Spielerkarte (inkl. inaktiver Spieler), Backup, Dashboard ohne Termine, Spieltag Anwesenheit/Einsatz

**Umgesetzt in DEV (10.12.2026, zusammen mit E-23):**
- Neuer Block `<style id="componentButton">` direkt nach den Tokens: Form und Größe für `primary`, `secondary`, `accent`, `danger`, `photoSheetCancel` (lg 44px/16px, `md` 40px/14px, Radius 10, Gewicht 600, Icon + Text mit 6px Abstand). Er steht bewusst vorne, damit kompakte Sonderfälle (Listen, Kacheln, Spieltag) ihre Größe behalten.
- Farben je Variante stehen am Ende des letzten Style-Blocks („Component: Button – Varianten“), nur Tokens, ohne `!important`.
- Neue Klasse `accent` für die betonte Nebenaktion: Backup-Knöpfe in „Daten“, „Datei auswählen“ (md), Dashboard-Leerzustand (md), Spieltag-Sammelaktionen (md, vorher `primary`).
- 28 Dialog-Knöpfe ohne Klasse („Abbrechen“, „Zurück“, „Schließen“, „Spielerkarte schließen“) haben jetzt `secondary`. Vorher war die Schrift dort schwarz statt `--text`.
- „Verschlüsseltes Backup erstellen“ und „Paket prüfen“ sind als Hauptaktion ihres Dialogs jetzt `primary`. „Wieder in den aktiven Kader aufnehmen“ ist `primary` statt grün.
- Entfernt: alte Regeln für `.jsonButton`, `.backupVerifyChooseButton`, `.dashboardEventEmpty button` (inkl. 6 Dunkel-Varianten), Spieltag-`primary` (inkl. Dunkel), `.reactivatePlayerButton`, `button.danger` mit `!important`.
- Gemessen (14 Dialoge, hell und dunkel): je Variante genau ein Wertesatz; alle lg-Knöpfe 44px, md 40px; vorher 46/48px und Gewicht 400.
- Noch offen (andere Runden): Knöpfe ohne Klasse in Menüs und Karten („Bearbeiten“, „Training absagen“, Positionen „Speichern/Löschen“), das „×“ im Backup-Dialog (E-07/E-08), Texte wie „JSON sichern“ (E-25).

**Bewusst ausgeklammert (eigene Runden):** Icon-Buttons (`iconAddButton`, `iconBack`, `iconMore`, `matchdayPlayerOptionsButton`), Auswahl-Kachel `choiceButton`, Kachel-Aktionen `trainingBulkAction` (48–64px), kompakte Buttons in Tabellen und Listen (30–36px), Reihenfolge im Dialog-Fuß.

---

**Nachtrag 11.12.2026 – Sammel-Knöpfe (auf DEV geprüft laut Deiner Rückmeldung; Spieltag-Ausnahme siehe unten, ebenfalls auf DEV geprüft laut Deiner Rückmeldung):** „Alle Zusagen als anwesend markieren“, „Teams bilden“ (Training und Spieltag) sowie „Neu berechnen“, „Empfehlung nominieren“, „Auswahl leeren“ (Spieltag) gehören in eine Kategorie und folgen jetzt einer Regel: Button **accent · md** (40 hoch, 14/600, r10, Symbol 20 links, 6px Abstand), volle Breite, einzeilig. Vorher drei eigene Regeln mit festen Farben (13px/40, 16px/48, 12px/58 mit Symbol über dem Text). Die drei Spieltag-Knöpfe stehen deshalb untereinander statt nebeneinander (nebeneinander passt „Empfehlung nominieren“ nicht einzeilig). Entfernt: 2 Dunkel-Regeln mit `!important` und festen Farben. Bild: `bilder/E-04_sammelknoepfe_vorher-nachher.png` (links vorher, Mitte nachher hell, rechts nachher dunkel).

*Ausnahme Spieltag (laut Deiner Rückmeldung 11.12.2026):* „Neu berechnen“, „Empfehlung nominieren“, „Auswahl leeren“ stehen wieder **nebeneinander** (3 Spalten). Gleiche Variante, Schrift (14/600) und Farbe wie die übrigen Sammel-Knöpfe, aber Symbol über dem Text und Text bis zwei Zeilen; dafür sind die Knöpfe höher (ca. 72 statt 40). Bewusste Abweichung von „Buttons einzeilig“. Geprüft bei 390 und 320px.

*Nachtrag 11.12.2026 (laut Deiner Rückmeldung zu den Abständen, auf DEV geprüft laut Deiner Rückmeldung):* Auch „Alle Spieler als anwesend markieren“ (Spieltag → Anwesenheit) und „Alle eingesetzt markieren“ (Spieltag → Einsatz) sind jetzt Sammel-Knöpfe nach derselben Regel (vorher 12/13px, bis 64 hoch, Symbol 18).

## E-05 · Chips & Badges: 5 Tönungen, eine Form
**Status:** ✅ Umgesetzt (10.12.2026, auf DEV geprüft laut Deiner Rückmeldung). Entschieden am 05.12.2026. Hängt mit E-03 (Aktiv-Optik) und E-04 (Info = Akzent-Werte) zusammen.

**Problem:**
- 14+ Klassen für Chips und Badges, Formen r6, r7 und 999 gemischt, Schriftgrößen 10–14px, Gewichte 400–750.
- **Gleiche Bedeutung, verschiedene Farben:** drei Rottöne (`#fee2e2/#991b1b`, `#ffe4e6/#9f1239`, `#fef2f2/#dc2626`), drei Gelb- bzw. Orangetöne, drei Blautöne.
- Ausgewählter Zustand uneinheitlich: Filter-Chips kräftig blau, Wochentag-Chip hellblau mit Rahmen.
- „Kader“ ist außerhalb der Kachel blau, in der Kachel grün. **Im Dark Mode ist es außerhalb der Kachel unlesbar** (heller Text auf hellblau).
- „Geplant“ ist gelb wie eine Warnung, Trainer „Nein“ rot wie ein Fehler.

**Entscheidungen (05.12.2026):**

*Zwei Rollen:*

| Rolle | Klassen heute | Form | Größe | Zustände |
|---|---|---|---|---|
| **Chip** (auswählbar) | `.playerFilterChip`, `.trainingFilterChip`, `.weekdayChip`, `.trainingTrainerChip` | Pille | 32px, 13px, inaktiv 500 / aktiv 600, Padding 0 12px | inaktiv: weiß/`surface-2` + Rahmen; aktiv: `var(--accent)` + weiß (wie E-03) |
| **Badge** (Status) | `.chip`, `.badge`, `.trainingStatus`, `.inactiveStatusChip`, `.dashboardRolePill`, `.matchdayNominationBadge`, `.matchdayStatusChip`, `.matchdaySuspension(Exception)Badge`, `.playerEventMarker` | **Pille** ✔ | 22px, 12px/600, Padding 0 8px, 1px Rand in der Tönung | Tönung siehe unten |
| **Tag klein** | `.positionBadge`, `.trainingPosition` | Pille | 20px, 11px/500 | neutral |

*Fünf Tönungen* (Hintergrund / Rand / Text):

| Ton | Hell | Dunkel | Kontrast H / D |
|---|---|---|---|
| neutral | `#f1f5f9` / `#e2e8f0` / `#475569` | `#263449` / `#475569` / `#cbd5e1` | 6,9 / 8,5 |
| info | `#eff6ff` / `#bfdbfe` / `#1d4ed8` | `#1e3a5f` / `#315781` / `#bfdbfe` | 6,2 / 8,1 |
| success | `#f0fdf4` / `#bbf7d0` / `#15803d` | `#123524` / `#166534` / `#86efac` | 4,8 / 9,6 |
| warning | `#fef3c7` / `#fde68a` / `#92400e` | `#422006` / `#a16207` / `#fde68a` | 6,4 / 11,7 |
| danger | `#fef2f2` / `#fecaca` / `#b91c1c` | `#451a1a` / `#7f1d1d` / `#fecaca` | 5,9 / 10,3 |

*Zuordnung:*

| Ton | Einsatz |
|---|---|
| neutral | Positionen, `.chip`, `.badge`, Ereignis-Zähler, **„Inaktiv“** ✔, **Trainer „Nein“** ✔ |
| info | Rollen-Pill, „Nominierung vorgemerkt“, Torwart-Badge, **Training „Geplant“** ✔ |
| success | „Kader“ (überall grün), Training „Durchgeführt“, Trainer „Ja“ |
| warning | „Sperrausgleich vorgemerkt“, „4 gelbe Karten“ |
| danger | „Gesperrt · Ausnahme möglich“, „Ausnahme erteilt“, „Gesperrt“, „Offene Sperre“, Training „Abgesagt“ |

- Neue Tokens: `--tone-{neutral|info|success|warning|danger}-{bg|border|fg}`, `--chip-bg`, `--chip-border`, `--chip-fg`.
- Orange als Farbe entfällt.

**Umsetzungsschritte:**
1. Tokens im `:root` und Dark-Block anlegen.
2. Komponentenblöcke `/* Component: Chip */` und `/* Component: Badge */` mit Ton-Modifikatoren (Vorschlag: Klassen `.tone-info`, `.tone-success`, `.tone-warning`, `.tone-danger`; neutral als Default). Werte aus `vorschlaege/E-05_chips-badges_vorschlag.css`, **ohne** `body:not(#_):not(#__)` und `!important`.
3. Im Markup die Ton-Klasse an die Status-Elemente setzen. Das ersetzt die heutigen Kontext-Selektoren wie `.playerListRow.matchdaySquadTile.isSuspended:not(.isNominated) .matchdayStatusChip`.
4. Alte visuelle Regeln entfernen. Betroffen sind u. a. Z. 24–26, 157–173 (inkl. totem `body.dark`), 206–213, 309, 345–346 und die Dark-Blöcke 506–695 / 1070–1259, außerdem 1593–1607, 1657–1696, 1754–1935, 5304, 5342–5489, 5580–5585, 5643–5726, 5850–6260 und 6446–6489. Die Badge-Regeln dazwischen sind betroffen, Layout-Regeln bleiben.
5. Pixelvergleich, dann DEV-Prüfung.

**Umgesetzt in DEV (10.12.2026):**
- Komponentenblöcke „Component: Chip“ und „Component: Badge“ am Ende des letzten Style-Blocks, nur Tokens, ohne `!important`.
- Abweichung zu Schritt 3: Die Tönung wird über die vorhandenen Zustandsklassen im Komponentenblock zugeordnet (`.trainingStatus.planned` → info, `.matchdayStatusChip.earlyReset` → warning usw.), nicht über neue `.tone-*`-Klassen im Markup. Das Ergebnis ist gleich, das Markup bleibt unverändert.
- Aus den alten Regeln die visuellen Eigenschaften entfernt: 98 Regeln ganz gelöscht, 16 auf Layout reduziert, 10 gemischte Regeln aufgeteilt.
- Gemessen (26 Fälle in ihrer echten Umgebung, hell und dunkel): Chips 32px/13px/Pille, aktiv `--accent-fill`; Badges 22px/12px/600/Pille mit 1px Rand im Ton; Tags 20px/11px/500. „Geplant“ jetzt info (blau), „Inaktiv“ und Trainer „Nein“ neutral, Wochentage aktiv wie Filter-Chips, „Kader“ überall grün und im Dunkelmodus lesbar.
- Nicht umgestellt: `.chip` (das ist eine Auswahl mit Checkbox, gehört zu E-18), `.trainingGoalkeeperBadge` (Icon-Marker), Level-Farben `.badge.strong/.medium/.weak/.outstanding` (bewusst ausgeklammert; sie haben jetzt aber dieselbe Form).
- Nebenbefund: Positions-Tags in der Team-Ansicht bekommen ihre Positionsfarbe direkt im Code (`style="background:…"`). Im Dunkelmodus steht darauf heller Text, schon vor dieser Änderung. Lösung später: Textfarbe passend zur Positionsfarbe berechnen.
- Vorher/Nachher: `bilder/E-05_umsetzung_vorher-nachher_{hell,dunkel}.png`.

**Prüfkriterien:**
- [ ] Pro Theme und Tönung genau ein Wertesatz (im Mockup bestätigt)
- [ ] Alle Badges 22px / 12px / 600 / Pille, alle Chips 32px / 13px / Pille (im Mockup bestätigt)
- [ ] „Kader“ im Dark Mode überall lesbar
- [ ] Auf DEV: Spieltag-Kacheln in allen Zuständen, Spielerliste „Ereignisse“, Training-Detail (Filter, Trainer), Trainingsserie (Wochentage), Trainingsübersicht (Status), Dashboard (Rollen), Spielerkarte inaktiv

**Bewusst ausgeklammert:** Level-Badges (`.badge.strong/.medium/.weak/.outstanding`, Lila für „herausragend“). Ob eine Leistungsstufe überhaupt mit Signalfarben (z. B. Rot für „schwach“) dargestellt werden soll, ist eine fachliche Frage und wird eigens entschieden. Ebenfalls ausgeklammert sind die Icon-Marker `.trainingEventChip`.

---

## E-06 · Kontrast: aktive Flächen im Dark Mode
**Status:** ✅ Umgesetzt (10.12.2026, auf DEV geprüft laut Deiner Rückmeldung). Entschieden am 06.12.2026. Ändert die Dark-Werte aus E-03, E-04 und E-05.

**Problem:** Im Dark Mode ist `--accent` `#3b82f6`. Weißer Text darauf erreicht nur **3,7:1**, nötig sind 4,5:1 (WCAG AA). Das betrifft Primär-Button, aktive Tabs und aktive Chips. Der Wert stammt aus dem heutigen Stand der App und nicht erst aus den Vorschlägen.

**Geprüfte Optionen (gerendert und berechnet):**

| Option | Text auf Fläche | Fläche zu Container `#1e293b` | Ergebnis |
|---|---|---|---|
| heute `#3b82f6` + weiß | 3,7:1 ✗ | 4,0:1 | – |
| 1 · `#2563eb` + weiß | 5,2:1 ✓ | 2,8:1 | verworfen |
| **2 · `#60a5fa` + dunkler Text `#0b1220`** | **7,4:1 ✓** | **5,8:1 ✓** | **gewählt** ✔ |

**Entscheidung (06.12.2026):** Option 2. Aktive und primäre Flächen im Dark Mode werden `#60a5fa` mit Text `#0b1220`. Im Hellmodus bleibt es bei `#2563eb` mit weißem Text.

**Neue Tokens:**

| Token | Hell | Dunkel | Verwendung |
|---|---|---|---|
| `--accent-fill` | `#2563eb` | `#60a5fa` | Flächen von Primär-Button, aktivem Tab, aktivem Chip |
| `--on-accent` | `#fff` | `#0b1220` | Text und Icons auf diesen Flächen |
| `--accent` | `#2563eb` | `#3b82f6` | bleibt für Text, Rahmen, Links, Icons auf neutralem Grund |

**Auswirkung auf frühere Entscheidungen:**
- **E-03 Tabs:** `--seg-active-bg: var(--accent-fill)`, `--seg-active-text: var(--on-accent)`.
- **E-04 Buttons:** primary = `var(--accent-fill)` / `var(--on-accent)`.
- **E-05 Chips:** aktive Chips = `var(--accent-fill)` / `var(--on-accent)`.
- Außerdem auf die Tokens umstellen: `.choiceButton .choiceCheck`, Serien-Schalter `.seriesSwitch input:checked + span`, `.appBottomNav button.active` (prüfen, nutzt heute teils `#1e3a5f`).

**Umgesetzt in DEV (10.12.2026):** 24 Regeln in `index.html` nutzen jetzt `var(--accent-fill)` / `var(--on-accent)` statt fester Blautöne (`#2563eb`, `#3b82f6`, `#3569e8`, `var(--primary)`) und Weiß: Primär-Button und „+“, alle aktiven Tab-Leisten (Aktiver Kader, Anwesenheit, Alle/Geplant/Vergangen, Termin-Segmente, Team-Tabs), aktive Filter-Chips, Häkchen der Positionsauswahl, Serien-Schalter, „Ereignis hinzufügen“, Häkchen der Ereignis-Auswahl. Gemessen im Browser: hell überall unverändert `#2563eb` + weiß; dunkel überall `#60a5fa` + `#0b1220`. Noch nicht umgestellt (gehört zu E-04/E-05): helle „tonal“-Knöpfe im Spieltag („Alle eingesetzt markieren“), Wochentage, Torwart-Badge, aktive Navigation (bleibt tonal).

**Umsetzung (Vorschlag):** `vorschlaege/E-06_dark-akzent_option2.css`. Bei der Umsetzung von E-03 bis E-05 die Tokens direkt verwenden, nicht als nachträgliche Überschreibung.

**Prüfkriterien:**
- [ ] Im Dark Mode alle aktiven/primären Flächen `rgb(96,165,250)` mit Text `rgb(11,18,32)` (im Mockup bestätigt)
- [ ] Hellmodus unverändert (`#2563eb` + weiß)
- [ ] Icons in Primär-Buttons übernehmen die dunkle Textfarbe
- [ ] Auf DEV: Speichern-Buttons, alle Tab-Leisten, Filter-Chips, Wochentage, Positionsauswahl, Serien-Schalter

---

## E-07 · Icon-Buttons: 3 Varianten, 2 Größen
**Status:** ✅ Umgesetzt (10.12.2026, auf DEV geprüft laut Deiner Rückmeldung). Entschieden am 06.12.2026. Nutzt `--accent-fill` / `--on-accent` aus E-06.

**Vorgezogen (10.12.2026, zusammen mit E-02):** Variante *overlay-danger* für das ✕ zum Foto-Löschen am Avatar (`.photoRemoveButton`) ist im Dunkelmodus jetzt ebenfalls rot mit weißem Ring (vorher grau, weil die allgemeine Dunkel-Regel für Knöpfe griff). Geprüft im Browser: hell und dunkel `rgb(220,38,38)`, Ring weiß 2px. Größe bleibt vorerst 30px; 28px kommt mit der übrigen E-07-Umsetzung. Auf DEV geprüft laut Deiner Rückmeldung (10.12.2026).

**Problem (im Browser gemessen):**

| Funktion | Heute | Abweichung |
|---|---|---|
| Zurück `.iconBack` (17×) | 38×38 bzw. 38×44, Icon 22 | im Dark Mode dunkelgraue Fläche (globale Dark-Button-Regel), im Hellmodus transparent; 4× ohne `aria-label` (Z. 3100, 3113, 3178, 3191) |
| Optionen ⋮ | 3 Umsetzungen: `.iconMore` (38px, **blau**), `.matchdayPlayerOptionsButton` (32px, Radius **0**, grau, zweimal widersprüchlich definiert: Z. 216 und Z. 1806), `.iconAddButton` mit Inline-Style (40px, Rahmen, Textfarbe) | Farbe, Größe, Form uneinheitlich; Inline-Styles in Z. 2032, 3964, 4785 |
| Hinzufügen `.primary.iconAddButton` | 40px, blau | zeigt das Zeichen **„+“ als Text** statt Icon `add`; Klasse zweimal definiert (42px/r11 Z. 205, 40px/r10 `!important` Z. 340) |
| Dialog schließen `.iconButton` | **75×47px** Rahmen-Button | wirkt wie ein normaler Button |
| Suchfeld leeren `.playerSearchClear` | 30×32, rund, Icon 18 | – |
| Foto entfernen `.photoRemoveButton` | 30px, rot, rund | **Fehler: im Dark Mode grau statt rot** (globale Dark-Button-Regel überschreibt) |

**Entscheidungen (06.12.2026):**

| Variante | Einsatz | Optik |
|---|---|---|
| **ghost** (Standard) | Zurück, Optionen ⋮, Schließen ✕, Suchfeld leeren | transparent, kein Rahmen, Icon `--icbtn-fg` (hell `#475569`, dunkel `#cbd5e1`) ✔; gedrückt/Hover Fläche `--icbtn-hover` (hell `#f1f5f9`, dunkel `#263449`) |
| **filled** | Hinzufügen (Primäraktion als Icon) | `--accent-fill` / `--on-accent` (E-06) |
| **overlay-danger** | Entfernen auf Foto/Wappen | bewusste Ausnahme: rund, 28px, `#dc2626`, weißer 2px-Ring, Icon 18; in **beiden** Themes rot |

| Größe | Fläche | Icon | Einsatz |
|---|---|---|---|
| **md** | 40×40 | 24px | Kopfzeilen, Listenzeilen, Dialogkopf ✔ |
| **sm** | 32×32 | 20px | in Eingabefeldern und Kacheln ✔ |

- Form: **abgerundet, Radius 10px** wie die Text-Buttons (E-04) ✔. Ausnahme ist nur der runde Overlay-Button auf Fotos.
- ⋮ einheitlich **grau** und nirgends mehr blau ✔.
- Icons ausschließlich als Material Symbols. Das „+“-Textzeichen wird durch `add` ersetzt.

**Zuordnung:**

| Heute | Neu |
|---|---|
| `.iconBack` | ghost · md |
| `.iconMore` (Training-, Spieltagskopf) | ghost · md |
| `.iconAddButton` + Inline-Style als ⋮ (Z. 2032, 3964, 4785) | ghost · md, **Inline-Styles entfernen**, Klasse `.iconMore` statt `.iconAddButton` |
| `.matchdayPlayerOptionsButton` (Kachel) | ghost · sm |
| `.iconButton` (Dialog ✕, Z. 3419, 3428) | ghost · md |
| `.playerSearchClear` | ghost · sm |
| `.primary.iconAddButton` („+“) | filled · md, Inhalt `materialIcon('add')` |
| `.photoRemoveButton` | overlay-danger |

**Umsetzungsschritte:**
1. Tokens `--icbtn-fg`, `--icbtn-hover`, `--icbtn-r: 10px` anlegen. `--accent-fill` / `--on-accent` kommen aus E-06.
2. Komponentenblock `/* Component: Icon Button */` mit einer Basisklasse (Vorschlag: `.iconBtn` + Modifikatoren `.sm`, `.filled`, `.overlayDanger`). Die globale Dark-Regel `html[data-theme="dark"] button {background: surface-2}` darf Icon-Buttons nicht mehr erfassen.
3. Markup anpassen: Klassen setzen, die 3 Inline-Styles entfernen, „+“ durch das Icon ersetzen, die 4 fehlenden `aria-label` ergänzen.
4. Alte Regeln entfernen: Z. 88, 153, 205/206, 216, 322/323, 340, 1806–1812 sowie die zugehörigen Dark-Regeln.
5. Pixelvergleich, dann DEV-Prüfung.

**Umgesetzt in DEV (10.12.2026):**
- Komponentenblock „Component: Icon Button“ am Ende des letzten Style-Blocks, nur Tokens (neu `--overlay-shadow`), ohne `!important`. Abweichung zu Schritt 2: keine neue Basisklasse `.iconBtn`; der Block greift auf die vorhandenen Klassen (`.iconBack`, `.iconMore`, `.iconAddButton`, `.iconButton`, `.playerSearchClear`, `.matchdayPlayerOptionsButton`, `.photoRemoveButton`). Die globale Dunkel-Regel für Knöpfe erfasst sie nicht mehr.
- Markup: „+“ in den 5 Hinzufügen-Knöpfen ist jetzt das Icon `add`; die 3 Optionen-Knöpfe mit Inline-Style sind jetzt `.iconMore` ohne Inline-Style; 4 Zurück-Pfeile haben ein `aria-label`.
- Alte Regeln: 4 gelöscht, 7 auf Layout reduziert (Position bleibt).
- Gemessen (8 Fälle, hell und dunkel): ghost transparent, Icon hell `#475569` / dunkel `#cbd5e1`; md 40×40 / Icon 24, sm 32×32 / Icon 20, Radius 10; Hinzufügen gefüllt `--accent-fill`; Foto-✕ 28px rund, rot, weißer Ring, in beiden Themes. Gedrückt/geöffnet: Fläche `--icbtn-hover`.
- Nicht umgestellt: das Textzeichen „×“ im Backup-Dialog (kommt mit E-08/E-20).
- Vorher/Nachher: `bilder/E-07_umsetzung_vorher-nachher_{hell,dunkel}.png`.

**Prüfkriterien:**
- [ ] Alle Icon-Buttons md 40×40 / Icon 24 bzw. sm 32×32 / Icon 20, Radius 10 (im Mockup bestätigt)
- [ ] Ghost in beiden Themes transparent, Icon grau (im Mockup bestätigt)
- [ ] Foto-Entfernen im Dark Mode rot (im Mockup bestätigt)
- [ ] Gedrückt-Zustand sichtbar (`:active`/`:hover` Fläche)
- [ ] Alle Icon-Buttons haben ein `aria-label`
- [ ] Auf DEV: Training-/Spieltag-Detail, Spielerkarte (inkl. Unterseiten), Mitglieder (Team und Verein), Admin-Mannschaft, Ereignis-Dialog, Suche, Foto bearbeiten

**Änderung (11.12.2026, laut Deiner Rückmeldung):** Alle Icon-Knöpfe sind jetzt **rund** (`--icbtn-r: var(--radius-pill)`), auch die ohne Fläche, damit es einheitlich bleibt, falls sie später eine Fläche bekommen. Der Plus-Knopf „Ereignis hinzufügen“ im Training ist jetzt Größe sm: 32px mit Icon 20 (vorher 36px, Icon 18; ein Zwischenstand mit 40px war laut Deiner Rückmeldung zu groß).

**Nachtrag 16.12.2026 (aus E22 P6, Commit 69b7ad0, auf dem iPhone in DEV geprüft):** Auf dem iPhone blieb `:hover` nach dem Antippen hängen (grauer Kreis hinter Glocke, Zurück-Pfeilen usw.). Die Hover-Fläche `--icbtn-hover` gilt deshalb nur noch in `@media (hover:hover)`, also mit Maus. `:active` und `[aria-expanded="true"]` bleiben wie bisher. Farben und Tokens unverändert. Noch nicht angepasst: `.iconAddButton:hover` (Helligkeit) und `.matchdayOptionsMenu button:hover`.

**Bewusst ausgeklammert:** Ereignis-Aktionen im Training (`.trainingEventAction` gelb/rot/Stern/+) bilden eine eigene Gruppe von Kategorie-Buttons. Bottom-Navigation ebenfalls separat.

---

## E-08 · Dialoge: Kopf, Fuß, Bestätigungen
**Status:** ✅ In DEV, auf DEV geprüft am 11.12.2026 laut Deiner Rückmeldung („Passt“). Entschieden am 06.12.2026, **überarbeitet am 06.12.2026** (✕ und „Abbrechen“ nicht mehr doppelt, sondern nach Dialogtyp).

**Umgesetzt in DEV (11.12.2026):**
- Alle 14× `confirm()` und 1× `prompt()` sind durch `await confirmDialog({title, text, confirmLabel, danger, reasonField})` ersetzt (`grep` = 0). Titel wie in der Tabelle unten; „Training absagen?“ hat das optionale Feld „Grund (optional)“. Bestätigungen: kein ✕, Fuß `[Abbrechen | Aktion]`, Esc und Tippen außerhalb brechen ab, Fokus auf „Abbrechen“, `role="alertdialog"`. Der Bestätigungs-Dialog liegt über einem offenen Dialog (z. B. über der Spielerkarte).
- Formular- und Auswahldialoge: ✕ oben rechts (E-07 ghost), alle „Abbrechen“/„Schließen“/„Spielerkarte schließen“-Buttons entfernt. Titel 18px/700. Fuß: Hauptaktion volle Breite; ein zusätzlicher `danger`-Button steht in eigener Zeile darunter.
- Backup-Dialog: Textzeichen „×“ in eigener Zeile und `.modalHeader` ersetzt durch Kopf mit ✕; `order:-1` und die 40/60-Regeln für Vormerkung/Ausnahme entfernt; „Einladung senden“ ohne Inline-Style.
- Esc schließt jeden Dialog; `role="dialog"`, `aria-modal`, `aria-labelledby` auf den Titel.

*Abweichungen vom Plan:*
- Statt `dialogHead()`/`dialogFoot()` in jedem Dialog ergänzt eine Hilfsfunktion `enhanceDialog()` beim Öffnen den Kopf (✕, Rollen, Titel-Verweis). Damit bekommt auch jeder künftige Dialog automatisch ein ✕.
- Der Wiederherstellungs-Ablauf (`.rrView`) ist ausgenommen; er kommt mit E-20.
- Die Spielerkarte behält „Bearbeiten“ und den roten Knopf „Aus aktivem Kader entfernen“ (Aktionen, kein Schließen).
- „Zurück“-Knöpfe, die auf eine andere Ansicht führen, bleiben.
- Fokus beim Öffnen von Formularen bleibt wie bisher (nicht auf das erste Feld gesetzt), damit sich auf dem Handy nicht ungefragt die Tastatur öffnet. Nutzt E-04 (Buttons), E-06 (Akzent) und E-07 (Icon-Buttons).

**Problem (Inventur von ~27 `openModal`-Aufrufen, gerendert):**
- **5 Kopf-Muster:** nur `<h2>` (24px), `.detailHeader` + `<h2>`, `.modalHeader` + `<h2>` + Textzeichen „×“ als 41×46-Rahmen-Button (im Backup-Dialog in eigener Zeile), `.trainingEventDialogHeader` mit ✕-Icon-Button (75×47), `.detailHeader` mit Zurück-Pfeil für Unterseiten.
- **Schließen-Möglichkeit uneinheitlich:** Mal gibt es ein ✕, meist nur einen Text-Button. Dessen Beschriftung lautet „Abbrechen“, „Zurück“, „Schließen“ oder „Spielerkarte schließen“.
- **Button-Reihenfolge im Fuß:** meist `[Primär | Abbrechen]`; umgekehrt in Ausnahme/Vormerkung (Z. 2150, 2174); im Backup stehen beide Buttons untereinander und „Abbrechen“ wird per `order:-1` nach oben geholt, der Hauptbutton ist dort nicht `.primary`; Einladen-Dialoge mit gestapelten Vollbreiten-Buttons per Inline-Style.
- Inline-`margin-top` 12/14/16px an Toolbars. Sie sind wirkungslos, weil `.toolbar{margin-top:14px!important}` sie überschreibt.
- **15× `confirm()` + 1× `prompt()`:** Browser-Dialoge ohne Dark Mode und App-Schrift, mit „OK“ statt einer sprechenden Aktion und Absender-Zeile „dev.kadassist.de meldet:“.

**Entscheidungen (06.12.2026):**

*Aufbau eines Dialogs:*

| Bereich | Festlegung |
|---|---|
| Container | bleibt `.modal` + `.modalbox` (Bottom Sheet, Radius 18 oben) |
| **Kopf** | Titel `h2` **18px/700** + optional Untertitel 13px `--muted`. ✕ oben rechts (E-07 ghost md, `aria-label="Schließen"`) **je nach Dialogtyp** (siehe unten). Unterseiten in einem Dialog zusätzlich mit Zurück-Pfeil links. |
| Inhalt | Abstände nach Kopf 12px, vor Fuß 16px |
| **Fuß** | Buttons Höhe 44, Padding 0 12px, Radius 10. Ein Button: volle Breite. Zwei Buttons: **`[Abbrechen | Aktion]`**, Aktion rechts ✔, beide gleich breit (`flex:1`); destruktiv: rechter Button `danger` (rot) |
| Beschriftung | Primär-Button nennt die Aktion („Speichern“, „Löschen“, „Absagen“), nie „OK“. „Abbrechen“ gibt es nur noch in Bestätigungen. |
| ✕ / Tippen außerhalb / Abbrechen | schließen ohne zu speichern |

*Regel nach Dialogtyp (Überarbeitung 06.12.2026):* Jeder Dialog hat **genau einen** Weg zum Schließen ohne Aktion. ✕ und „Abbrechen“ erscheinen nie gleichzeitig. Siehe `bilder/E-08_3_x_oder_abbrechen.png`.

| Dialogtyp | Beispiele | ✕ oben | Fuß |
|---|---|---|---|
| **Formular / Aktion** | Spieler bearbeiten, Training anlegen, Ausnahme/Vormerkung, Einladen, Backup | ✔ | nur Hauptaktion, volle Breite („Speichern“, „Anlegen“) |
| **Auswahl / Info** | Position wählen, Spielerkarte, Detailansichten | ✔ | kein Fuß (Auswahl schließt den Dialog direkt) |
| **Bestätigung** (`confirmDialog`) | Löschen, Absagen, Entfernen, Wiederherstellen | ✘ | `[Abbrechen | Aktion]`, Aktion ggf. `danger` |

Begründung: Bei Formularen ist ✕ oben auch bei langen Inhalten ohne Scrollen erreichbar; ein zusätzliches „Abbrechen“ wäre doppelt. Bei Bestätigungen ist die bewusste Wahl zwischen zwei gleich großen Buttons wichtiger, ein ✕ wäre ein dritter, unklarer Ausweg.

*Bestätigungen:* **Alle `confirm()`/`prompt()` werden durch einen eigenen Bestätigungs-Dialog ersetzt** ✔ (Funktion z. B. `confirmDialog({title, text, confirmLabel, danger, reasonField})` → Promise<boolean|string>).

| Zeile | Heute | Neuer Titel | Primär-Button |
|---|---|---|---|
| 2779 | „… aus dem aktiven Kader entfernen? …“ | Aus dem Kader entfernen? | Entfernen (danger) |
| 2780 | „… wieder in den aktiven Kader aufnehmen? …“ | Wieder aufnehmen? | Aufnehmen |
| 3302 | „Folgende individuell geänderte … werden gelöscht“ | Termine werden gelöscht | Fortfahren (danger) |
| 3302 | „… zukünftige Termine … gelöscht. Fortfahren?“ | Termine werden gelöscht | Fortfahren (danger) |
| 3303 | „… alle Termine dieser Serie NACH … löschen?“ | Folgetermine löschen? | Löschen (danger) |
| 3304 | „Training wirklich absagen? …“ + `prompt` Absagegrund | Training absagen? (mit optionalem Textfeld „Grund“) | Absagen (danger) |
| 3307 | „Training wirklich löschen?“ | Training löschen? | Löschen (danger) |
| 3722 | „Spieltag wirklich absagen? …“ | Spieltag absagen? | Absagen (danger) |
| 3723 | „Spieltag wirklich löschen?“ | Spieltag löschen? | Löschen (danger) |
| 3998 | „… vollständig aus der Mannschaft entfernen? …“ | Aus der Mannschaft entfernen? | Entfernen (danger) |
| 4016 | „Position … wirklich löschen?“ | Position löschen? | Löschen (danger) |
| 4101 | „Backup … erstellen? …“ | Backup erstellen? | Erstellen |
| 4784 | „Soll die Mannschaft … deaktiviert werden? …“ | Mannschaft deaktivieren? | Deaktivieren (danger) |
| 5001 | „Soll … aus dem Verein entfernt werden? …“ | Aus dem Verein entfernen? | Entfernen (danger) |

Die bisherigen Erklärtexte bleiben als Fließtext im Dialog erhalten. Bei Löschungen sollte der Text konkret sagen, was verloren geht (z. B. Datum des Trainings).

**Umsetzungsschritte:**
1. Hilfsfunktionen `dialogHead(title, subtitle, {back, close})`, `dialogFoot(buttons)` und `confirmDialog(...)` anlegen (`confirmDialog` ohne ✕, mit `[Abbrechen | Aktion]`); CSS aus `vorschlaege/E-08_dialog_vorschlag.css` übernehmen (Klassen `dlgHead`, `dlgTitle`, `dlgIcon`, `dlgFoot`).
2. Alle `openModal`-Inhalte nach Dialogtyp auf Kopf/Fuß umstellen; bestehende „Abbrechen“/„Schließen“-Buttons in Formular- und Auswahldialogen entfallen zugunsten des ✕. Dabei `.modalHeader`, das Textzeichen „×“, `.secondary{order:-1}` (Z. 1942), gestapelte Inline-Buttons und Inline-`margin-top` entfernen.
3. Die 16 `confirm`/`prompt`-Aufrufe durch `await confirmDialog(...)` ersetzen. Die aufrufenden Funktionen sind dafür bereits `async` oder müssen es werden.
4. Tastatur/Barrierefreiheit: `role="dialog"` (Bestätigung: `role="alertdialog"`), `aria-modal`, `aria-labelledby` auf den Titel, Esc schließt, Fokus auf das erste Eingabefeld bzw. in Bestätigungen auf „Abbrechen“.
5. Danach auf DEV alle Dialoge durchklicken.

**Prüfkriterien:**
- [ ] Jeder Dialog hat Titel 18px
- [ ] Formular-/Auswahldialoge: ✕ oben rechts, kein „Abbrechen“/„Schließen“-Button; Formulare mit einem Vollbreiten-Hauptbutton
- [ ] Bestätigungen: kein ✕, Fuß `[Abbrechen | Aktion]`, gleich breit, 44px
- [ ] Nirgends ✕ und „Abbrechen“ gleichzeitig
- [ ] Keine `confirm(`/`prompt(` mehr im Code (`grep` = 0)
- [ ] Bestätigungen und Absagegrund funktionieren in Hell und Dunkel
- [ ] Esc und Tippen außerhalb schließen; Fokus landet sinnvoll

**Bewusst ausgeklammert:** Foto-Sheet (`#photoSheet`, Action-Sheet mit Liste) und die vollflächigen Unterseiten der Spielerkarte (Statistik, Notizen, Ereignisse) behalten vorerst ihr Navigationsmuster mit Zurück-Pfeil. Sie bekommen nur zusätzlich das ✕ (gelten als Auswahl/Info-Typ).


**Nachtrag (12.12.2026, laut Deiner Rückmeldung):** „Neuen Verein anlegen“ und „Neue Mannschaft anlegen“ hatten noch ✕ und „Abbrechen“, „Mitglied einladen“ einen halb breiten Knopf. Korrigiert nach der Regel oben: nur ✕, Hauptaktion volle Breite. Details in `PRUEFUNG_APP_2026-12-11.md`.
---

## E-09 · Karten & Kacheln: 2 Ebenen, ein Radius-Paar
**Status:** ✅ Umgesetzt (11.12.2026, auf DEV geprüft laut Deiner Rückmeldung). Entschieden am 06.12.2026. Nutzt E-05 (Töne) und E-07 (Icon-Farbe).

**Problem (17 Container-Typen, gerendert bei 390px, hell und dunkel):**
- **Karte in Karte:** Spieler-, Trainings- und Spieltage-Seite packen die ganze Liste in `.card.trainingPageCard`. Jedes Listenelement ist selbst eine Karte, dadurch entstehen doppelte Ränder und weniger Breite.
- **5 Radien für dieselbe Rolle:** 14 (`.card`, `.trainingNextCard`, `.trainingCompactCard`, `.playerListRow`, `.matchdaySquadTile`, `.dashboardEventEmpty`, `.matchdayTeam`), 15 (`.playerCardTile`), 13 (`.playerCardSection`), 12 (`.trainingResponseCard`, `.trainingSummary`, `.trainingTeamAttendanceSummary`, `.trainingTeamPanel`, `.trainingEventStat`, `.backupVerifyStatus`), 10 (`.notice`).
- **Innenabstände 8–14px**, teils krumm (`10px 10px 9px`, `13px 12px`, `9px 10px`, `8px 3px`). Listenkarten reservieren rechts 34–38px für den Pfeil.
- **Schatten** nur bei `.card`, `.playerListRow`, `.matchdayTeam` (`0 1px 2px #00000008`, praktisch unsichtbar).
- **Innere Boxen:** hell weiß auf weiß mit Rand; dunkel mal eigene Fläche, mal nicht, verteilt auf 3 Dunkeltöne (`#111827`, `#111c2e`, `#1e293b`).
- **Pfeile:** Trainingskarten nutzen das Textzeichen „›“ in Blau, Spielerliste und Spielerkarte das Icon `chevron_right` in Grau.
- **Hinweis-Boxen doppelt:** `.notice` (r10, Rand `#bfdbfe`) und `.backupVerifyStatus` (r12, kräftiger Rand `#355da8`).
- 🐞 **Dark Mode:** In „Nächstes Training“ (`.trainingResponseCounts`) und bei „x/18 Zusagen“ (`b.yesText`) fehlen Grün/Rot. Ursache: `html[data-theme="dark"] strong, … b {color:var(--text)}` (Z. 1048 f., analog System-Block ab Z. 477) schlägt `.yesText`/`.noText`. Für `.trainingSummary` wurde das bisher nur punktuell repariert (Z. 1240, 5966).

**Entscheidungen (06.12.2026):**

| Rolle | Klassen | Festlegung |
|---|---|---|
| **Ebene 1 · Karte** | `.card`, `.matchdayTeam`, `.trainingNextCard`, `.trainingCompactCard`, `.playerListRow`, `.matchdaySquadTile`, `.dashboardEventEmpty`, `.playerCardTile`, `.playerCardSection` | `--card-r:14px`, Innenabstand `--card-pad:12px` (antippbar: rechts 36px für den Pfeil), Rand 1px `--line`, Fläche `--card`, **kein Schatten** |
| Hervorgehoben | `.trainingNextCard` | Ebene 1 mit `--tone-info-bg`/`--tone-info-border` (E-05) |
| „Geplant“-Chip in der hervorgehobenen Karte | `.trainingNextCard .trainingStatus.planned` | **entfällt** ✔ (Ergänzung 06.12.2026). Der blaue Chip war auf der blauen Tönung kaum erkennbar und ist dort fest im Code, zeigt also immer „Geplant“. In Listenkarten bleibt der Chip. Siehe `bilder/E-09_5_geplant-chip_optionen.png`. |
| Spielerkarten-Kacheln | `.playerCardTile.training/.matchday/.events` | **Tönung bleibt** ✔ (`--tile-bg`/`--tile-border`), nur Radius 15→14 und Innenabstand 12 |
| **Ebene 2 · Box in Karte** | `.trainingResponseCard`, `.trainingSummary`, `.trainingTeamAttendanceSummary`, `.trainingTeamPanel`, `.trainingEventStat` | **Variante A, gefüllt** ✔: `--box-r:10px`, `--box-pad:10px`, Fläche `--box-bg` (hell `#f8fafc`, dunkel `#1e293b`), **kein Rand**. In einer hervorgehobenen Karte ist die Box `--card` (weiß/`#111827`). |
| **Seitencontainer** | `.card.trainingPageCard` | **Rahmen entfällt** ✔: keine Fläche, kein Rand, kein Innenabstand. Die Karten liegen direkt auf `--bg`. |
| **Hinweis** | `.notice`, `.backupVerifyStatus` | eine Komponente: r10, Innenabstand 10/12, Ton-Tokens aus E-05 (Standard `info`; Erfolg/Fehler über `success`/`danger`) |
| **Pfeil** | `.trainingCardArrow`, `.playerListChevron`, `.playerCardTileArrow`, `.playerCardNotesArrow` | überall Icon `chevron_right` in `--chev` (hell `#94a3b8`, dunkel `#64748b`); das Textzeichen „›“ wird ersetzt |
| **Zahlenfarben** | `.yesText`, `.noText` | `--yes`/`--no` (hell `#15803d`/`#dc2626`, dunkel `#4ade80`/`#f87171`). Sie gelten auch auf `strong`/`b` im Dark Mode. |

Radius-Logik: Karten haben 14, alles Innere (Boxen, Buttons nach E-04, Icon-Buttons nach E-07, Hinweise) hat 10. Dialoge behalten 18 (E-08).

**Umsetzungsschritte:**
1. Tokens `--card-r`, `--card-pad`, `--box-r`, `--box-pad`, `--box-bg`, `--chev`, `--yes`, `--no` in `:root` und im Dark-Block anlegen.
2. Ebene-1- und Ebene-2-Klassen auf die Tokens umstellen; alle Dark-Overrides für deren `background` entfernen (Z. 506, 732, 785, 881, 936, 1070, 1296, 1349, 1500, 5740, 5783, 5951, 5994, 6286, 6433 u. a.).
3. `.trainingPageCard` ohne Rahmen; prüfen, dass Kopfzeile und Segmented Control (E-03) mit dem Seitenrand fluchten.
4. „›“ in `renderNextTrainingCard`, `renderCompactTrainingCard`, `renderPastTrainingCard` und der Spieltagskarte (Z. 3594–3596, 3800) durch `materialIcon('chevron_right')` ersetzen; `padding-right` 34/38 auf 36 vereinheitlichen.
5. In `renderNextTrainingCard` (Z. 3594) und der Nächstes-Spieltag-Karte (Z. 3800) das fest eingebaute `<span class="trainingStatus planned">Geplant</span>` entfernen.
6. `.backupVerifyStatus` auf die Hinweis-Komponente umstellen (Zustände über Ton-Klassen).
7. Dark-Regel für `strong`/`b` so ändern, dass Elemente mit Farbklasse ausgenommen sind (z. B. `strong:not([class*="Text"])`), oder `.yesText`/`.noText` über Tokens mit höherer Spezifität setzen; Einzelreparaturen Z. 1240/5966 entfernen.
8. Schatten-Deklarationen an `.card` (Z. 22, 59), `.playerListRow` (Z. 160), `.matchdayTeam` entfernen.

**Umgesetzt in DEV (11.12.2026, zusammen mit E-26):**
- Komponentenblock „Card“ am Ende des letzten Style-Blocks, nur Tokens, ohne `!important`. Die Grundregeln stehen in `:where()`, damit Zustandsklassen (z. B. empfohlene Spieler, Sperre) weiter gewinnen.
- Seitencontainer `.card.trainingPageCard` ohne Rahmen, Fläche und Innenabstand. Die Karten liegen direkt auf dem Hintergrund; Inhalte in den Listen sind dadurch 18px breiter (mehr Platz für Namen).
- Ebene 1 (Karten): r14, Innenabstand 12, Rand `--line`, kein Schatten; „Nächstes Training“/„Nächster Spieltag“ in `info`-Tönung. Spielerkarten-Kacheln behalten ihre Tönung (r14, Innenabstand 12).
- Ebene 2 (Boxen in Karten): gefüllt `--box-bg`, r10, ohne Rand. **Abweichung:** In der Detailansicht (Training, Spieltag) liegen Zusammenfassung, Team-Bereich und Ereignis-Zahlen nicht in einer Karte, sondern direkt auf dem Hintergrund. Dort sind sie Ebene 1 (Karte), sonst wären sie kaum zu sehen.
- Pfeile: die 8 Textzeichen „›“ sind jetzt das Icon `chevron_right` in `--chev`.
- „Geplant“-Chip in den hervorgehobenen Karten entfernt (Training und Spieltag).
- Zahlen in Grün/Rot (`strong`/`b` mit `.yesText`/`.noText`) jetzt auch im Dunkelmodus farbig.
- Alte Regeln: 29 gestrippt, 21 gelöscht, 7 aufgeteilt (u. a. doppelte Dunkel-Blöcke mit `!important`).
- Geprüft: Spieler, Trainings, Spieltage, Startseite, Trainings-Detail (4 Tabs), Spieltag-Detail, Spielerkarte, hell und dunkel; 0 Seitenfehler; keine neuen Farbwerte.
- Vorher/Nachher: `bilder/E-09_umsetzung_vorher-nachher_{hell,dunkel}.png`.

**Prüfkriterien:**
- [ ] Alle Karten r14, alle Boxen und Hinweise r10 (Messskript: keine 12/13/15 mehr)
- [ ] Keine Karte liegt in einer Karte gleicher Ebene
- [ ] Innere Boxen hell und dunkel als Fläche ohne Rand erkennbar
- [ ] Zusagen grün und Absagen rot im hellen und dunklen Modus, auch in „Nächstes Training“ und „x/18 Zusagen“
- [ ] Nur noch ein Pfeil-Stil (Icon, grau)
- [ ] Kein `box-shadow` an Karten
- [ ] Karten „Nächstes Training“ und „Nächster Spieltag“ ohne „Geplant“-Chip

**Verworfen:** Variante B (Box umrandet, Fläche wie Karte) → `vorschlaege/E-09_karten_B_box-umrandet_VERWORFEN.css`. Für den „Geplant“-Chip verworfen: Chip auf Kartenfläche, Karte neutral mit Streifen links, Chip gefüllt.

---

## E-10 · Formularfelder: 2 Größen, immer 16px, ein Fokus
**Status:** ✅ Umgesetzt (11.12.2026, auf DEV geprüft laut Deiner Rückmeldung). Entschieden am 06.12.2026. Nutzt E-04 (Höhe 44), E-05 (Töne) und E-06 (Akzent dunkel).

**Problem (17 Feldtypen, gerendert bei 390px, hell und dunkel):**
- 🐞 **`input[type=time]` ungestaltet:** Die Grundregel (Z. 24) listet `text, date, email, password, number` und `select`, aber nicht `time`. „Startzeit“ (Training anlegen/bearbeiten, Spieltag) ist 28px hoch, eckig und hat einen grauen 2px-Browserrand. Im Dark Mode setzt Z. 1669 nur die Farben.
- 📱 **iOS-Auto-Zoom:** Felder unter 16px lassen Safari beim Antippen hineinzoomen. Betroffen sind `.trainingDateCompact` und `.seriesDateRow input` (14px, Z. 341/430/439), `.trainingGoalkeeperRow select` (13px, Z. 402), `.trainingStatusSelect` (12px, Z. 207), `.trainingTeamMoveSelect` (11–12px, Z. 408/412) und `.playerSortWrap select` (11–12px). Der Viewport erlaubt Zoom (`minimum-scale=1`, kein `maximum-scale`).
- `.trainingTeamMoveSelect` hat `max-width:92px` und schneidet „→ Team 2“ zu „→ Tea“ ab.
- **6 Höhen** (36/38/40/42/44/46px), **3 Radien** (9/10/11px), **2 Randfarben** (`#cbd5e1` an Feldern, `--line` an Such-/Sortierfeld).
- **Dark-Fläche uneinheitlich:** `#111c2d` für text/date/select/textarea im Dialog, `#0f172a` für email/number (fehlen in der Dark-Liste Z. 1667 ff.).
- **Kein gestalteter Fokus:** Im hellen Modus erscheint die Browser-Outline (dick, schwarz), im dunklen Modus `outline-color:#60a5fa`. Es gibt nur vereinzelte eigene `:focus-visible`-Regeln an Kacheln.
- **Label = Wert:** Beschriftung und Eingabe sind beide 16px/400, ohne Hierarchie.

**Entscheidungen (06.12.2026):**

| Element | Festlegung |
|---|---|
| **Feld md** (alle `input` text/email/password/number/date/time/search, `select`, `textarea` in Formularen) | Höhe `--field-h:44px` (wie Button lg, E-04), Radius `--field-r:10px`, Innenabstand 0 12px, **Schrift 16px/400**, Rand 1px `--field-border` (hell `#cbd5e1`, dunkel `#475569`), Fläche `--field-bg` (hell `#fff`, dunkel `#111c2d`), **volle Breite** ✔, auch für Datum und Startzeit |
| textarea | wie md, `min-height:88px`, Innenabstand 10px 12px, vertikal vergrößerbar |
| select | `appearance:none` + einheitlicher Pfeil (SVG, `#64748b`), rechts 36px Platz |
| **Label** | **14px/600** ✔ in `--text`, über dem Feld; 6px zum Feld, 12px zum vorigen Feld. Pflichtfelder weiter mit „*“ im Label |
| **Fokus** | Rand `--field-focus` (hell `#2563eb`, dunkel `#60a5fa`) + Ring `0 0 0 3px` (hell `rgba(37,99,235,.22)`, dunkel `rgba(96,165,250,.35)`); keine Browser-Outline |
| Such-/Sortierfeld | `.playerSearchWrap`, `.playerSortWrap`, `.trainingPlayerSortWrap` = Feld md (44px, r10, gleicher Rand, Fokus über `:focus-within`) |
| **Feld sm** (in Listen) | `.trainingStatusSelect`, `.trainingTeamMoveSelect`: Höhe `--field-h-sm:36px`, r10, **16px/600** ✔ (Variante A), Pfeil wie md. Rückmeldung über E-05-Töne: Zugesagt `success`, Abgesagt `danger`, Offen `neutral`. `max-width:92px` entfällt. |

Grundsatz: **Kein Eingabefeld unter 16px.** Dadurch bleibt der Viewport unangetastet und Zwei-Finger-Zoom erhalten.

**Umsetzungsschritte:**
1. Tokens `--field-h`, `--field-h-sm`, `--field-r`, `--field-pad`, `--field-border`, `--field-bg`, `--field-focus`, `--field-ring`, `--label-fs`, `--label-fw` in `:root` und im Dark-Block anlegen.
2. Grundregel Z. 24 durch eine Feld-Regel mit allen Typen ersetzen (inkl. `time`, `search`, `textarea`), dazu `:focus`-Regel; Browser-Outline nur für Felder abschalten, wenn der Ring aktiv ist.
3. Sonderregeln mit abweichender Höhe/Schrift/Radius löschen: Z. 207 (`.trainingStatusSelect`), 208 (`textarea`), 341 (`.trainingDateCompact` inkl. `width:132px`), 342 (`.trainingDurationSelect`), 402, 408/412, 422, 424 (`#trainingStartTime` 132px), 430, 439, 1715, 1784 sowie die Dark-Feldlisten (Z. 1667 ff., 1697 ff.).
4. Such-/Sortierfeld (Z. 151–155, 201, 348/349) auf Feld-Tokens umstellen.
5. Labels in Dialogen auf 14px/600 setzen (zentrale Regel für `.modalbox label` ohne Chip-/Choice-Labels).
6. Auf dem iPhone prüfen: Antippen jedes Felds darf nicht zoomen.

**Umgesetzt in DEV (10.12.2026, zusammen mit E-18 und E-19):**
- Komponentenblöcke „Field“, „Checkbox“ und „Datei-Auswahl“ am Ende des letzten Style-Blocks, nur Tokens, ohne `!important`. Einzige feste Farbe: der Pfeil im Auswahlfeld (SVG-Bild, `#64748b`), weil ein Bild keine CSS-Variablen lesen kann.
- Feld md: alle Text-, E-Mail-, Passwort-, Zahl-, Datum-, Zeit- und Suchfelder, Auswahlfelder und Textbereiche: 44px, r10, 16px/400, Rand `--field-border`, Fläche `--field-bg`, Fokus = Rand + Ring. Textbereich mindestens 88px. Datum und Startzeit sehen gleich aus.
- Feld sm in Listen: `.trainingStatusSelect` (Zu-/Absage, Anwesenheit) und `.trainingTeamMoveSelect`: 36px, 16px/600, Töne `success`/`danger`/`neutral`. „→ Team 2“ und „Keine Rückmeldung“ werden jetzt ganz angezeigt (vorher „→ Tea“ und „Keine Rückm“). Auf sehr schmalen Handys (340px) wird dafür ein langer Spielername früher mit „…“ gekürzt.
- Abweichung: „Team verschieben“ ist jetzt ein neutrales Feld (vorher hellblau), weil Blau für aktive Auswahl steht.
- Such- und Sortierfeld: 44px, r10, Rand `--field-border`, Fokus über `:focus-within`.
- Labels in Dialogen 14px/600 (ohne Checkbox-, Auswahl- und Chip-Beschriftungen).
- Alte Regeln: in zwei Durchgängen rund 34 gestrippt, 28 gelöscht, 5 aufgeteilt; Inline-Styles am Notizfeld und an Checkboxen entfernt.
- Gemessen (61 Eingabefelder, 6 Auswahlfelder, 3 Textbereiche in den Dialogen, dazu Listenfelder, hell und dunkel): alle 44px (Listen 36px), r10, 16px; hell `#fff`/`#cbd5e1`, dunkel `#111c2d`/`#475569`; 0 Seitenfehler.
- Vorher/Nachher: `bilder/E-10_umsetzung_vorher-nachher_{hell,dunkel}.png`.
- **Änderung (11.12.2026, laut Deiner Rückmeldung):** Die Listenfelder drängten die Spielernamen zu stark zusammen. Deshalb: Feld sm jetzt **16px normal (400)** statt fett, Pfeil-Platz 24px statt 28px, einheitliche Mindestbreite 96px statt 116/122px. Bei Zu-/Absagen heißt „Keine Rückmeldung“ jetzt **„Offen“** (wie der Filter). Die Namen bleiben einzeilig mit „…“, damit die Zeilen nicht zu hoch werden.
- Nachbesserung (11.12.2026, laut Deiner Rückmeldung vom iPhone): „Anstoßzeit“ beim Spieltag (anlegen und bearbeiten) war noch auf 132px begrenzt, jetzt volle Breite wie „Datum“. Datum und Uhrzeit standen auf dem iPhone oben im Feld; der erste Versuch (Zeilenhöhe = Feldhöhe) half laut Deiner Rückmeldung nicht. Zweiter Versuch (feste Zeilenhöhe 24px, gleicher Innenabstand oben und unten) half ebenfalls nicht. **Bekannte Abweichung, laut Deiner Rückmeldung so akzeptiert (11.12.2026):** Auf dem iPhone steht der Wert in Datums- und Zeitfeldern oben im Feld.
- iPhone: Antippen zoomt nicht (laut Deiner Rückmeldung, 11.12.2026). Anstoßzeit volle Breite bestätigt.

**Prüfkriterien:**
- [ ] Alle Felder md 44px bzw. sm 36px, Radius 10 (Messskript)
- [ ] Keine `font-size` unter 16px an `input`/`select`/`textarea` (`grep` + Messung)
- [ ] „Startzeit“ sieht aus wie „Datum“
- [ ] Fokus hell und dunkel als blauer Rand + Ring sichtbar, keine schwarze Browser-Outline
- [ ] „→ Team 2“ wird vollständig angezeigt
- [ ] iPhone: kein Auto-Zoom beim Antippen

**Verworfen:** Variante B (Felder sm 14px + `maximum-scale=1`) → `vorschlaege/E-10_formularfelder_B_14px_VERWORFEN.css`; Datum/Startzeit nebeneinander; Label 14px normal grau.

---

## E-11 · Typografie: 8 Stufen, 4 Stärken, min. 12px
**Status:** ✅ Umgesetzt, auf DEV geprüft am 11.12.2026 laut Deiner Rückmeldung. Entschieden am 06.12.2026. Fasst die Schriftgrößen aus E-03, E-04, E-05, E-08 und E-10 in eine Skala.

**Umgesetzt in DEV (11.12.2026):**
- 73 alte Regeln direkt auf die Tokens umgestellt (Größe, Stärke), alle `letter-spacing`-Angaben entfernt. Danach für die Rollen aus der Tabelle unten alle alten Größen-, Stärke- und Zeilenhöhen-Angaben gelöscht (43 Regeln gekürzt, 24 entfallen, 1 aufgeteilt) und die Rollen einmal zentral gesetzt (Block „Typografie-Rollen (E-11)“ am Ende).
- Grundschrift `body` 16/1.45 über Tokens. Mannschaftsseite: 3 Inline-Größen (28/21/24) durch Klassen `teamInfoTitle/-Club/-Number` ersetzt.
- Neues Token `--lh-caption: 1.35` (in `tokens.css` und App), weil die Tabelle für Caption 1.35 festlegt.
- Gemessen auf 11 Ansichten (Dashboard, Spieler, Trainings, 4 Trainings-Reiter, Spieltage, Spieltag, Mehr, Spielerkarte): vorher 15 Größen (9–24px) und 7 Stärken, nachher nur 12/13/14/16/18/22/24 und 400/500/600/700, kein `letter-spacing`. `grep` auf `font-size:(9|10|11)px` und `font-weight:(650|750|800)` = 0. Einzige Ausnahme im Messbild: das Zeichen „–“ bei den Sternen der Spielerkarte (19px, Symbol).
- Auffälligste Änderungen: App-Kopf „KADAssist“ 24 → 18; „Hallo!“, Seitentitel und Spielername 20/21 → 22; Spielernamen in der Liste 14 → 16; Navigation 10 → 12; Positions-/Level-Tags 10/11 → 12; Kennzahl-Beschriftungen 12 → 13.
- Navigation bei 320px: alle 5 Beschriftungen passen ohne Umbruch.
- **Abweichungen:** Ereignis-Zahlen der Spielerkarte (Karten, Sperren, Sterne) 18/700 wie Donut und Prozent statt 16 (sonst kleiner als die Zahlen darüber). Spielernamen in den Trainings-Listen bleiben 14/700, weil die Zeilen mit Auswahlfeld sonst zu eng werden (Rückmeldung zu E-10). Symbole (Pfeile, Sterne, Icons) behalten ihre Größe (nicht Teil der Skala).
- Nebenbei: Zahl und Wort in der Spieltage-Kachel der Spielerkarte stehen jetzt auf einer Schriftlinie.
- Vorher/Nachher: `bilder/E-11_umsetzung_vorher-nachher_hell.png`.

**Problem:**
- **28 verschiedene `font-size`-Werte**; zwischen 9 und 24px kommt jede Pixelgröße vor (häufigste: 12px ×52, 13px ×42, 14px ×26, 11px ×26).
- **7 Schriftstärken:** 400, 500, 600, 650, 700, 750, 800.
- **15 Zeilenhöhen** (1 bis 1.5, dazu feste px) und 7 verschiedene `letter-spacing`-Werte.
- **Gleiche Rolle, verschiedene Größen** (gemessen bei 390px):
  - Seitentitel: Begrüßung 20/750, „Trainings“ 21/700, Spielername in der Karte 20/750, App-Kopf 24/800
  - Abschnittstitel: 16/800 (Dashboard), 17/700 (Trainingsliste), 14/700 (Spielerkarte)
  - Kartentitel: Datum 17/700, Listenname 14/750, Kacheltitel 14/750, Vereinsname 17/800
  - Kennzahlen: 24, 23, 17/800, 14/700
- **Sehr kleine Schrift:** 9–10px in Navigation (`.appBottomNav` 10/650, unter 380px 9), Positions-Tags (`.playerListPosition` 10), Donut „von 12“ (10, unter 380px 9), `.playerListTrainingLabel` (9).

**Entscheidungen (06.12.2026):** Skala wie gezeigt ✔, Minimum 12px ✔, maximal 700 ✔. Übersicht: `bilder/E-11_0_skala.png` (Quelle `vorschlaege/E-11_skala.html`).

| Token | Größe/Stärke/Zeilenhöhe | Verwendung |
|---|---|---|
| `--fs-display` | 24/700/1.15 | große Kennzahlen (`.stat`, Rückmeldungs- und Ereignis-Zahlen) |
| `--fs-title-l` | 22/700/1.25 | Seitentitel, Begrüßung, Spielername in der Spielerkarte |
| `--fs-title-m` | 18/700/1.25 | Abschnittstitel, Dialogtitel (E-08), App-Kopf, mittlere Kennzahlen (Donut, Prozent) |
| `--fs-title-s` | 16/600/1.25 | Karten-, Listen-, Kacheltitel, Abschnitt in Karte; kleine Kennzahl 16/700 |
| `--fs-body` | 16/400/1.45 | Fließtext, Uhrzeit, Felder (E-10), Buttons md (E-04) |
| `--fs-body-s` | 14/400/1.45 | Notizen, Sekundärtext, Labels 14/600 (E-10), Buttons sm, Tabs (E-03) |
| `--fs-caption` | 13/400/1.35 | Meta (`.small`, Saison, Spieler-Meta), Kennzahl-Labels, Box-Titel 13/600, Chips (E-05) |
| `--fs-micro` | 12/600 bzw. 500/1.2 | **Minimum:** Navigation (600), Badges 12/600 (E-05), Listen-Tags `.playerListPosition`/Level (500), Kachel-Beschriftungen, 4er-Tabs (E-03) |
| `--fs-tag` | 11/500 | einzige Ausnahme: „Tag klein“ aus E-05 (`.positionBadge`, `.trainingPosition`, 20px hoch) |

- **Stärken:** `--fw-regular:400`, `--fw-medium:500` (Chips, inaktive Tabs, Tags), `--fw-semibold:600`, `--fw-bold:700`. **650, 750 und 800 entfallen.**
- **Kein `letter-spacing`** (alle 7 Werte entfallen).
- Icon-Größen sind nicht Teil der Skala (E-07).

**Umsetzungsschritte:**
1. Tokens `--fs-*`, `--lh-*`, `--fw-*` in `:root` anlegen.
2. Rollen-Klassen auf die Tokens umstellen (Zuordnung siehe `vorschlaege/E-11_typografie_vorschlag.css`), danach alle abweichenden `font-size`/`font-weight`/`line-height`/`letter-spacing`-Deklarationen dieser Klassen löschen, auch in den `@media(max-width:380/520/600px)`-Blöcken.
3. `header h1` hat zwei widersprüchliche Regeln (Z. 19: 20px; Z. 5567: 24/800, `letter-spacing:.1px`) → eine Regel mit `--fs-title-m`.
4. `.dashboardWelcome h2` (Z. 239, 253: 22/24px, 800, `letter-spacing:-.35px`) auf `--fs-title-l` ohne Media-Query-Sprung.
5. Navigation `.appBottomNav` auf 12/600 und bei 320–390px Breite prüfen, ob „Dashboard“ passt.
6. `grep` auf `font-size:(9|10)px` und `font-weight:(650|750|800)` muss 0 ergeben.

**Prüfkriterien:**
- [ ] Nur Werte aus der Skala im CSS (Messskript über alle Rollen)
- [ ] Keine Schrift unter 12px außer „Tag klein“ (11px, E-05)
- [ ] Keine Stärke über 700
- [ ] Navigation bei 320px ohne Umbruch/Abschneiden

**Verworfen:** Kartentitel 16/700; Minimum 11px; 800 für Seitentitel.

*Korrektur 06.12.2026 (beim Erstellen der Token-Datei):* Die 11px-Ausnahme war hier zunächst „Badges“ genannt. Laut E-05 sind Badges 12px/600; 11px/500 gilt für „Tag klein“ (`.positionBadge`, `.trainingPosition`). Token entsprechend `--fs-tag` statt `--fs-badge`.

---

## E-12 bis E-25 · Backup & Wiederherstellung (Ergänzung)
**Status:** 🟢 Entschieden am 10.12.2026 („Passt“), Umsetzung offen.

Herleitung, Vorher-Zustand und Begründung je Punkt: `ABGLEICH_BACKUP_RESTORE_2026-12-10.md`. Vorher/Nachher: `bilder/E-12-25_01 … 10_{hell,dunkel}.png`. Werte: `vorschlaege/E-12-25_vorschlag.css` (bei der Umsetzung **ohne** `body:not(#_)` und `!important`).

| ID | Festlegung (Kurzfassung) |
|---|---|
| E-12 | Eine Komponente `.notice` ersetzt `.rrBox*`, `.backupVerifyStatus` und `.notice.warning/.ok/.error`. r10, Padding 10/12, 1px Rand im Ton. Optional Icon 20px in `--tone-*-fg`, Titel 16/600 und Liste. Töne: `info` (Standard), `neutral`, `success`, `warning` (nichts ist passiert, Du musst etwas tun), `danger` (fehlgeschlagen). Orange entfällt. |
| E-13 | Kennzahl-Kachel: Box r10, Padding 10, Ton-Fläche, Zahl 24/700, Beschriftung 13. Ergänzt `success`, aktualisiert `info`, gelöscht `neutral`. Gilt auch für `.trainingEventStat`. |
| E-14 | Ergebnis-Ansicht: Karte, zentriert, Icon-Kreis 56px (Icon 32) in `success`/`warning`, Titel 22/700, Text 16. Bei Datenvorgängen die Sicherheitsaussage fett. |
| E-15 | Listengruppe: Karte r14 mit Zeilen ≥ 44px, Padding 12, Trennlinie `--line`. Icon 24 links, Titel 16/600, Untertitel 13 `--muted`, rechts `chevron_right` in `--chev` oder Status. Für Zusammenfassungen innerhalb von Abläufen; fachliche Objekte bleiben Kartenlisten (E-09). Icon-Farben über Klassen, nie inline. |
| E-16 | Abschnittstitel 18/700 `--text`. Statusgruppen in Abläufen 16/600 mit Icon 20 und „(Anzahl)“ in `--tone-*-fg`. |
| E-17 | Vergleich: Box gefüllt, Kopf 13/600 `--muted`, Werte 14. Der Wert, der am Ende gilt, ist 600 (`--accent` bei Änderung, `--text` bei „bleibt“). Der andere Wert ist 400 `--muted`. Spalten „Feld · Heute · Danach“ bzw. „Feld · Heute (bleibt) · Im Backup“. |
| E-18 | **In DEV 10.12.2026:** Checkbox 22px mit `--accent-fill`, Zeilen in Dialogen ≥ 44px, Zustimmungs-Karte mit 2px-Rand (angehakt `--accent`). Noch nicht: Gruppe als Box mit Trennlinien und „Alle auswählen“ (kommt mit dem Backup-Dialog in E-08/E-20). Festlegung: Checkbox 22px, `accent-color: --accent-fill`, ganze Zeile ≥ 44px antippbar, Label 16. Gruppe als Box mit Trennlinien, „Alle auswählen“ oben (600). Zustimmungs-Karte (2px `--line-strong`, angehakt `--accent`) nur vor kritischen Datenvorgängen. |
| E-19 | **In DEV 10.12.2026:** Dateiname als schreibgeschütztes Feld (44, r10, 16px, „…“ bei langen Namen), Knopf „Datei auswählen“ accent · md. Festlegung: Datei-Auswahl: Button accent · md „Datei auswählen“, darunter der Dateiname als schreibgeschütztes Feld md (44, r10). Lange Namen werden mit „…“ gekürzt. |
| E-20 | Dialogtyp **Ablauf**: Titel 18, Zurück-Pfeil in Unterschritten, ✕ immer rechts. Fuß gestapelt: Hauptaktion oben (44, volle Breite), darunter höchstens eine neutrale Navigation („Zurück zur Vorschau“), nie „Abbrechen“/„Schließen“. `arrow_forward` rechts vom Text, andere Icons links. Abschluss mit E-14 und „Fertig“. **Button-Beschriftungen bleiben einzeilig**, Zahlen stehen im Text darüber. |
| E-21 | `details` als Box: Kopf ≥ 44, `expand_more` rechts, beim Öffnen gedreht. Technische Details nur für Superadmins, Monospace `--font-mono` 12px, Kennzeichen „nur Superadmin“ als Badge `neutral`. Lila entfällt. |
| E-22 | Schlüssel/Wert (`dl`): Schlüssel 13/600 `--muted`, Wert 14 `--text`. Untereinander bis 479px, ab 480px zweispaltig (140px). Abstand 8. |
| E-23 | **In DEV 10.12.2026:** `.btnHelp`, `.busy` (drehendes `progress_activity`), deaktiviert `.5`; angewendet bei „Jetzt wiederherstellen“ (Beschriftung einzeilig, Zahl steht im Zustimmungstext). Deaktiviert: `opacity:.5`, Grund immer als Hilfetext darunter (13, `--muted`, zentriert). Beschäftigt: deaktiviert, Text „… wird …“, davor `progress_activity` drehend (ohne Drehung bei reduzierter Bewegung). |
| E-24 | Fortschritt: Hinweis `info` mit `role="status"`, Titel „Schritt n von m“, Balken 4px `--accent-fill`. Toast: unten über der Navigation, r10, hell `--header-bg`/`--header-fg`, dunkel `--surface-3` + Rand `--line-strong`, Icon `--yes`/`--no`. Erfolg 3,5 s, Fehler bleibt bis zum Antippen. |
| E-25 | Sprache: Du-Form, kurze Sätze, keine Projekt- und Technikbegriffe (AP-BR02, Manifest, Asset, ZIP, Restore V1, JSON) außerhalb der technischen Details. Buttons nennen die Aktion als Verb („Backup erstellen“ statt „JSON sichern“). Bei Abbruch, Sperre und Vorschau in Datenvorgängen steht ausdrücklich „Es wurde nichts geändert.“ Singular/Plural korrekt. |

**Umgesetzt (11.12.2026, auf DEV geprüft laut Deiner Rückmeldung): E-25 Textliste.** Alle 27 Texte aus `E-25_textliste.md` (A1–A6, B1–B10, C1–C6, D1–D5) so umgesetzt, wie Du sie freigegeben hast. Zusätzlich heißt der Fortschrittstext der Vorschau jetzt „Vorschau wird erstellt …“ statt „Zielbestand wird sicher gelesen und verglichen…“, passend zu C1. Technische Gründe (Fehlercode, Prüfschritt, HTTP-Status, Server-Meldung) hängen nur noch für Superadmins als „(Technisch: …)“ an der Meldung. Geprüft im Browser: Backup erstellen, Backup prüfen, Warnung ohne Datei, Prüffehler ohne technischen Text für Nicht-Superadmins, 0 Seitenfehler.

**Umgesetzt (11.12.2026, auf DEV geprüft laut Deiner Rückmeldung): E-12, E-13, E-15, E-16, E-17, E-22**
- Komponentenblöcke „Hinweis“, „Kennzahl-Kachel“, „Listengruppe“, „Abschnittstitel“, „Vergleich“ und „Schlüssel/Wert“ am Ende des letzten Style-Blocks, nur Tokens, ohne `!important`. Die Bausteine greifen auf die vorhandenen Klassen (`.notice`, `.rrBox`, `.backupVerifyStatus`, `.rrTile`, `.trainingEventStat`, `.rrList`/`.rrRow`, `.rrSection`, `.rrDiff`); neue Hilfsklassen `.fg-success/-info/-warning/-danger/-neutral/-chev`, `.rrSecTitle`, `.rrCardTitle`, `.rrLabel`, `.rrLine`, `.rrLi`, `.rrConflict`, `.rrRowNote`, `.rrCount`.
- E-12: Hinweise r10, Innenabstand 10/12, Rand und Fläche im Ton, Text `--text` 14, Icon 20 im Ton, Titel 16/600. **Orange entfällt** (`rrWarn` = `warning`). „Backup prüfen“ bestanden = `success`.
- E-13: Kacheln „ergänzt/aktualisiert/gelöscht“ in `success`/`info`/`neutral`, Zahl 24/700, Beschriftung 13. Auch die Ereignis-Zahlen im Training (Sterne, Gelbe, Rote Karten) als Kachel `neutral`; die Symbole behalten ihre Farbe (Stern, gelbe und rote Karte). Beschriftung jetzt 13 statt 10–11px.
- E-15: Listengruppe mit Zeilen ≥ 44px, Innenabstand 12, Icon 24, Titel 16/600, Untertitel 13.
- E-16: „Nach Datenbereich“ 18/700 (vorher Inline 17px); Statusgruppen 16/600 im Ton, Icon 20.
- E-17: Vergleich als gefüllte Box ohne Rand. Spalten jetzt fest „Feld · Heute · Danach“ bzw. „Feld · Heute (bleibt) · Im Backup“ (vorher „Aktuell“). Bei „bleibt“ ist der heutige Wert 600 in `--text`, sonst der neue Wert 600 in `--accent`.
- E-22: „Was ist gesichert?“ untereinander bis 479px, ab 480px zweispaltig (140px); Schlüssel 13/600 grau, Wert 14.
- Markup: rund 25 Inline-Stile mit festen Farben/Schriftgrößen in der Wiederherstellung entfernt (Icons über `.fg-*`, Zahlen über `.rrCount`). Ausnahme: Ergebnis-Ansicht (`rrHero`, 3 Inline-Stile) kommt mit E-14.
- Alte Regeln: 12 gestrippt, 32 gelöscht, 4 aufgeteilt (u. a. alle Orange- und doppelten Dunkel-Regeln der Hinweise).
- Geprüft (360px, hell und dunkel): Übersicht, Bereich, Bestätigen, Konflikt, Abbruch, Backup prüfen, Training „Ereignisse“; 0 Seitenfehler; keine neuen Farbwerte. Nicht im Bild geprüft: die Ergebnis-Box „Backup prüfen bestanden“ mit Schlüssel/Wert (braucht eine echte Backup-Datei).
- Vorher/Nachher: `bilder/E-12-22_umsetzung_vorher-nachher_{hell,dunkel}.png`.

**Umgesetzt (11.12.2026, auf DEV geprüft laut Deiner Rückmeldung): E-20, E-14, E-21, E-24**
- E-20 Ablauf (Wiederherstellung): Jeder Schritt hat oben rechts ✕, Unterschritte links den Zurück-Pfeil; Titel 18. Die Knöpfe „Abbrechen“ (Vorschau) und „Schließen“ (Konflikt, Abbruch) sind entfallen. Fuß gestapelt: Hauptaktion oben, darunter höchstens „Zurück zur Vorschau“/„Zurück zur Übersicht“. Abbruch ohne mögliche Aktion (keine Berechtigung, Anmeldung abgelaufen) endet mit „Fertig“. Während „Wird wiederhergestellt …“ schließen weder ✕ noch Esc.
- E-14 Ergebnis: Icon-Kreis 56 (Icon 32) in `success` bzw. `warning` (Orange entfällt), Titel 22/700, Text 16 in `--text-soft`, Sicherheitsaussage fett („Nichts wurde gelöscht.“ / „Es wurde nichts geändert.“). Die letzten 3 Inline-Stile der Wiederherstellung sind entfernt.
- E-21 Aufklappbereich: „Technische Details“ als gefüllte Box ohne gestrichelten Rand, Kopf 44, `expand_more` rechts (dreht beim Öffnen), Inhalt in `--font-mono` 12px. „nur Superadmin“ ist jetzt ein Badge `neutral` (Lila entfällt). Auch „… anzeigen – keine Änderung nötig“ hat den Pfeil `expand_more`.
- E-24 Fortschritt: „Backup erstellen“ zeigt „Schritt n von 3“ mit Symbol, kurzem Text und Balken 4px; der Knopf zeigt währenddessen „Backup wird erstellt …“ (E-23). Eingabefehler erscheinen als Hinweis `warning`, ein Fehlschlag als `danger`. „Bereit.“ und „Datei auswählen und Passwort eingeben.“ sind entfallen (Hinweis erst, wenn etwas passiert). „Backup prüfen“: Knopf „Backup wird geprüft …“, Fehler als `danger`.
- E-24 Toast: unten über der Navigation, r10, hell `--toast-bg` (dunkler Kopf-Ton), dunkel `--surface-3` mit Rand; Symbol ✓ in `--yes` bzw. ! in `--no`. Erfolg verschwindet nach 3,5 s, ein Fehler bleibt mit ✕, bis man ihn antippt. **Korrektur nebenbei:** Der Toast lag bisher hinter offenen Dialogen, Fehlermeldungen aus Dialogen (z. B. „Bitte ein Datum auswählen“) waren dadurch unsichtbar. Jetzt liegt er darüber.
- Abweichung: Bei „Technische Details“ entfällt das Code-Symbol links, sonst wird der Titel bei 360px abgeschnitten.
- Alte Regeln entfernt: `.rrHero*`, `.rrTech`, `.rrBadge`, alte `.status`-Farben (27 Farbwerte weniger). Keine neuen Farbwerte, `!important` unverändert (518).
- Geprüft (360px, hell und dunkel): Vorschau, Bereich, Bestätigen, Ergebnis, Konflikt, Abbruch, Backup erstellen (Fortschritt nachgestellt), Backup prüfen, Toast; 0 Seitenfehler. Nicht geprüft: echte Backup-Erstellung und -Prüfung mit Datei.
- Noch offen: ~~Sprache (E-25, z. B. „ZIP“, „Asset“, „Supabase“, „AP-BR02“ in „Backup prüfen“)~~ (umgesetzt 11.12.2026) und die Checkbox-Gruppe mit Trennlinien (E-18-Rest).
- Vorher/Nachher: `bilder/E-20_14_21_24_umsetzung_vorher-nachher_{hell,dunkel}.png`.
- Nachbesserung nach Deiner Rückmeldung (11.12.2026):
  - Nach einem gelben Hinweis (z. B. „Die Passwörter stimmen nicht überein“) ließ sich das Backup auf dem iPhone nicht mehr bestätigen. Vermutete Ursache: Die Tastatur blieb offen und verdeckte den Bestätigungs-Dialog. Jetzt schließt der Bestätigungs-Dialog die Tastatur, bevor er erscheint, und gibt den Fokus danach nicht an ein Eingabefeld zurück. Der gelbe Hinweis verschwindet, sobald Du ein Feld änderst (in „Backup prüfen“ auch der rote).
  - **Änderung zu E-19 (laut Deiner Rückmeldung):** „Datei auswählen“ ist jetzt über die volle Breite und 44 hoch (statt md mit Breite nach Inhalt), passend zu Feldern und Hauptknopf.

**Prüfkriterien (zusätzlich zu E-01 – E-11):**
- [ ] Keine `.rr*`-Farbwerte mehr im CSS, keine Inline-`style="color:…"` in `openRestoreReview`
- [ ] Kein Orange (`#c2410c`, `#fff7ed`, `#fed7aa`, `#7c2d12`) und kein Lila (`#ede9fe`, `#5b21b6`)
- [ ] Wiederherstellung: ✕ in jedem Schritt, kein „Abbrechen“/„Schließen“-Button, Buttons 44px, einzeilig bei 360px
- [ ] Backup erstellen/prüfen: ✕ statt „×“-Textzeichen, Checkbox-Zeilen ≥ 44px, kein `confirm()` (E-08)
- [ ] Keine Fachbegriffe aus E-25 in Texten für normale Nutzer (`grep`)
- [ ] Auf DEV: Backup erstellen, Backup prüfen, Wiederherstellung (Vorschau, Bereich, Bestätigen, Ergebnis, Konflikt, Abbruch) in Hell und Dunkel

---

## E-26 · Seitenaufbau und Abstände
**Status:** ✅ Umgesetzt (11.12.2026, auf DEV geprüft laut Deiner Rückmeldung). Freigegeben am 11.12.2026 („Freigabe erteilt“). Anlass laut Deiner Rückmeldung: Abstand Kopf → Filter ist bei Spielern größer als bei Trainings und Spieltagen.

**Gemessen (390px):** Kopf → erste Tab-Leiste: Spieler 10px, Trainings/Spieltage 4px. Spieler: zwischen allen Steuerelementen 10px (Suche 8 oben, 10 unten), Filter-Chips mit 2/9px Innenabstand. Trainings/Spieltage: Tabs → erster Abschnittstitel 28px (16 + 12), Kärtchen untereinander 7px. Viele Abstände stehen zusätzlich als Inline-Style im Markup.

**Vorschlag A (nur Skala 4–16):**

| Stelle | Abstand |
|---|---|
| Seitenkopf (Titel + Plus) → erstes Steuerelement | 8 |
| Steuerelemente untereinander (Tabs, Suche, Filter) | 8 |
| letztes Steuerelement → Inhalt | 16 |
| Abschnitt → Abschnitt | 16 |
| Abschnittstitel → Inhalt | 8 |
| Listeneinträge / Kärtchen untereinander | 8 |

Die Seitenkarte entfällt mit E-09 ganz (kein Rahmen, kein Innenabstand); der Seitenrand kommt vom App-Rahmen (12px). Dadurch haben die Listen mehr Platz für Namen als im Vorschlag angenommen.

**Nachtrag Detailansichten (11.12.2026, laut Deiner Rückmeldung „Abstände wirken unterschiedlich“, auf DEV geprüft laut Deiner Rückmeldung):** Training (alle 4 Reiter) und Spieltag (alle 4 Reiter) folgen jetzt denselben Regeln: Tab-Leiste, Kennzahlen, Sammel-Knöpfe, Suche und Filter untereinander je 8px, letzte Steuerung → Liste 16px. Vorher je nach Ansicht 3, 8, 9, 10 oder 12px. Entfernt: 2 feste Außenabstände mit `!important` an den Tab-Leisten der Detailansichten.

**Umgesetzt in DEV (11.12.2026):** Regeln im Block „Seitenaufbau (E-26)“. Gemessen: Spieler, Trainings und Spieltage haben jetzt Kopf → Tabs 8px, Tabs/Suche/Filter untereinander 8px, Steuerung → Inhalt 16px. Detailansichten und Dialoge folgen bei den nächsten Schritten. Startseite (Dashboard) folgt mit E-13 (Kennzahl-Kacheln). Detailansichten und Dialoge werden bei der Umsetzung nach denselben Regeln angepasst; Inline-Abstände im Markup werden dabei entfernt.

---

## E-30 · Vereinsliste und Verwaltungsansichten ohne Karte in Karte
**Status:** ✅ Umgesetzt (12.12.2026, freigegeben laut Deiner Rückmeldung „Ja“, auf DEV geprüft laut Deiner Rückmeldung „Passen beide“). Gemessen: nur die Superadmin-/Vereinsansichten ändern sich, alle übrigen Ansichten 0 Unterschiede (hell und dunkel). Anlass: Deine Rückmeldung (Screenshot „Verein / Mannschaft“ als Superadmin): „diese Übersicht passt irgendwie noch nicht ins Design System“.

**Was nicht passt (geprüft gegen §4/§5, E-07, E-09, E-26):**
- Alle Superadmin- und Vereinsansichten (Vereinsliste, Verein, Mannschaft, Vereinsmitglieder) liegen in **einer großen Karte**. Darin stehen wieder Karten (Vereinskacheln, „Vereinsinformationen“, Mitgliederkarten). Regel E-09: keine Karte in einer Karte gleicher Ebene. Andere Seiten (Spieler, Trainings, Spieltage) haben keine Seitenkarte.
- „+ Verein anlegen“ ist ein großer Text-Knopf mitten im Inhalt. Überall sonst (Spieler, Trainings, Spieltage, Mitglieder und Rollen) steht „Hinzufügen“ als runder Plus-Knopf rechts im Kopf (E-07).
- Die Erklärung steht doppelt: „Wähle einen Verein aus. Antippen öffnet die Vereinsverwaltung.“ und darunter der blaue Hinweis „Tippe auf eine Vereinskachel, um sie zu öffnen.“ Ein Hinweis ist für echte Meldungen gedacht (E-12).
- Untertitel jeder Zeile „· Vereinsverwaltung öffnen“: Der Pfeil rechts zeigt das schon (E-27).
- Titel „Plattformverwaltung“ ist ein Technikwort (§9).

**Vorschlag:**
1. Die große Karte entfällt (wie bei Spieler, Trainings, Spieltage). Die Karten darin werden normale Karten auf der Seite.
2. Kopf „Vereine“ mit rundem Plus-Knopf rechts (wie „Mitglieder und Rollen“).
3. Kein Erklärsatz, kein blauer Hinweis, wenn Vereine da sind. Gibt es keinen Verein, steht „Lege zunächst einen Verein an.“
4. Zeile: Wappen, Vereinsname, darunter nur der Kurzname, Pfeil rechts.

**Wirkung (in der Testumgebung gemessen, 360 px):** Die Liste wird 26 px breiter (Vereins- und Mannschaftsnamen werden seltener abgeschnitten, z. B. „U12 Testteam“ statt „U12 Testt…“). Kopf → Liste 8 (E-26). Die Detailansichten (Verein, Mannschaft, Vereinsmitglieder) verlieren ebenfalls den äußeren Rahmen; ihr Inhalt bleibt sonst gleich. Gilt auch für Vereinsadmins, die dieselbe Vereinsansicht sehen.

**Bilder:** `bilder/E-30_vereine.png` (Vereinsliste), `bilder/E-30_verein.png` (Verein, nur zur Wirkung der wegfallenden großen Karte; in der Testumgebung liegen dort mehrere Ansichten untereinander und das Wappen lädt nicht). Leeres Quadrat beim zweiten Verein = Wappen lädt in der Testumgebung nicht.

---

## E-31 · Bereich „Mehr“: einheitlicher Seitenaufbau, Namen und Wege
**Status:** ✅ Umgesetzt in den Etappen E-31a bis E-31d (12.–13.12.2026, je auf DEV geprüft, siehe Übersicht oben). Ursprünglich: 🟡 Befund und Vorschlag (12.12.2026). Anlass: Deine Rückmeldung „ich fürchte, dass auch die anderen Bereiche unter Mehr noch nicht so richtig der Mechanik und dem Aufbau folgen“.

**Geprüft:** alle 10 Seiten unter „Mehr“ (Start, Dein Bereich, Verein / Mannschaft, Verwaltung, Mitglieder und Rollen, Mannschaften, Kadergröße, Positionen, Trainerverwaltung, Daten & Sicherung) als Mannschaftsadmin, 360 px, hell. Bilder: `bilder/E-31_heute_1_start_konto_verein.png`, `bilder/E-31_heute_2_verwaltung.png`, `bilder/E-31_heute_3_einstellungen_daten.png`. Messskript: `mockup/messung/mehr_seiten.cjs`.

**Befunde:**

| Nr. | Was | Wo | Regel |
|---|---|---|---|
| M1 | **Zwei Köpfe übereinander:** unter dem Seitenkopf (Zurück, Titel, Untertitel) steht noch ein alter Abschnittskopf mit Icon. Auf allen Verwaltungs-Unterseiten heißt er „Verwaltung – Mannschaft und App verwalten. Dieser Bereich ist nur für Admins sichtbar.“, auch auf „Daten & Sicherung“. In „Dein Bereich“ steht „Mein Konto“ doppelt zum Seitentitel. | Dein Bereich, Mitglieder und Rollen, Kadergröße, Positionen, Trainerverwaltung, Daten & Sicherung | E-26 (ein Seitenkopf) |
| M2 | **Seitenkarte mit wiederholtem Titel:** Der Inhalt steckt in einer Karte, deren Titel den Seitentitel wiederholt („Kaderplanung“ auf „Kadergröße“, „Positionen“ auf „Positionen“, „Daten“ auf „Daten & Sicherung“, „Mitglieder und Rollen der Mannschaft“ auf „Mitglieder und Rollen“). Spieler, Trainings, Spieltage und seit E-30 die Vereinsliste haben keine Seitenkarte. | 4 Seiten | E-09, E-26 |
| M3 | **Drei Namen für eine Sache:** „Kadergröße“ (Menü, Titel), „Kader-Zielgröße“ (Feld, Knopf), „Kaderplanung“ (Karte). | Kadergröße | §9 |
| M4 | **Zwei Titel für eine Seite:** „Trainerverwaltung“ statt „Mitglieder und Rollen“ (Korrektur siehe E-31b: betrifft nur die Superadmin-Mannschaftsansicht). | Mitglieder und Rollen | §9 |
| M5 | **Umweg in der Verwaltung:** Verwaltung → „Mannschaften“ → Kadergröße bzw. Positionen. „Mannschaften“ enthält für Mannschaftsadmins nur die Einstellungen der eigenen Mannschaft (Mehrzahl passt nicht). | Verwaltung | Wege kurz halten |
| M6 | **Technikwörter und alter Name:** „Arbeitskontext“, „im ausgewählten Kontext“, „Aktueller Kontext“; in „Darstellung“ steht noch „Kaderkompass“ statt „KADAssist“. | Start, Verein / Mannschaft, Mitglieder und Rollen, Dein Bereich | §9 |
| M7 | **Startseite „Mehr“** hat als einzige Hauptseite einen Kopf mit Icon-Kasten; Spieler, Trainings, Spieltage haben nur den Titel. | Start | E-26 |
| M8 | **„Mein Konto löschen“** ist ein roter gefüllter Knopf direkt neben „Abmelden“ und damit die auffälligste Aktion der Seite, obwohl sie selten und endgültig ist. | Dein Bereich | E-04 (eine Hauptaktion), §6 |
| M9 | **Vereinsansicht für Vereinsadmins:** zwei Zurück-Pfeile übereinander (Seitenkopf und Vereinskopf); die Vereinsinformationen stehen als Fließtext mit „·“ statt als Schlüssel/Wert. | Verein / Mannschaft | E-26, E-22 |
| M10 | **Lange oder kreisende Texte:** Kadergröße 8 Zeilen Erklärung in normaler Schrift; Darstellung 4 Zeilen; „Füge Trainer hinzu und verwalte ihre Mannschaftsrolle direkt in der Mitglieder- und Rollenverwaltung“ verweist auf die Seite selbst. | Kadergröße, Darstellung, Mitglieder und Rollen | §9 |

**Vorschlag (in Etappen, jede mit Vorher/Nachher-Bildern vor der Umsetzung):**
- **E-31a Aufbau (M1, M2, M7):** ein Seitenkopf je Seite; alter Abschnittskopf entfällt; keine Seitenkarte, Inhalt direkt auf der Seite wie bei Spieler; Karten nur für echte Abschnitte (z. B. „Profil“, „Darstellung“).
- **E-31b Namen und Wege (M3–M6):** ein Name „Kadergröße“; Titel immer „Mitglieder und Rollen“; Verwaltung zeigt direkt „Mitglieder und Rollen“, „Kadergröße“, „Positionen“ (für Superadmins bleibt „Mannschaften“ als Vereinsliste); Technikwörter ersetzen („ausgewählte Mannschaft“ statt „Kontext“); „Kaderkompass“ → „KADAssist“.
- **E-31c Konto (M8):** „Abmelden“ als normaler Knopf; „Konto löschen“ getrennt unten in einem eigenen Abschnitt, als danger-Knopf, mit der vorhandenen Bestätigung.
- **E-31d Vereinsansicht (M9) und Texte (M10):** ein Zurück-Pfeil; Vereinsinformationen als Schlüssel/Wert; Erklärtexte auf 1–2 Sätze, `muted small`.

Nicht geprüft: Ansicht als Trainer ohne Adminrechte und Dunkelmodus der Mehr-Seiten (folgt bei der Umsetzung je Etappe).

**E-31a Aufbau (12.12.2026, freigegeben laut Deiner Rückmeldung „Ja“, ✅ auf DEV geprüft laut Deiner Rückmeldung „Passen beide“):**
- Startseite „Mehr“: Kopf nur mit Titel wie Spieler, Trainings, Spieltage (22/700). Der Icon-Kasten und der Untertitel entfallen.
- Alte Abschnittsköpfe „Mein Konto“ und „Verwaltung – … nur für Admins sichtbar“ entfallen auf allen Unterseiten.
- Kadergröße, Positionen, Mitglieder und Rollen, Daten & Sicherung: keine Seitenkarte mehr, Inhalt direkt auf der Seite. Die doppelten Kartentitel „Kaderplanung“, „Positionen“, „Daten“ entfallen. „Mitglieder und Rollen der Mannschaft“ bleibt vorerst als Zeile mit dem Plus-Knopf und bekommt in E-31b einen kurzen Namen.
- „Dein Bereich“: „Profil“ und „Darstellung“ bleiben Karten (echte Abschnitte).
- Gemessen (hell und dunkel): nur diese Stellen ändern sich. Nebeneffekt: Die Rollen-Filter unter „Mitglieder und Rollen“ bekommen die Abstände der Filter auf „Spieler“ (oben/unten 4, darunter 12). Gilt auch dort, wo Superadmins diese Einstellungen in der Mannschaftsansicht öffnen.
- Bilder (je Seite heute | neu): `bilder/E-31a_start_konto.png`, `bilder/E-31a_kadergroesse_positionen.png`, `bilder/E-31a_mitglieder_daten.png`. Umbau-Skript: `mockup/E-31a_umbau.py`.

**E-31b Namen und Wege (12.12.2026, freigegeben laut Deiner Rückmeldung „Ja“, ✅ auf DEV geprüft laut Deiner Rückmeldung „Passt“):**
- Korrektur zu M4: Mannschaftsadmins sehen über „Mitglieder und Rollen“ den richtigen Titel. „Trainerverwaltung“ erscheint nur, wenn Superadmins bei einer Mannschaft die Einstellungen öffnen, und auf einem praktisch nicht erreichbaren Weg. Beide Stellen heißen künftig „Mitglieder und Rollen“.
- Ein Name „Kadergröße“: Feld „Kadergröße (1–60)“, Knopf „Kadergröße speichern“, Meldungen, Mannschafts-Info, Kurzinfo der Mannschaft, Schritt in der Wiederherstellung, Hinweis „unter Mehr → Verwaltung → Kadergröße“ (statt „Kaderplanung“).
- Kürzerer Weg: Ist eine Mannschaft ausgewählt, zeigt „Verwaltung“ direkt „Mitglieder und Rollen“, „Kadergröße“, „Positionen“. Ohne ausgewählte Mannschaft (Superadmin, Vereinsadmin) bleibt „Mannschaften“. Zurück von Kadergröße und Positionen führt zu „Verwaltung“ (geprüft: Kadergröße → Verwaltung, Positionen → Verwaltung, Mitglieder und Rollen → Verwaltung, Verwaltung → Mehr).
- Zeile mit Plus-Knopf: „Mitglieder“ statt „Mitglieder und Rollen der Mannschaft“.
- Technikwörter: „Infos zu Verein und Mannschaft“ statt „Informationen/Vereinsinformationen und Arbeitskontext“; Auswahlfeld „Mannschaft“ bzw. „Mannschaft öffnen“ statt „Mannschaft für Arbeitskontext“; Startseite „Deine Mannschaft“, „Keine Mannschaft ausgewählt“, „Verein“, „Alle Vereine“ statt „…Arbeitskontext…“, „Vereinskontext“, „Plattformverwaltung“; „Ausgewählt:“ statt „Aktueller Kontext:“; Untertitel „Mitglieder der Mannschaft und ihre Rollen.“; „KADAssist“ statt „Kaderkompass“.
- Gemessen (hell): nur Texte und Menüeinträge ändern sich, keine Abstände oder Farben.
- Bilder (heute | neu): `bilder/E-31b_mehr_verwaltung.png`, `bilder/E-31b_kadergroesse_mitglieder.png` (links „heute“ ist der Zwischenschritt „Mannschaften“ zu sehen), `bilder/E-31b_verein_konto.png`. Umbau-Skript: `mockup/E-31b_umbau.py`.

**E-31c Konto (12.12.2026, freigegeben laut Deiner Rückmeldung „Ja“, ✅ auf DEV geprüft laut Deiner Rückmeldung „Passt“):**
- Befund ergänzt: „Mein Konto löschen“ ist in der App abgeschaltet. Der rote Knopf zeigt beim Antippen nur die Fehlermeldung „Die Kontolöschung ist vorübergehend deaktiviert …“. Regel E-23: Ein Knopf, der nicht geht, ist sichtbar deaktiviert, der Grund steht als Hilfetext darunter.
- „Abmelden“ steht allein als normaler Knopf über die volle Breite in der Karte „Profil“.
- Neuer Abschnitt (Karte) „Konto löschen“ unten auf der Seite: ein Satz „Dein Konto wird endgültig gelöscht. Das lässt sich nicht rückgängig machen.“, danger-Knopf „Konto löschen“ deaktiviert, darunter „Zurzeit nicht möglich. Bitte wende dich an den Systemadministrator.“
- Wird das Löschen später freigeschaltet: Knopf aktivieren, Hilfetext entfernen und vorher eine Bestätigung nach §6 einbauen (heute gibt es keine, weil die Funktion abgeschaltet ist).
- Keine neuen Regeln oder Farben: nur vorhandene Klassen (`isBlock`, `formField`, `formHelp`, `card isSpaced`).
- Bild (heute | neu, hell und dunkel): `bilder/E-31c_konto.png`. Umbau-Skript: `mockup/E-31c_umbau.py`.

**E-31d Vereinsansicht und Texte (12.12.2026, freigegeben laut Deiner Rückmeldung „Ja“, ✅ auf DEV geprüft laut Deiner Rückmeldung „Passt“):**
- **Ein Zurück-Pfeil (M9):** Als Vereinsadmin zeigt „Verein / Mannschaft“ heute zwei Pfeile untereinander, beide führen zurück zu „Mehr“. Der untere (im Vereinskopf) entfällt für Vereinsadmins. Für Superadmins bleibt er, weil er dort zurück zur Vereinsliste führt.
- **Vereinsinformationen als Schlüssel/Wert (M9):** statt einer Zeile „Kurzname: TV · Heimspielstätte: … · Trainingsort: …“ eine Liste nach E-22: Bezeichnung klein und grau („Kurzname“, „Heimspielstätte“, „Trainingsort“), darunter der Wert. Gilt für Vereinsadmins und Superadmins. Fehlt die Heimspielstätte: „Nicht hinterlegt“.
- Technisch: die vorhandenen E-22-Regeln für `dl/dt/dd` gelten zusätzlich für `dl.kvList` (gleiche Werte, keine neuen Farben oder Größen).
- **Kürzere Erklärtexte (M10), alle `muted small`:**
  - Kadergröße: „So viele Spieler schlägt die Kaderempfehlung vor. Bereits gespeicherte Spieltage bleiben unverändert.“ (heute 3 lange Sätze in normaler Größe)
  - Darstellung: „Hell, dunkel oder wie dein Gerät. Gilt nur auf diesem Gerät.“
  - Mitglieder und Rollen: „Lade Mitglieder ein und ändere ihre Rollen.“ (heute „Füge Trainer hinzu und verwalte ihre Mannschaftsrolle direkt in der Mitglieder- und Rollenverwaltung.“)
- Bilder (heute | neu): `bilder/E-31d_verein.png` (hell und dunkel), `bilder/E-31d_texte.png` (Kadergröße, Mitglieder und Rollen, Dein Bereich). Umbau-Skript: `mockup/E-31d_umbau.py`.
- Offen für später (nicht Teil von E-31d): In den Superadmin-Unteransichten (Verein → Mannschaft) stehen weiterhin zwei Zurück-Pfeile mit verschiedenen Zielen (Seitenkopf → „Mehr“, Unterkopf → eine Ebene zurück). → wird mit E-32 gelöst.

---

## Nebenbefunde (noch ohne Entscheidung, zur späteren Aufnahme)
- (11.12.2026, E-11) Spielerkarte bei 320px Breite: In der Kachel „Spieltage“ brechen „Spieltage“, „Einsätze“, „Torwart“ mitten im Wort um (vorher schon „Spieltag-e“). Bei 390px passt alles.
- ~~(11.12.2026, E-11) Knöpfe „Alle Zusagen als anwesend“, „Teams bilden“, „Neu berechnen“ (`.trainingBulkAction`) haben drei verschiedene Schriftgrößen (13/16/12).~~ Erledigt, siehe E-04 „Sammel-Knöpfe“.
- Z. 6443: wörtliches `\n` macht Selektoren wirkungslos (`n.matchdaySuspensionBadge`, `n .playerListRow…isSuspended`).
- Tote Regeln: `body.dark` (Z. 169–173), `.matchdayPlayedToggle`.
- Nicht definierte Variablen: `--primary`, `--surface`, `--card-bg`, `--progress`. `--surface-2/3` und `--text-soft` fehlen im Light Mode.
- 4× `.iconBack` ohne `aria-label` (Z. 3100, 3113, 3178, 3191). (erledigt mit E-07)
- Abstände zwischen Seitenelementen sind nicht festgelegt (nur die Skala 4–16px). Laut Deiner Rückmeldung (11.12.2026): Abstand zwischen Plus-Knopf/Kopf und Filterleiste ist in der Spieler-Übersicht größer als bei Trainings und Spieltagen. Viele Abstände stehen als Inline-Style im Markup (z. B. `margin:14px 0 10px`). Vorschlag: eigene Entscheidung „Seitenaufbau und Abstände“ (Kopf → Tabs → Filter/Suche → Liste) zusammen mit E-09.
- Auswahlpunkte (Radio) bei „Mitglied einladen“ (Rolle Admin/Trainer) sind noch 13px im Browser-Stil; E-18 regelt nur Checkboxen. Vorschlag: gleiche Größe 22px und `--accent-fill` wie Checkboxen.

## Umsetzung T-01 + T-02 (Tokens in der App) · 10.12.2026

- `tokens/tokens.css` steht als erster `<style id="designTokens">`-Block in `index.html`. Beide Stellen sind inhaltlich gleich; Änderungen immer an beiden.
- Entfernt: der alte `:root`-Block und die zwei doppelten Dunkel-Variablenblöcke (`html[data-theme="dark"]` und `@media (prefers-color-scheme: dark) html:not([data-theme="light"])`). Die Werte kommen jetzt nur noch aus den Tokens.
- Geprüft: Alle 483 CSS-Werte, die Variablen benutzen, wurden vorher und nachher aufgelöst und verglichen (hell, dunkel, System auf dunklem Gerät, dunkel auf hellem Gerät). Gewollte Unterschiede:
  - Box-Grau im Hellmodus einheitlich `--surface-2` `#f8fafc` (vorher teils `#f5f7fb` / `#f1f5f9`): Avatar-Vorschau, Wappen-Hintergrund, Dateiname bei der Backup-Prüfung, Tab-Leiste der Spielerliste.
  - Fehler behoben: Foto-Vorschau im Formular „Verein/Trainer anlegen“ war im Hellmodus dunkel (`#1e293b`), jetzt hell.
  - Aktiver Tab der Spielerliste im Dunkelmodus `#3b82f6` wie alle anderen aktiven Tabs (vorher `#2563eb`).
  - Unverändert gehalten: gewählte Option im Termin-Dialog (`--tone-info-bg`, gleicher Wert), Kachel „Sperre aufgehoben“ (`transparent`).
- Nebenbefund behoben (E-01): 19 Regeln in `@media (prefers-color-scheme: dark)` galten ohne Theme-Bedingung, also auch bei „Hell“ auf einem dunkel eingestellten Handy (Optionsmenü und Filter-Chips im Termin, Serien-Schalter, Karten-Chips gelb/rot/Stern). Sie gelten jetzt nur noch bei `data-theme="dark"`.

## E-27 · Pfeile Zurück und Vorwärts
**Status:** ✅ Umgesetzt (11.12.2026, auf DEV geprüft laut Deiner Rückmeldung, inkl. Nachbesserung Abstand). Entschieden am 11.12.2026 laut Deiner Rückmeldung („Ich bin für B …“, dann „Ja, mach so“).

**Entscheidung:**
- **Zurück** (alle Zurück-Knöpfe `.iconBack` und der Zurück-Knopf im Wiederherstellen-Ablauf): `arrow_back_ios_new`.
- **Vorwärts** (Pfeil rechts in Karten, Listengruppen und Zeilen): `arrow_forward_ios`, Farbe weiter `--chev`. Ersetzt `chevron_right` aus E-09 und E-15.

**Warum die Namen verschieden sind:** `arrow_back_ios` ist in Material Symbols links von der Mitte gezeichnet (im Vergleichsbild sichtbar). `arrow_back_ios_new` ist die korrigierte, mittige Fassung. Ein `arrow_forward_ios_new` gibt es nicht (in der Icon-Schrift geprüft), weil `arrow_forward_ios` schon mittig ist. Beide Pfeile sind gleich groß, gleich stark und spiegelbildlich.

**Umgesetzt in DEV (11.12.2026):** 18 Stellen `arrow_back` → `arrow_back_ios_new`, 27 Stellen `chevron_right` → `arrow_forward_ios`. Kein CSS geändert. Geprüft im Browser (hell und dunkel): Spieler, Trainings, Trainingsdetail, Spieltag, Mehr – alle Pfeile erscheinen als Symbol (Breite = Schriftgröße), 0 Seitenfehler.

**Nachbesserung (11.12.2026, laut Deiner Rückmeldung „sehr eng an den anderen Elementen“):** Die Pfeile sind auf DEV geprüft laut Deiner Rückmeldung. Neuer Befund: In den Trainings- und Spieltagskarten (`.trainingNextCard`, `.trainingCompactCard`) war der Pfeil 0px vom Inhalt entfernt. Grund: Der neue Pfeil füllt sein 24px-Feld fast ganz aus, `chevron_right` hatte innen Luft, und rechts waren nur 36px reserviert. Jetzt: Innenabstand rechts `calc(var(--space-5) + var(--icbtn-icon-md) + var(--space-5))` = 48px, Pfeil `right:var(--space-5)`. Gemessen hell und dunkel auf Dashboard, Trainings und Spieltag: 12px Abstand zum Inhalt, 0 Seitenfehler. Spielerliste hat schon 10px und bleibt. Auf DEV geprüft laut Deiner Rückmeldung.

## E-28 · Icon-Katalog
**Status:** ✅ Umgesetzt (11.12.2026, auf DEV geprüft laut Deiner Rückmeldung „Passt soweit“, inkl. hellerem Torwart-Kreis im Dunkelmodus). Entschieden am 11.12.2026 laut Deiner Rückmeldung („1. ja, 2. den mit Kästchen, 4. recommend nicht“), nach dem Übersichtsbild `bilder/E-28_icons_fragen_{hell,dunkel}.png`. Grundlage: Dein Dokument „KADAssist – Zusammenfassung der Icon-Entscheidungen“ (11.12.2026) und `ABGLEICH_ICONS_2026-12-11.md`.

**Entscheidung:**
1. `close`, `add`, `check` und `delete` sind fest im Katalog.
2. Bearbeiten ist überall `edit_square` (Stift mit Kästchen) statt `edit`.
3. Spieltag ist überall `emoji_events`. `trophy` sieht in der Icon-Schrift genau gleich aus; nur der Name wird vereinheitlicht.
4. `download` an „Backup erstellen“, `upload` an „Backup prüfen“, `manage_accounts` an „Mitglieder und Rollen“. `recommend` wird nicht genutzt.
5. Der Katalog steht in `DESIGN_SYSTEM.md` §7.

**Umgesetzt in DEV (11.12.2026):**
- 6 Stellen `edit` → `edit_square` (Profil, Mannschaft, Training, Spieltag, Mitglied, Vereinsmitglied).
- 2 Stellen `trophy` → `emoji_events` (Spielerkarte, Dashboard „Nächster Spieltag“).
- Knöpfe „Backup erstellen“ / „Backup prüfen“ mit Icon links, Verwaltung → „Mitglieder und Rollen“ mit `manage_accounts` statt `group`.
- Torwart-Kreis: Farbe aus Tokens (`--accent-fill`, `--on-accent`) statt `#2563eb`/`#fff`. Hell unverändert; im Dunkelmodus wird der Kreis hellblau mit dunklem Symbol, wie alle gefüllten Akzent-Flächen.
- Geprüft im Browser hell und dunkel: Verwaltung, Daten, 0 Seitenfehler. Keine neuen Hex-Werte, kein neues `!important`.
- Noch offen (nicht Teil von E-28): Fuß-Symbole 26px statt 24px, gefüllter Stern.

**Ergänzung 13.12.2026 (E24 Paket 3):** `sync_alt` steht für „Mannschaftswechsel“ (Knopf „Spieler wechseln“ in der Vereinsverwaltung, Wechsel-Hinweise auf der Spielerkarte). Freigegeben laut Deiner Rückmeldung „Ja, passt so“ nach den Bildern `bilder/E24_P3_*_{hell,dunkel}.png`. Für die Oberfläche von E24 Paket 3 werden nur vorhandene Bausteine genutzt (E-08/E-20 Ablauf, E-12 Hinweis, E-13 Kennzahl, E-14 Ergebnis, E-15 Listengruppe, E-18 Checkbox, E-10 Feld); eine neue Entscheidung ist nicht nötig. Festgelegt: ein Vorgang nimmt Spieler aus einer bisherigen Mannschaft; die Vorschau mit „Jetzt wechseln“ ist die Bestätigung (ohne Zustimmungs-Häkchen, weil ein Rückwechsel möglich ist); der Sperrhinweis in der neuen Mannschaft ist Ton `info`; die Wechsel-Hinweise stehen auf der Spielerkarte unter den Notizen, als ein Kasten. Werkzeug: `mockup/E24_paket3_mockup.cjs`, `mockup/E24_paket3_compose.py`.

**Nachtrag 13.12.2026 (E24 Paket 3, in DEV umgesetzt, auf dem iPhone geprüft):**
- **Platz korrigiert:** Der Einstieg „Spielerwechsel / Spieler wechseln“ sitzt in der Vereinsansicht (Mehr → Verein / Mannschaft) unter „Mannschaften im Verein“. Das erste Bild zeigte ihn im seit E-31 ausgeblendeten alten Bereich „Spieler nach Mannschaft“. `bilder/E24_P3_1_vereinsverwaltung_{hell,dunkel}.png` ist neu erzeugt.
- **Nur DEV:** Der Knopf ist über den Schalter `TRANSFER_ENABLED` nur in DEV sichtbar, bis Paket 4 und die PROD-Freigabe folgen.
- **Inaktive Spieler für Vereinsadmins:** Im geöffneten Mannschaftskontext sehen Vereinsadmins den Reiter „Inaktive Spieler“ nur zum Ansehen, ohne „Wieder aufnehmen“. Das passt zu „Nur Ansicht“.
- **Zurückholen:** Ein Versehen wird durch einen erneuten regulären Wechsel („Rückkehr“) korrigiert. Beide Wechsel bleiben in der Historie. Es gibt kein „Rückgängig“; das ist laut Deiner Rückmeldung „Ja, so lassen“ bewusst so entschieden.
- **Fotos:** Damit Vereinsadmins Spielerfotos im Kontext sehen, war IMG-SEC-04 nötig (Datenbank, in DEV ausgeführt, siehe `DB_MIGRATION_LOG.md`).
- **Bestätigung:** Laut Deiner Rückmeldung haben der Wechsel und die Fotoanzeige in DEV funktioniert.

## E-29 · Auswahl „Wie viele Teams?“
**Status:** ✅ Umgesetzt (11.12.2026, auf DEV geprüft laut Deiner Rückmeldung; vorher 🟣 In DEV). Entschieden laut Deiner Rückmeldung: „B, allerdings ohne den Empfohlen-Badge … vergleichbar mit der Kaderempfehlung“. Anlass: Deine Rückmeldung „Hier finde ich die Lösung mit der Empfehlung-Chip nicht optimal“ (Screenshot Spieltag → Teams → Teams neu bilden, Dunkelmodus).

**Problem (im Browser nachgestellt):**
- Die empfohlene Option ist ein gefüllter Hauptknopf. Darin sitzt ein grünes Etikett, das auf Hellblau fremd wirkt. Es sieht aus wie „schon gewählt“, obwohl noch nichts gewählt ist.
- In der empfohlenen Option stehen Titel, Etikett und Spielerzahl mittig in einer Zeile. In den anderen Optionen stehen sie linksbündig in zwei Zeilen.
- Text: „Kinder sind für **dieses** Spieltag ausgewählt“ (falsches Geschlecht, sonst heißt es überall „Spieler“).
- Inline-Styles und alte Hex-/`!important`-Regeln (`.recommendedTeamBadge`, `.recommendedTeamOption`).

**Vorschläge (nur vorhandene Bausteine, keine neuen Tokens):**
- **A · Liste mit Etikett:** Listengruppe (E-15). Jede Option ist eine Zeile mit Symbol `groups`, Titel „2 Teams“, darunter „6 + 6 Spieler“, rechts der Pfeil (E-27). Die Empfehlung ist ein Status-Etikett „Empfohlen“ (E-05, grün) vor dem Pfeil. Alle Zeilen gleich, nichts gefüllt.
- **B · Karten, Empfehlung umrandet:** Jede Option ist eine eigene Karte. Die empfohlene Karte hat einen Akzent-Rand (2px `--accent-fill`) und eine leichte Info-Fläche. Das Etikett „Empfohlen“ steht direkt neben dem Titel.
- Beide: Text „{n} Spieler sind für diesen Spieltag/dieses Training ausgewählt.“

**Entscheidung:** Variante B ohne Etikett. Jede Möglichkeit ist eine Karte (Titel 16/600, darunter Spielerzahl 13, ohne Pfeil). Die Empfehlung erkennt man wie bei der Kaderempfehlung nur an der Karte selbst: Rand 2px `--accent-fill`, Fläche `--tone-info-bg`. Für Screenreader steht „empfohlen“ im `aria-label`.

**Umgesetzt in DEV (11.12.2026):**
- `openTeamCountChoice`: neue Klassen `.teamCountOptions`, `.teamCountOption`, `.isRecommended`. Keine Inline-Styles mehr, kein gefüllter Hauptknopf.
- Text: „{n} Spieler sind für diesen Spieltag / dieses Training ausgewählt.“ (bei 1: „1 Spieler ist …“). Hinweis: „Die Empfehlung ist hervorgehoben. Du entscheidest, wie viele Teams heute gebildet werden.“
- Alte Regeln `.recommendedTeamBadge` und `.recommendedTeamOption .muted` (je zweimal, mit Hex und `!important`) entfernt.
- Gemessen hell und dunkel mit 5 und 12 Spielern: alle Karten 66px hoch (Rand-Ausgleich bei der Empfehlung), linksbündig, 0 Seitenfehler. Bild: `bilder/E-29_teamanzahl_umsetzung.png`.

**Nebenbefund:** Die Hervorhebung der Kaderempfehlung selbst (`.playerListRow.isRecommended`) nutzt noch alte Hex-Werte. Im Dunkelmodus setzen ältere Regeln die Fläche auf normale Kartenfarbe zurück; sichtbar bleibt nur ein blauer Rand (Korrektur: nicht „kaum sichtbar“, gemessen 2px `#60a5fa`). Vorschlag: dieselben Tokens wie E-29 verwenden (eigener Schritt).

**Nachbesserung (11.12.2026, laut Deiner Rückmeldung „im Prinzip keine Navigation, sondern eine Auswahl“):** Der Rest auf DEV ist geprüft laut Deiner Rückmeldung. Der Pfeil `arrow_forward_ios` rechts in den Karten ist entfernt. Neue Regel im Icon-Katalog: Der Vorwärts-Pfeil steht nur dort, wo sich eine andere Ansicht öffnet, nicht bei einer Auswahl. Auf DEV geprüft laut Deiner Rückmeldung.

**Nachtrag Kaderempfehlung in der Spielerliste (11.12.2026, laut Deiner Freigabe „gleiche die Kaderempfehlung im Dunkelmodus an“):** `.playerListRow.isRecommended` (Reiter Spieler, Modus Anwesenheit) nutzt jetzt dieselben Tokens wie E-29: Rand 2px `--accent-fill`, Fläche `--tone-info-bg`, hell und dunkel. Entfernt: 4 ältere Dunkel-Regeln mit `!important` (Fläche auf Kartenfarbe, Rand `#60a5fa`) und Hex-Werte aus der Grundregel. Folge im Hellmodus: Rand kräftiger blau (`#2563eb` statt `#93c5fd`). Spieltags-Kacheln (Kader mit Nominierung) bleiben unverändert, sie haben eigene Zustände. Gemessen: Höhe 81px vorher und nachher, 0 Seitenfehler. Bild: `bilder/E-29_kaderempfehlung_vorher-nachher.png`. Auf DEV geprüft laut Deiner Rückmeldung.

**Nachtrag Randstärke (12.12.2026, laut Deiner Rückmeldung „die blauen Konturen der Kaderempfehlung in der Spielerliste auch dünn … wie bei den Sperren und Verwarnungen“):** Regel: In der **Spielerliste** sind Hervorhebungen informativ und haben **1px Rand**. Im **Spieltags-Kader** wirken sie sich auf den Kader aus und haben **2px Rand**. Umgesetzt: `.playerListRow.isRecommended` in der Spielerliste Rand 2px → 1px `--accent-fill`, Innenabstand 7px → 8px (gleicht den dünneren Rand aus). Spieltags-Kacheln bleiben 2px. Gemessen hell und dunkel: Höhe 81px vorher und nachher, Inhalt an gleicher Stelle, sonst 0 Unterschiede, 0 Seitenfehler. Status: ✅ auf DEV geprüft laut Deiner Rückmeldung.

**Umgesetzt (11.12.2026, „Ja, gleiche den Spieltags-Kader an“, auf DEV geprüft laut Deiner Rückmeldung):** empfohlene, nicht nominierte Kacheln im Spieltags-Kader mit denselben Tokens. Siehe `PRUEFUNG_APP_2026-12-11.md` A1.

---

## E-32 · Ein Zurück-Pfeil je Seite

**Stand:** 12.12.2026, freigegeben laut Deiner Rückmeldung „Ja“, ✅ auf DEV geprüft laut Deiner Rückmeldung „Passt“.

**Befund:** In der Vereins- und Mannschaftsverwaltung (Superadmin: Vereinsliste → Verein → Mannschaften → Mannschaft → Einstellung; Vereinsadmin: Mitglieder und Rollen) stehen zwei Zurück-Pfeile untereinander. Der obere im Seitenkopf springt ganz zurück zu „Mehr“ bzw. „Verwaltung“, der untere nur eine Ebene. Man sieht nicht, welcher wohin führt.

**Regel:** Jede Seite hat genau einen Zurück-Pfeil, links im Seitenkopf. Er geht immer genau eine Ebene zurück, also dahin, wo man vorher war.

**Umsetzung:**
- Die vier Pfeile in den Unterköpfen (Verein, Mannschaften/Mitglieder, Mannschaft, Mannschafts-Einstellung) werden ausgeblendet. Die Überschriften (z. B. „Testverein“, „Mannschaften“) bleiben.
- Der Pfeil im Seitenkopf merkt sich, auf welcher Ebene die Seite geöffnet wurde. Ist man tiefer, geht er eine Ebene zurück: Einstellung → Mannschaft → Verein → Vereinsliste → „Mehr“. Unter „Mitglieder und Rollen“ (Superadmin): Vereinsmitglieder → Vereinsliste → „Verwaltung“.
- Keine neuen Farben, Größen oder Komponenten.
- Geprüft im Test (Kopie): alle Wege für Superadmin und Vereinsadmin, jeweils Schritt für Schritt zurück.
- Bild (heute | neu): `bilder/E-32_ein_zurueck_pfeil.png`. Umbau-Skript (zusammen mit C5-7): `mockup/C5-7_E-32_umbau.py`.

## E-33 · Benachrichtigungen: Glocke, Liste, Symbole (E22)

**Status:** ✅ Umgesetzt (16.12.2026, E22 P6, Commits `b7ca300` und `b4a07d9`; auf dem iPhone in DEV geprüft laut Deiner Rückmeldung „Passt“). Vorher 🟣 In DEV, davor 🟢 Entschieden am 16.12.2026 laut Deiner Rückmeldung „Ich folge deinen Empfehlungen“ (Frage 1: A, Frage 2: A). Ursprünglich 🟡 Vorschlag. Grundlage sind die vom Product Owner freigegebenen Entwürfe aus dem E22-Chat (`docs/e22/E22_hifi_v1_light.png`, `…_dark.png`, `E22_hifi_v1.css`, Spezifikation §8 und §9). Der Design-System-Abgleich ist gemacht. Der Icon-Katalog in `DESIGN_SYSTEM.md` §7 und die Komponenten in §4 sind nachgeführt.

**Voraussetzung AK-19 (Kopfbereich bleibt stehen):** schon erledigt. `overflow-x:clip` an `html` und `body`, ✅ auf DEV auf dem iPhone geprüft am 12.12.2026, seit 13.12.2026 auch in PROD. Siehe `PRUEFUNG_APP_2026-12-11.md`, Nebenbefund „Kopfbereich scrollt weg“. Für E22 ist hier nichts mehr zu tun. Die beiden Zeilen `html{…overflow-x:hidden;overflow-x:clip…}` und `body{…}` bleiben unverändert.

**Festlegung (nutzt vorhandene Komponenten):**

| Teil | Festlegung | Grundlage |
|---|---|---|
| Glocke | Icon-Button ghost md (40, Symbol 24) rechts im Kopfbereich, Farbe `--header-fg`, Symbol `notifications`, auf allen Tabs. `aria-label` mit Anzahl, z. B. „Benachrichtigungen, 3 ungelesen“ bzw. „Benachrichtigungen“ | E-07 |
| Zähler | Pille 20 (`--size-tag`), 12/600 (`--fs-micro`, `--fw-semibold`), `--accent-fill` / `--on-accent`, Ring 2px in `--header-bg`. Ab 100 „99+“. Bei 0 ausgeblendet. **Blau statt Rot**, weil Rot „gesperrt/fehlgeschlagen“ bedeutet (§3). Für Screenreader ausgeblendet, die Zahl steht im `aria-label` der Glocke | E-05 (neue Variante „Zähler“) |
| Seite | eigene Seite „Benachrichtigungen“, Seitenkopf mit genau einem Zurück-Pfeil `arrow_back_ios_new`. Untere Navigation bleibt bei 5 Tabs | E-26, E-27, E-32 |
| Kopfzeile der Liste | links „n ungelesen“ 13 `--muted`, rechts Button accent md mit `done_all` „Alle als gelesen“. Beides nur sichtbar, wenn etwas ungelesen ist | E-04 |
| Tagesgruppen | „Heute / Gestern / Älter“, Überschrift 16/600 `--text-soft`, ohne Symbol und ohne Anzahl | E-16 (Variante) |
| Liste | eine Listengruppe-Karte je Tagesgruppe. Zeile ≥ 44, Symbol 24 links, Meldungstext **14** (Abweichung vom E-15-Titel 16/600, weil Meldungen ganze Sätze sind), Meta-Zeile 13 `--muted` („Anna K. · 14:32 Uhr“, ab „Älter“ mit Datum `TT.MM.JJJJ`), rechts `arrow_forward_ios` in `--chev` | E-15 (Variante), E-27 |
| Ungelesen | Punkt 8px `--accent-fill`, Text 600, Zeilenfläche `--tone-info-bg`, für Screenreader zusätzlich „Ungelesen:“ (versteckter Text). Gelesen: Text 400, keine Fläche. Nie nur Farbe | §1 Nr. 5 |
| Symbolfarbe | nach Ton aus §3: Sperre und Absage `danger`, durchgeführt `success`, Vormerkung `info`, alles andere `--text-soft`. Die Bedeutung steht immer auch im Text | §3 |
| Leere Liste | Hinweis `neutral` mit Symbol `notifications`, Titel „Keine Benachrichtigungen“, Text „Hier erscheinen Änderungen in Deiner Mannschaft, zum Beispiel abgesagte Trainings oder neue Sperren.“ | E-12 |
| Ziel gelöscht | Toast über `showStatus()` ohne Typ (kein Symbol, verschwindet nach 3,5 s): „Dieser Eintrag ist nicht mehr vorhanden.“ Keine neue Toast-Variante (Frage 2: A) | E-24 |

**Umsetzungsregeln für P6 (index.html):**
- CSS ohne den Vorsatz `html[data-theme]` aus der Entwurfsdatei. Normale Regeln (`.notifRow …`); nur wo ein Token nicht reicht, eine Dark-Regel `html[data-theme="dark"] …`. Nach Abgleich ist keine Dark-Regel nötig, alle Farben sind Tokens.
- Zeilen als `<button type="button" class="rrRow notifRow">` in einer `.rrList` (vorhandene Listengruppe), keine neue Kartenkomponente.
- Nur Tokens. Feste Pixel nur für Symbolgrößen (§7) und den 8px-Punkt.
- Prüfliste §10, hell und dunkel, 360 und 390 px.

**Symbole für den Icon-Katalog (E-28)**, neu im Katalog. „Schon in der App“ heißt: wird genutzt, stand aber noch nicht im Katalog:

| Bedeutung | Symbol | Hinweis |
|---|---|---|
| Benachrichtigungen | `notifications` | Glocke, leere Liste |
| Alle als gelesen | `done_all` | |
| Sperre | `block` | |
| Training / Spieltag abgesagt | `event_busy` | in der App schon an „Training absagen“ und „Spiel absagen“. Siehe Frage 1 |
| Termin verschoben / geändert | `edit_calendar` | |
| Nominierung vorgemerkt | `event_available` | **statt** `bookmark_add`: die App nutzt `event_available` schon im Knopf „Nominierung vormerken“. Ein Symbol je Bedeutung |
| Vormerkung zurückgenommen | `undo` | in der App schon an „Nominierungsvormerkung zurücknehmen“ |
| Ereignisse erfasst | `flag` | `star` bleibt der Leistungsstufe vorbehalten |
| Spieler aufgenommen / Wechsel hinein | `person_add` | |
| Spieler ausgeschieden / Wechsel hinaus | `person_remove` | schon in der App an „Aus Verein entfernen“ |

Weiter genutzt ohne neue Bedeutung: `emoji_events` (Spieltag angelegt), `apparel` (Kader), `check_circle` (durchgeführt), `manage_accounts` (Mitglied und Rolle).

**Fragen an Dich (entschieden 16.12.2026: jeweils A):**

1. **`event_busy` hat heute zwei Bedeutungen.** Die App nutzt es für „Training absagen“ und „Spiel absagen“ (passt zu E22) und zusätzlich im Spieltags-Menü für „Vormerkung zurücknehmen“ beim Sperrausgleich. Die Nominierungsvormerkung nutzt dafür schon `undo`.
   - **A (empfohlen):** Beim Sperrausgleich wird „Vormerkung zurücknehmen“ auf `undo` umgestellt (eine Stelle in `index.html`, gleich wie bei der Nominierungsvormerkung). Danach bedeutet `event_busy` nur noch „abgesagt“. Das erledige ich als kleinen Design-System-Schritt vor P6 oder P6 nimmt es mit.
   - B: so lassen. Dann bleibt `event_busy` doppelt belegt.
2. **Toast „Ziel gelöscht“ ohne Symbol?** Der Entwurf zeigt ein `info`-Symbol. Der Toast (E-24) kennt heute nur Erfolg (✓) und Fehler (!).
   - **A (empfohlen):** ohne Symbol, wie andere neutrale Meldungen. Keine neue Toast-Variante.
   - B: neue Variante „Hinweis“ mit `info` in `--tone-info-fg`. Dann kommt `info` in den Katalog.

**Navigation „Zurück“ zur Liste (E22 §8):** Es gibt kein fertiges Muster, aber eine passende Vorlage. `playerEventReturn` merkt sich, woher Training/Spieltag geöffnet wurden, und wird beim Wechsel in einen anderen Tab gelöscht (`showTab`). Die Rücksprung-Funktion `returnToPlayerStatsFromEvent` ist derzeit an keinen Knopf angeschlossen. Empfehlung für P6: eigene Variable `notifReturn` nach demselben Muster. `closeTrainingDetail()` und `closeMatchday()` prüfen sie und öffnen dann die Benachrichtigungsliste statt der Trainings-/Spieltagsliste. Das passt zu E-32 („genau eine Ebene zurück, dahin, wo man vorher war“). Spieler (Spielerkarte ist ein Dialog) und Einstellungen: Rückfallebene, die Glocke führt jederzeit zur Liste.

**Umgesetzt in DEV (16.12.2026, Frage 1: A):** Spieltag → Spieler-Menü → Sperrausgleich „Vormerkung zurücknehmen“: Symbol `event_busy` → `undo`, wie bei „Nominierungsvormerkung zurücknehmen“. Eine Stelle in `index.html`, keine anderen Änderungen. Damit steht `event_busy` nur noch für „abgesagt“. Status: ✅ auf DEV geprüft laut Deiner Rückmeldung „Icon ist angepasst“ (16.12.2026).

## E-34 · Hinweis „Neu in KADAssist“ auf der Startseite

**Status:** ✅ Umgesetzt, in PROD seit 19.12.2026 (Deploy #36, `e49eb97`, zusammen mit Level „Herausragend“; Sichtprüfung bestanden). Davor 🟣 In DEV (19.12.2026, iPhone „Ja“/„Passt“). Vorher 🟢 Entschieden am 19.12.2026 laut Deiner Rückmeldung „E-34 freigegeben“ (Punkte 1–5).

**Problem:** Neue Funktionen (zuerst E06 „Teams nach Stärke“) sollen die Trainer in der App erfahren, mit einer kurzen Bildertour. Die Glocke (E-33) zeigt nur Ereignisse aus der Mannschaft und bräuchte für Neuigkeiten eine Datenbankänderung.

**Festlegung (nutzt vorhandene Komponenten):**

| Teil | Festlegung | Grundlage |
|---|---|---|
| Ort | Startseite, direkt unter der Begrüßung, über den Kennzahlen | E-26 |
| Hinweis | `.notice.withIcon` im Ton `info` (Standard), Symbol 20 `new_releases`, Titel 16/600 „Neu: …“, ein bis zwei Sätze Text, `role="region"` mit `aria-label="Neu in KADAssist"` | E-12 |
| Tour-Knopf | Button accent md „Tour ansehen“ mit `arrow_forward` rechts | E-04 |
| Schließen | Icon-Button ghost md (40) mit `close`, rechts oben, `aria-label="Hinweis schließen"` | E-07, E-28 |
| Abstände | Hinweis `--space-5` oben und unten, Knopfzeile `--space-4` über dem Knopf, ✕ um `--space-3` nach außen gezogen | Tokens |

**Verhalten (Punkte 1–5):**
1. Sichtbar für alle, die eine Mannschaft geöffnet haben. Reine Vereinsmitglieder und Ansichten ohne Mannschaft zeigen ihn nicht.
2. Antippen von ✕ oder „Tour ansehen“ blendet ihn aus. Die App merkt sich das je Gerät (`localStorage`, Schlüssel `kadassist-news-seen` = Kennung der Neuigkeit). Keine Datenbank.
3. Sichtbar bis zum Datum `until` (für E06: 31.03.2027), danach blendet die App ihn von selbst aus.
4. Die Tour öffnet sich in einem neuen Fenster: `neu/teambildung.html` (kadassist.de/neu/teambildung.html). Die Tour besteht **nur aus Bildern** in einem Slider (Rückmeldung 19.12.2026): Jedes Bild zeigt die echte App, die gerade wichtige Stelle bleibt hell und ist mit `--accent-fill` umrandet, der Rest ist abgedunkelt; eine Sprechblase (Karte mit „Schritt n von 7“, „Neu“ bei neuen Stellen, Titel und Text) erklärt den Schritt. Der letzte Schritt fasst „Gut zu wissen“ zusammen. Bedienung: Wischen, „Zurück“/„Weiter“, Punkte, am Ende „Fertig“; oben „Schließen“. Der Text jedes Bildes steht als Bildbeschreibung für Screenreader. Die Seite nutzt die Tokens (`docs/design-system/tokens/tokens.css`) und das Theme der App und lädt nichts von fremden Servern.
5. Für die nächste Neuerung nur `APP_NEWS` in `index.html` austauschen (neue `id`, Titel, Text, Tour-Adresse, Datum). Eine neue `id` zeigt den Hinweis allen wieder.

**Icon-Katalog (E-28), neu:** `new_releases` = „Neu in KADAssist“ (nur diese Bedeutung).

**Umsetzung in DEV (19.12.2026):** `index.html` (Platz `#appNewsSlot`, `APP_NEWS`, `renderAppNews()`, `closeAppNews()`, CSS `.appNews*` nur mit Tokens), Tour `neu/teambildung.html` mit Bildern `neu/teambildung/<1–7>_<light|dark>.webp`. Texte in `docs/prod-release/e06-tour/steps.json`, Bilder mit `coach.cjs`, Seite mit `build_tour.py` und `tour_template.html`. Prüfung `tools/e34-check/check.cjs`: 56/56 OK (Aufbau, Maße bei 360 und 390 px hell und dunkel, ✕, Tour, wer ihn nicht sieht, Zeitraum, Tour-Seite: nur Bilder, Bild passt ganz auf den Schirm, Blättern, „Fertig“, keine fremden Server).

---

## E-35 · Hinweis „Neu in KADAssist“ stärker hervorheben

**Status:** ✅ Umgesetzt, in PROD seit 19.12.2026 (Deploy PROD #37, `main` = `7ec4eea`, nur Oberfläche, keine Datenbank). Sichtprüfung in PROD bestanden laut Deiner Rückmeldung (19.12.2026). Freigabe laut Deiner Rückmeldung „Lassen. So auf prod bringen“ (Pfeil im Knopf bleibt). Davor 🟣 In DEV (19.12.2026). 🟢 Entschieden am 19.12.2026 laut Deiner Rückmeldung „1+2“.

**Problem:** Der Hinweis aus E-34 (Ton `info`, Knopf accent) sieht aus wie die hervorgehobene Karte „Nächstes Training“ und der Knopf „Trainings öffnen“. Er fällt auf der Startseite zu wenig auf (Rückmeldung mit iPhone-Bild, PROD).

**Geprüfte Varianten** (Bilder `bilder/E35_Neuigkeit_hervorheben_{hell,dunkel}.png`, 360 px):
- 1+2: Tour-Knopf als primary, Etikett „Neu“ vor dem Titel. **Gewählt.**
- 1+2+4: zusätzlich Symbol weiß im blauen Kreis. Nicht gewählt.
- 5: dunkle Fläche wie der Toast. Nicht gewählt (wirkt im Dunkelmodus kaum, weil der Toast dort `--surface-3` nutzt).
- Neue Farbe: verworfen, §2 schließt Orange und Lila aus, und jeder Ton hat eine feste Bedeutung (§3).

**Festlegung:**

| Teil | Festlegung | Grundlage |
|---|---|---|
| Tour-Knopf | Button **primary** md „Tour ansehen“ mit `arrow_forward` rechts (statt accent). Die Startseite hat sonst keinen primary, „eine primary je Ansicht“ bleibt erfüllt | E-04 |
| Etikett „Neu“ | Vor dem Titel im `<b>`: Pille mit Badge-Maßen (22 px, 12/600, `--radius-pill`, Innenabstand `--space-3`, Abstand rechts `--space-3`). **Gefüllt** mit `--accent-fill` und `--on-accent`, weil ein `info`-Badge auf der `info`-Fläche verschwindet. Nur in diesem Hinweis | E-05 (Ergänzung) |
| Titel | ohne „Neu:“, z. B. „Teams nach Stärke“. Das Etikett liefert das „Neu“ | E-34 |
| Rest | unverändert wie E-34 (Fläche, Symbol, ✕, Abstände, Verhalten) | E-34 |

**Umsetzung in DEV (19.12.2026):** `index.html`: `APP_NEWS.title` ohne „Neu:“, `renderAppNews()` setzt `<span class="appNewsBadge">Neu</span>` vor den Titel, Knopf `primary md`, CSS `.appNewsBadge` nur mit Tokens. Die Tour-Seite (`neu/teambildung.html`) bleibt unverändert. Prüfung `tools/e34-check/check.cjs` angepasst (Etikett „Neu“, 22 px, Knopf primary): 56/56 OK. E06-Prüfung: alle OK.

**Nachtrag (19.12.2026, laut Deiner Rückmeldung vom iPhone):** „Tour ansehen“ stand allein links und wirkte zufällig. Jetzt volle Breite wie Hauptaktionen und Sammel-Knöpfe (E-04, E-08): links bündig mit dem Text, rechts bis zum Innenrand des Hinweises (`width: calc(100% + var(--icbtn-md))`, die Spalte des ✕ ist genau `--icbtn-md` breit). Kein Überlauf bei 360 und 390 px, E-34-Prüfung 56/56 OK.

**Prüfkriterien:** Etikett und Knopf in hell und dunkel gut lesbar (`--on-accent` auf `--accent-fill`, wie bei allen primary-Knöpfen); bei 360 px kein Überlauf; Knopf 40 px, ✕ 40 px; kein weiterer primary auf der Startseite.

---

## E-36 · Hinweise ringsum 12 px Innenabstand

**Status:** ✅ Umgesetzt, in PROD seit 20.12.2026 (Deploy PROD #38, `main` = `d18ac28`, nur Oberfläche, keine Datenbank; Freigabe „Ja“). Sichtprüfung in PROD bestanden laut Deiner Rückmeldung (20.12.2026). Davor 🟣 In DEV (20.12.2026), auf DEV geprüft laut Deiner Rückmeldung „Passt“. 🟢 Entschieden am 20.12.2026 laut Deiner Rückmeldung „E-36 freigegeben, in DEV umsetzen“.

**Problem:** Hinweise (E-12) hatten oben/unten 10 px und links/rechts 12 px Innenabstand, Karten (E-09) ringsum 12 px. Beim Hinweis „Neu in KADAssist“ (E-35) mit breitem Knopf unten war der Abstand unter dem Knopf sichtbar kleiner als rechts daneben, anders als bei „Trainings öffnen“ in der Karte darunter (Rückmeldung vom iPhone, PROD). Eine Ausnahme nur für diesen Hinweis hast Du abgelehnt: „Entweder wird es zur Regel oder wir lassen es so“.

**Festlegung:** Alle Hinweise (`.notice`, `.rrBox`, `.backupVerifyStatus`) haben ringsum 12 px Innenabstand (`--notice-pad: var(--space-5)`). Merkregel: **Karten und Hinweise 12, Boxen in Karten 10.** Sonst ändert sich nichts (Rand, Radius, Töne, Symbol, Titel).

**Wirkung:** Jeder Hinweis wird 4 px höher. Geprüft an Startseite (Neuigkeit), Dialog „Teams bilden“ und „Wiederherstellung bestätigen“, 360 und 390 px, hell und dunkel: kein Überlauf, keine Fehler.

**Umsetzung in DEV (20.12.2026):** `tokens.css` und Token-Block in `index.html`: `--notice-pad` = `var(--space-5)`. Die Hinweis-Regel in `index.html` nutzt jetzt `padding: var(--notice-pad)` statt fester Werte. `DESIGN_SYSTEM.md` §4 und `TOKENS.md` nachgeführt.

**Prüfkriterien:** Innenabstand aller sichtbaren Hinweise 12 px ringsum; beim Neuigkeiten-Hinweis Abstand Knopf → Rand rechts und unten gleich (13 px inkl. Rand).

---

## E-37 · Hinweis „Neu in KADAssist“ je Rolle

**Status:** 🟢 Entschieden am 29.12.2026 laut Deiner Rückmeldung „Ich folge deinen Empfehlungen. Texte passen“. 🟣 In DEV seit 29.12.2026 (`39a56c0`), auf dem iPhone in DEV geprüft laut Deiner Rückmeldung „DEV-Test passt“ (29.12.2026). PROD offen.

**Problem:** Die Saisonplanung (E04 Paket 5) bietet je Rolle Verschiedenes. Der Hinweis aus E-34 kannte nur eine Neuigkeit für alle und stand nur auf der Startseite. Vereinsadmins starten aber immer unter „Mehr“, auch mit zusätzlicher Trainerrolle.

**Festlegung:** Aussehen unverändert wie E-34/E-35.

| Rolle | Ort | Tour | Wann |
|---|---|---|---|
| Vereinsadmin | oben unter „Mehr“ | `neu/saisonplanung.html` (8 Schritte) | bis 30.09.2027 |
| Trainer, Mannschaftsadmin | Startseite | `neu/geplante-wechsel.html` (4 Schritte) | nur wenn für die Mannschaft Wechsel geplant sind, bis 30.09.2027 |
| Vereinsmitglied, Superadmin | – | – | – |

- Je Ort nur ein Hinweis, der neueste zuerst. Nach dem Schließen erscheint der nächste erst beim nächsten Öffnen der App. „Teams nach Stärke“ bleibt bis 31.03.2027.
- Solange die App die geplanten Wechsel noch lädt, wartet der Hinweis auf der Startseite. So springt er nicht um.
- Die App merkt sich mehrere gesehene Hinweise (Kennungen mit Komma getrennt); ein alter Eintrag gilt weiter.
- **In PROD ausgeschaltet** (`SEASON_NEWS_ENABLED`), bis die Datenschutztexte veröffentlicht und die Eltern informiert sind. Das Einschalten braucht eine eigene Freigabe.
- Neue Neuigkeit: Eintrag oben in `APP_NEWS` ergänzen (`id`, `slot`, `show`, Texte, `url`, `until`). Ersetzt Punkt 5 aus E-34.

**Symbole in „Geplante Wechsel“** (Deine Rückmeldung vom 29.12.2026): Bisher Pfeil für „geht“ und Person mit Plus für „kommt“. Jetzt ein Paar aus dem Katalog: `person_remove` („geht zu …“) und `person_add` („kommt aus …“). Gegenläufige Pfeile scheiden wegen E-27 aus.

**Umsetzung:** `index.html`; Texte, Bilder und Seiten der Touren in `docs/prod-release/e04-p5-tour/` (`steps.json`, `coach.cjs`, `build_tour.py`), Vorlage aus `e06-tour`. Prüfungen: `tools/e37-check/check.cjs` 47/47, `tools/e34-check/check.cjs` 56/56, App-Prüfungen 5b 248 und 4b 105 ohne Fehler.

---

## E-38 · Kontomenü oben rechts, „Verein“ statt „Mehr“

**Status:** 🟢 Richtung entschieden am 30.12.2026: Vorschlag C („geht in die richtige Richtung“), Hinweis mit „Verlassen“ nur unter „Verein“, Initialen statt Platzhalter („So sollte es gemacht werden, wenn kein Bild vorhanden ist“). Schritt 1 in DEV (`aa55315`), DEV-Praxistest laut Deiner Rückmeldung „Passt soweit“ (30.12.2026). Schritt 2a umgesetzt, DEV-Praxistest offen. Schritt 2b offen. PROD offen.

**Problem:** Impressum und Datenschutz brauchen einen festen Platz, der auch ohne Anmeldung erreichbar ist. Konto, Darstellung und Abmelden lagen unter „Mehr“ zwischen den Vereinsthemen.

**Festlegung:**

1. **Kontomenü** rechts neben der Glocke (Antippfläche 44 px): Name, E-Mail, Rolle, „Dein Konto“, Darstellung (Wie Gerät, Hell, Dunkel), „Abmelden“, Impressum, Datenschutz. Auf dem Handy von unten, ab 720 px oben rechts.
2. **Avatar:** eigenes Bild, sonst Initialen aus erstem und letztem Namen (`--accent-fill`/`--on-accent`), ohne Namen das Symbol `person`. Gilt für Kopfzeile, Kontomenü, „Dein Konto“ und „Konto bearbeiten“.
3. Der Reiter „Mehr“ heißt **„Verein“** (`shield`, wie der Platzhalter ohne Wappen; `home_work` verworfen nach Deiner Rückmeldung vom 30.12.2026). Trainer landen dort direkt auf „Verein / Mannschaft“.
4. **Impressum und Datenschutz** stehen auch unter der Anmeldung und unter „Deine Einladung“.
5. **Geöffnete Mannschaft (Schritt 2a):** Super- und Vereinsadmin sehen unter „Verein“ einen Hinweis (`info`) mit Mannschaft, Verein, Rolle und Knopf „Verlassen“, nicht auf den anderen Reitern und nicht auf „Dein Konto“. „Verlassen“ führt in die Ausgangslage nach der Anmeldung. Der Reiter heißt dabei auch beim Superadmin „Verein“. Anlass: Deine Rückmeldung aus dem DEV-Test vom 30.12.2026 – ohne Rückweg war kein Backup der ganzen App möglich.
6. **Schritt 2b, noch offen:** Der Superadmin startet bei „Vereine“ und hat daneben „Sicherung“. Bis dahin behält er auf Plattformebene „Mehr“ mit den heutigen Wegen.

**Umsetzung Schritt 1:** `index.html`, `impressum.html`, `datenschutz.html` (Entwurf mit Platzhaltern, `noindex`). Keine Datenbankänderung. Vor PROD müssen die Platzhalter ersetzt sein.

**Prüfkriterien:** `tools/e38-check/check.cjs` (alle Rollen, 320 bis 1280 px, hell und dunkel).
