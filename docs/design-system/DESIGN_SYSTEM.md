# KADAssist Design System · verbindliche Fassung

**Gültig ab:** 10.12.2026
**Quelle:** Entscheidungen E-01 bis E-25 (`ENTSCHEIDUNGEN.md`), Tokens T-01/T-02 (`tokens/`)

**Geltungsbereich:** Jede neue oder geänderte Oberfläche in `index.html` und in späteren Dateien hält sich an dieses Dokument. Abweichungen sind nur mit einer neuen Entscheidung `E-xx` erlaubt (siehe §10).

> **Stand der App:** Umgesetzt sind E-01, E-02, die Tokens (T-01/T-02, als erster Style-Block in `index.html`) E-06 E-04 + E-23 (Knöpfe) E-03 (Tab-Leisten) E-05 (Chips und Etiketten) E-07 (Icon-Knöpfe) E-10 + E-18 + E-19 (Eingabefelder, Checkboxen, Datei-Auswahl) E-09 + E-26 (Karten, Seitenaufbau und Abstände) sowie E-12, E-13, E-15, E-16, E-17, E-22 (Hinweise, Kennzahl-Kacheln, Listengruppe, Abschnittstitel, Vergleich, Schlüssel/Wert), E-08 (Dialoge: Kopf mit ✕, einheitlicher Fuß, eigene Bestätigungs-Dialoge), E-20, E-14, E-21, E-24 (Ablauf, Ergebnis, Aufklappbereich, Fortschritt und Toast) sowie E-11 (Typografie-Skala), E-25 (Texte im Backup-Bereich nach Textliste), E-27 (Pfeile), E-28 (Icon-Katalog) und B1/B3 (Sterne und Haken als Symbol). Alles Weitere setzt die App noch **nicht** um. Der Umbau läuft schrittweise in der Reihenfolge aus §11. Bis dahin gilt: **Neuer Code folgt diesem Dokument.** Alter Code wird angepasst, wenn er ohnehin geändert wird, oder im geplanten Umbau.

---

## 1 · Grundsätze

1. **Tokens statt Werte.** Farben, Radien, Höhen, Abstände und Schriftgrößen kommen nur aus `tokens/tokens.css`. Hex-Werte, `!important` und Inline-`style` mit Farben oder Größen sind verboten. Erlaubte Ausnahmen: Spielerkarten-Kacheln (`--tile-*`), Karten-Symbole Gelb/Rot, Kreisdiagramme der Spielerliste sowie Schatten und Abdunklung hinter Dialogen (C3, 12.12.2026). Einziges erlaubtes `!important`: die Hilfsklasse `.hidden` (muss alles andere überstimmen). Farben aus Daten (z. B. Positionsfarbe) kommen nur als Variable ins Markup (`style="--pos-bg:…"`), die Regel dazu steht im CSS (C4, 12.12.2026).
2. **Eine Komponente je Aufgabe.** Bevor etwas Neues gebaut wird, wird eine vorhandene Komponente verwendet. Fehlt eine, entsteht zuerst eine Entscheidung (§10).
3. **Zwei Themes, ein Muster.** `data-theme` ist immer `light` oder `dark` (E-01). Dark-Regeln gibt es nur als `[data-theme="dark"]`, und auch nur dort, wo ein Token nicht reicht.
4. **Mobil zuerst.** Geprüft wird bei 360px und 390px Breite. Antippbare Flächen sind mindestens 44px hoch (Ausnahmen: Icon-Button sm 32px, Chip 32px). Eingabefelder haben nie weniger als 16px Schrift.
5. **Barrierefreiheit.** Text auf Flächen hat mindestens 4,5:1 Kontrast. Ein Zustand ist nie nur an der Farbe erkennbar (Schriftstärke, Icon oder Text kommt dazu). Jeder Icon-Button hat ein `aria-label`. Dialoge haben `role="dialog"` bzw. `alertdialog`. Fokus ist sichtbar.
6. **Einfache Sprache** (E-25, siehe §9).

## 2 · Tokens (Kurzfassung, vollständig in `tokens/TOKENS.md`)

| Gruppe | Werte |
|---|---|
| Radien | `--radius-control` 10 · `--radius-card` 14 · `--radius-sheet` 18 · `--radius-pill` 999 |
| Höhen | 44 (lg) · 40 (md) · 38 (Segment) · 36 (Feld sm) · 32 (xs) · 22 (Badge) · 20 (Tag) |
| Abstände | 4 · 6 · 8 · 10 · 12 · 16 |
| Schrift | 24/700 display · 22/700 title-l · 18/700 title-m · 16/600 title-s · 16/400 body · 14 body-s · 13 caption · 12 micro (**Minimum**) · 11 tag (nur „Tag klein“) |
| Stärken | 400 · 500 · 600 · 700. Kein 650/750/800, kein `letter-spacing` |
| Akzent | `--accent` für Text, Rand und Link · `--accent-fill` + `--on-accent` für Flächen (dunkel `#60a5fa` mit dunkler Schrift, E-06) |
| Töne | `--tone-{neutral,info,success,warning,danger}-{bg,border,fg}`. **Kein Orange, kein Lila** |
| Destruktiv | `--danger-fill` (`#dc2626`) mit weißer Schrift, in beiden Themes rot |

## 3 · Bedeutung der Töne

| Ton | Bedeutung | Beispiele |
|---|---|---|
| `neutral` | Zustand ohne Wertung | Position, Inaktiv, Trainer „Nein“, „bleibt wie heute“, „nicht Teil“ |
| `info` | Information, geplant | Rolle, „Geplant“, „Nur Vorschau“, „Alles oder nichts“, Fortschritt |
| `success` | erledigt, sicher | „Kader“, „Durchgeführt“, Trainer „Ja“, „wird ergänzt“, Abschluss |
| `warning` | nichts ist passiert, Du musst etwas tun | Sperrausgleich vorgemerkt, 4 gelbe Karten, Konflikt, abgelaufen |
| `danger` | gesperrt oder fehlgeschlagen | Gesperrt, Abgesagt, Vorgang fehlgeschlagen |

Zahlenfarben für Zusagen und Absagen: `--yes` / `--no` (E-09).

## 4 · Komponenten

| Komponente | Festlegung | Quelle |
|---|---|---|
| **Button** | Varianten primary · neutral · accent (tonal) · danger. Größen lg 44/16 und md 40/14. r10, 600, Icon links mit 6px Abstand (`arrow_forward` rechts). Eine primary je Ansicht. **Einzeilig**, Zahlen stehen im Text darüber. | E-02, E-04, E-06, E-20 |
| Button-Zustände | Deaktiviert: `opacity:.5`, **Grund als Hilfetext darunter**. Beschäftigt: deaktiviert, „… wird …“ und drehendes `progress_activity` | E-23 |
| **Icon-Button** | ghost (Standard, grau) · filled (Hinzufügen) · overlay-danger (Foto entfernen). md 40/Icon 24, sm 32/Icon 20, r10. Nur Material Symbols | E-07 |
| **Segmented Control** | Pille, 38px, 14px (bei 4 Tabs 12px), aktiv `--accent-fill` und 600 | E-03 |
| **Chip** (auswählbar) | Pille 32px, 13px, inaktiv 500, aktiv `--accent-fill`/600 | E-05 |
| **Badge** (Status) | Pille 22px, 12/600, Ton nach §3. **Tag klein** 20px, 11/500, neutral | E-05 |
| **Karte** (Ebene 1) | r14, Padding 12, Rand `--line`, kein Schatten. Hervorgehoben: Ton `info` | E-09 |
| Spieler-Kachel: Randstärke | **Spielerliste (informativ): Rand 1px** im Ton – Kaderempfehlung `--accent-fill`, Sperre `danger`, Verwarnung `warning`. **Spieltags-Kader (wirkt auf den Kader): Rand 2px** – nominiert, gesperrt, Empfehlung, Ausnahme | E-29 |
| **Box** (Ebene 2) | r10, Padding 10, Fläche `--surface-2`, kein Rand. Keine Karte in einer Karte gleicher Ebene | E-09 |
| **Hinweis** `.notice` | r10, Padding **12 ringsum** (`--notice-pad`, wie Karten), Ton-Fläche und -Rand. Optional Icon 20, Titel 16/600, Liste | E-09, E-12, E-36 |
| **Kennzahl-Kachel** | Box mit Ton, Zahl 24/700, Beschriftung 13 | E-13 |
| **Ergebnis-Ansicht** | Karte zentriert, Icon-Kreis 56 im Ton, Titel 22/700, Text 16, Sicherheitsaussage fett | E-14 |
| **Kartenliste** | eine Karte je fachlichem Objekt (Spieler, Training, Spieltag), Pfeil `arrow_forward_ios` in `--chev` | E-09, E-27 |
| **Listengruppe** | eine Karte mit Zeilen ≥ 44, Trennlinien, Icon 24, Titel 16/600, Untertitel 13. Für Zusammenfassungen in Abläufen | E-15 |
| **Abschnittstitel** | 18/700. Statusgruppe 16/600 mit Icon 20, „(Anzahl)“, Tonfarbe | E-16 |
| **Vergleich** | Box, Spalten „Feld · Heute · Danach“. Der Wert, der am Ende gilt, ist 600 | E-17 |
| **Schlüssel/Wert** | `dl`, Schlüssel 13/600 `--muted`, Wert 14. Unter 480px untereinander | E-22 |
| **Aufklappbereich** | `details` als Box, Kopf ≥ 44, `expand_more` dreht sich beim Öffnen | E-21 |
| **Formularfeld** | md 44 / sm 36, r10, **16px**, Rand `--field-border`, Fokus mit Rand und 3px-Ring. Label 14/600 über dem Feld | E-10 |
| **Checkbox** | 22px, `accent-color: --accent-fill`, Zeile ≥ 44. Gruppe als Box, „Alle auswählen“ oben. Zustimmungs-Karte nur vor kritischen Datenvorgängen | E-18 |
| **Datei-Auswahl** | Button accent · md, darunter der Dateiname als Feld md, lange Namen mit „…“ | E-19 |
| **Fortschritt** | Hinweis `info`, `role="status"`, „Schritt n von m“, Balken 4px | E-24 |
| **Toast** | unten über der Navigation, r10, Icon `--yes`/`--no`. Erfolg 3,5 s, Fehler bleibt bis zum Antippen | E-24 |
| **Glocke mit Zähler** | Icon-Button ghost md im Kopfbereich, `--header-fg`, `notifications`, `aria-label` mit Anzahl. Zähler: Pille 20, 12/600, `--accent-fill`/`--on-accent`, Ring 2px `--header-bg`, ab 100 „99+“, bei 0 ausgeblendet. Blau, nicht Rot | E-33 |
| **Benachrichtigungsliste** | Listengruppe je Tagesgruppe „Heute / Gestern / Älter“ (16/600 `--text-soft`). Zeile: Symbol 24 im Ton, Text 14, Meta 13 `--muted`, Pfeil. Ungelesen: Punkt `--accent-fill`, Text 600, Fläche `--tone-info-bg`. „Alle als gelesen“: Button accent md mit `done_all` | E-33 |
| **Hinweis „Neu in KADAssist“** | Startseite unter der Begrüßung: Hinweis `info` mit `new_releases`, vor dem Titel das Etikett „Neu“ (Badge-Maße, gefüllt `--accent-fill`/`--on-accent`), Button **primary** md „Tour ansehen“ in voller Breite (der einzige primary der Startseite), Icon-Button ghost md `close` mit `aria-label`. Einmal je Gerät, bis zu einem Datum. Für Vereinsadmins oben unter „Mehr“; je Ort nur ein Hinweis | E-34, E-35, E-37 |
| **Technische Details** | nur Superadmin, Aufklappbereich, Monospace 12px, Badge „nur Superadmin“ `neutral` | E-21 |

## 5 · Dialoge

Container: Bottom Sheet `.modal`/`.modalbox`, r18 oben, Padding 16. Titel 18/700, optional Untertitel 13.

| Typ | Beispiele | ✕ oben | Fuß |
|---|---|---|---|
| **Formular / Aktion** | Spieler bearbeiten, Training anlegen, Einladen, Backup erstellen | ✔ | nur Hauptaktion, volle Breite |
| **Auswahl / Info** | Position wählen, Spielerkarte, Detailansichten | ✔ | kein Fuß |
| **Bestätigung** (`confirmDialog`) | Löschen, Absagen, Entfernen | ✘ | `[Abbrechen | Aktion]` nebeneinander, gleich breit, Aktion ggf. danger |
| **Ablauf** (mehrere Schritte) | Backup prüfen → Vorschau → Bereich → Bestätigen → Ergebnis | ✔, in Unterschritten zusätzlich Zurück-Pfeil links | gestapelt: Hauptaktion oben, darunter höchstens eine Navigation („Zurück zur Vorschau“) |

- Es gibt immer **genau einen** Weg, ohne Aktion zu schließen. ✕ und „Abbrechen“ erscheinen nie zusammen.
- **Keine** Browser-Dialoge (`confirm`, `prompt`, `alert`).
- Esc und Tippen außerhalb schließen. Der Fokus landet auf dem ersten Feld bzw. in Bestätigungen auf „Abbrechen“.

## 6 · Kritische Datenvorgänge (Backup, Wiederherstellung, Löschen)

1. **Vorschau vor Ausführung.** Was passiert, wird mit Zahlen und Bereichen gezeigt, bevor geschrieben wird.
2. **Sicherheitsaussage** in jeder Vorschau, jedem Abbruch und jeder Sperre: „Es wurde nichts geändert.“
3. **Bestätigung.** Bei normaler Tragweite reicht `confirmDialog`. Bei nicht rückgängig zu machenden Vorgängen über viele Einträge braucht es eine Zustimmungs-Karte, und der Button bleibt bis zum Häkchen deaktiviert (mit Grund, E-23).
4. **Ergebnis** immer als Ergebnis-Ansicht (E-14): Erfolg `success`, nicht ausgeführt `warning`, mit dem nächsten sinnvollen Schritt als einziger Hauptaktion.
5. Was **nicht** betroffen ist, wird ausdrücklich genannt (Hinweis `neutral`, z. B. „Nicht Teil dieser Wiederherstellung“).

## 7 · Icons

Es werden ausschließlich **Material Symbols Outlined** verwendet, über `materialIcon()`. Keine Textzeichen als Icon („+“, „×“, „›“, „✓“). Größen: 24 in Listen und Icon-Buttons md, 20 in Buttons, Hinweisen und Icon-Buttons sm, 18 in Meta-Zeilen. Die Farbe kommt vom Kontext oder von einer Ton-Klasse, nie inline.

**Pfeile (E-27):** Zurück immer `arrow_back_ios_new`, Vorwärts immer `arrow_forward_ios`. Die Namen sind verschieden, weil `arrow_back_ios` schief gezeichnet ist und es kein `arrow_forward_ios_new` gibt. Nicht `arrow_back`, `arrow_back_ios` oder `chevron_right` verwenden.

**Icon-Katalog (E-28).** Ein Symbol hat eine Bedeutung. Ein neues Symbol braucht erst einen Eintrag hier.

| Bedeutung | Symbol | Hinweis |
|---|---|---|
| Zurück | `arrow_back_ios_new` | E-27 |
| Weiter / öffnen (Karten, Zeilen) | `arrow_forward_ios` | E-27, Farbe `--chev`. Nur wenn sich eine andere Ansicht öffnet, **nicht** bei einer Auswahl (E-29) |
| Schließen | `close` | Dialog-Kopf E-08, Foto-Dialog |
| Hinzufügen | `add` | Icon-Button filled E-07 |
| Ausgewählt / Häkchen | `check` | auch im Auswahlknopf (B3) |
| Leistungsstufe | `star` gefüllt / leer | immer 4 Sterne über `levelStarsHtml()`, Farbe `--star`, 1,15 × Textgröße; die Stufe steht als Text daneben, Sterne sind für Screenreader ausgeblendet (B1) |
| Anwesend / Erfolg | `check_circle` | |
| Löschen | `delete` | Spieler, Foto, Termine |
| Bearbeiten | `edit_square` | Stift mit Kästchen |
| Aktionsmenü | `more_vert` | |
| Suche | `search` | |
| Sortierung | `sort` | |
| Notizen | `sticky_note_2` | |
| Ort | `location_on` | |
| Spieltag / Spielart | `emoji_events` | nicht `trophy` |
| Gegner | `shield_with_heart` | |
| Bestätigte Nominierung | `apparel` | nicht `how_to_reg` |
| Torwart | `front_hand` | Torwart-Kennzeichen: Kreis `--accent-fill`, Symbol `--on-accent`, kein „TW“ |
| Abwehr / Mittelfeld / Sturm | `shield` / `groups` / `sports_soccer` | Position unbekannt: `sports` |
| Linker Fuß / rechter Fuß / beidfüßig | `barefoot` / `barefoot` gespiegelt / `all_inclusive` | |
| Avatar ohne Foto | `account_circle` | Beim eigenen Konto stattdessen Initialen (E-38), ohne Namen `person` |
| Verein | `shield` | Platzhalter ohne Wappen und (E-38) Reiter „Verein“, vorher „Mehr“. Der Superadmin behält auf Plattformebene bis Schritt 2b „Mehr“ mit `more_horiz` |
| Foto hinzufügen / aufnehmen | `add_a_photo` / `photo_camera` | |
| Person / Konto | `person` | statt Emoji |
| Einstellungen | `settings` | statt Emoji |
| Mitglieder und Rollen | `manage_accounts` | |
| Backup erstellen | `download` | |
| Backup prüfen / einspielen | `upload` | |
| Benachrichtigungen | `notifications` | E-33: Glocke, leere Liste |
| Alle als gelesen | `done_all` | E-33 |
| Sperre | `block` | E-33 |
| Training / Spieltag abgesagt | `event_busy` | „Training absagen“, „Spiel absagen“, E-33. Nur diese Bedeutung |
| Termin verschoben / geändert | `edit_calendar` | E-33 |
| Vormerken (Nominierung, Sperrausgleich) | `event_available` | nicht `bookmark_add` (E-33) |
| Zurücknehmen (Vormerkung, Ausnahme) | `undo` | E-33 |
| Ereignisse erfasst | `flag` | E-33. `star` bleibt der Leistungsstufe |
| Spieler aufgenommen / ausgeschieden | `person_add` / `person_remove` | E-33, auch „Aus Verein entfernen“ und „Geplante Wechsel“: kommt / geht (E-37) |
| Neu in KADAssist | `new_releases` | E-34, E-37: Hinweis auf der Startseite und unter „Mehr“. Nur diese Bedeutung |
| Mannschaftswechsel | `sync_alt` | E24, Ergänzung zu E-28 (13.12.2026): Knopf „Spieler wechseln“, Wechsel-Hinweise auf der Spielerkarte |

Bewusst **nicht** genutzt: `recommend` (Kaderempfehlung, laut Deiner Entscheidung vom 11.12.2026).

## 8 · Theme

- Das Theme-Script löst „System“ in `light`/`dark` auf und folgt Gerätewechseln live (E-01).
- Komponenten brauchen im Normalfall **keine** eigene Dark-Regel, weil die Tokens umschalten.
- Neue Dark-Regeln nur mit `[data-theme="dark"]`. Nie `html:not([data-theme…])` und nie `@media (prefers-color-scheme)`.

## 9 · Sprache (E-25)

- Anrede **Du**, kurze Sätze, aktive Verben.
- **Keine** Projekt- und Technikbegriffe in Texten für normale Nutzer, z. B. AP-…, Manifest, Asset, ZIP, JSON, Supabase, Restore V1, Fehlercodes. Diese Begriffe gehören in die technischen Details (nur Superadmin).
- Buttons nennen die Aktion: „Speichern“, „Backup erstellen“, „Jetzt wiederherstellen“. Nie „OK“, nie ein Dateiformat.
- Fehlertexte sagen, **was passiert ist** und **was Du tun kannst**.
- Zahlen mit korrektem Singular/Plural. Datum `TT.MM.JJJJ`, Uhrzeit `HH:MM Uhr`.

## 10 · Neue Fälle und Änderungen

1. Fall beschreiben: Problem, betroffene Stellen, Vorschlag mit Tokens.
2. Vorher/Nachher bei 390px in Hell und Dunkel rendern (Werkzeug: `mockup/`).
3. Freigabe durch den Product Owner, dann als `E-xx` in `ENTSCHEIDUNGEN.md` eintragen und, falls nötig, Tokens ergänzen (`T-xx`).
4. Erst danach im Code umsetzen und dieses Dokument nachführen.

**Prüfliste für jede UI-Änderung**
- [ ] Nur Tokens, keine Hex-Werte, kein `!important`, keine Inline-Farben oder -Größen
- [ ] Vorhandene Komponente genutzt bzw. neue Entscheidung vorhanden
- [ ] Hell **und** Dunkel geprüft, bei 360px nichts abgeschnitten oder umgebrochen
- [ ] Antippflächen ≥ 44px, Felder 16px, `aria-label` an Icon-Buttons
- [ ] Dialogtyp nach §5, kein `confirm()`/`prompt()`
- [ ] Texte nach §9

## 11 · Umsetzung in der App (Reihenfolge)

E-01/E-02 → Tokens (T-01 + T-02) → E-06 → E-04 + E-23 → E-03 → E-05 → E-07 → E-10 + E-18 + E-19 → E-09 + E-12 + E-13 + E-15 + E-16 + E-17 + E-22 → E-08 + E-20 + E-14 + E-21 + E-24 → E-11 → E-25 (Texte).

Jeder Schritt wird zuerst in DEV umgesetzt und geprüft, mit einem Commit je Schritt. PROD folgt erst nach Deiner Freigabe. Den Fortschritt hält `ENTSCHEIDUNGEN.md` fest (Status ✅ Umgesetzt).
