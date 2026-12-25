# E21 Strang B – B1: Schriften und Bibliothek selbst ausliefern (Anforderung)

- **Stand:** 24.12.2026
- **Status:** Freigegeben am 24.12.2026 („Ja“, mit den Vorschlägen B1-F1 bis B1-F3). Umgesetzt auf `develop` am 24.12.2026, siehe Abschnitt 7. **DEV-Praxistest bestanden am 24.12.2026** (Product Owner: „Scheint alles gut zu sein“). **In PROD seit 24.12.2026** (Deploy PROD Lauf 51671136750, mit E04 Paket 3; Sichtprüfung P6 bestanden), siehe Abschnitt 8.
- **Grundlage:** Entscheidung B-F6 A des Product Owners vom 24.12.2026 (`docs/legal/STRANG_B_BESTANDSAUFNAHME_2026-12-24.md`), Befund T02 des Prüfberichts vom 17.11.2026, `docs/legal/OFFENE_PUNKTE_RECHT.md` Abschnitt 5.

## 1. Ziel

Beim Öffnen von KADAssist sollen keine Daten mehr an Google Fonts oder jsDelivr gehen. Alle Dateien, die die App zum Starten braucht, kommen von `kadassist.de` selbst. Für die Nutzer ändert sich sichtbar nichts.

## 2. Ist-Stand (`index.html` auf `develop`)

| Was | Woher heute | Wofür |
|---|---|---|
| Symbolschrift „Material Symbols Outlined“ | `fonts.googleapis.com` (Stil) und `fonts.gstatic.com` (Schriftdatei), dazu 2 `preconnect`-Hinweise | alle Symbole der App (196 Stellen, Namen teils erst zur Laufzeit gesetzt über `materialIcon()`) |
| Supabase-Bibliothek `@supabase/supabase-js@2` | `cdn.jsdelivr.net` (`+esm`) | Anmeldung, Datenbank, Dateien. Die Version ist nicht festgelegt: Es lädt immer die neueste 2.x. |
| Textschrift | keine externe; `--font-sans` aus den Tokens | – |
| Vorbild im Projekt | `vendor/zipjs/2.25.0/` mit `LICENSE` und `PROVENANCE.md` (AP-BR02) | – |

## 3. Anforderungen

| Nr. | Anforderung |
|---|---|
| A-01 | Die Symbolschrift liegt im Repository unter `vendor/` (feste Version, Lizenzdatei, Herkunft und Prüfsumme in `PROVENANCE.md`) und wird von dort geladen. |
| A-02 | Alle Symbole sehen aus wie bisher, in Hell und Dunkel, auch gefüllte Symbole (`FILL`), Größen 18/20/24. |
| A-03 | Die Supabase-Bibliothek liegt mit **fester Version** unter `vendor/` (Lizenz, Herkunft, Prüfsumme) und wird von dort geladen. Die Version wird bei der Umsetzung festgelegt und dokumentiert. |
| A-04 | In `index.html` gibt es danach keinen Verweis mehr auf `fonts.googleapis.com`, `fonts.gstatic.com` oder `cdn.jsdelivr.net`. |
| A-05 | Der Offline-Speicher (`sw.js`) berücksichtigt die neuen Dateien; die Cache-Version wird erhöht, damit alte Geräte die neue Fassung bekommen. |
| A-06 | Die Seite `docs/dev-tests/` und andere Testseiten sind nicht betroffen; `jugendmannschaft_kader_v4.html` (Altdatei) wird nicht geändert. |
| A-07 | Keine Änderung an Datenbank, Supabase-Einstellungen, Edge Functions, DNS oder Texten der App. |

## 4. Akzeptanzkriterien (Praxistest in DEV, `https://dev.kadassist.de`)

| Nr. | Prüfung | Erwartet |
|---|---|---|
| AK-01 | App öffnen, anmelden, durch Dashboard, Spieler, Training, Spieltag und Mehr klicken | alles funktioniert wie vorher, alle Symbole sichtbar |
| AK-02 | Hell und Dunkel umschalten | Symbole richtig in beiden Farbschemata |
| AK-03 | Spielerfoto ansehen, Profil bearbeiten, Sicherung erstellen (bestehende Funktionen mit Supabase) | funktioniert |
| AK-04 | Automatische Prüfung der geladenen Adressen (Browser-Test durch Claude) | keine Anfrage an Google- oder jsDelivr-Server |
| AK-05 | Auf einem Gerät, das die App schon kannte, neu laden | neue Fassung erscheint, Symbole sichtbar |

## 5. Offene Punkte für das Technikkonzept

| Nr. | Frage | Vorschlag |
|---|---|---|
| B1-F1 | Ganze Symbolschrift oder nur die genutzten Symbole? | Ganze Schrift. Symbolnamen werden teils erst zur Laufzeit gesetzt; ein Ausschnitt könnte Symbole fehlen lassen. Nachteil: größere Datei (wenige MB, einmalig, danach im Cache). |
| B1-F2 | Welche Supabase-Version? | Die zur Umsetzung neueste 2.x, die DEV heute schon lädt; danach Updates nur bewusst. |
| B1-F3 | Bezugsquelle der Dateien | Offizielle npm-Pakete (Symbolschrift von Google, Apache-2.0; `@supabase/supabase-js`, MIT), Prüfsumme festhalten. |

## 6. Ablauf

1. Diese Anforderung freigeben.
2. Technikkonzept mit B1-F1 bis B1-F3 (kurz).
3. Umsetzung auf `develop`, automatische Prüfung (AK-04), Bereitstellung in DEV.
4. Praxistest in DEV durch den Product Owner (AK-01 bis AK-03, AK-05).
5. PROD nach Freigabe (App-Release über „Deploy PROD“).

Danach kann der Datenschutztext (B2) ohne Google Fonts und jsDelivr geschrieben werden. Ob danach noch etwas zu erklären ist (z. B. GitHub Pages), bleibt Teil von B2.

## 7. Umsetzung (24.12.2026)

- **Symbolschrift:** `vendor/material-symbols/v391/`
  - Enthält die Schriftdatei, `LICENSE` (Apache-2.0) und `PROVENANCE.md`.
  - Es ist genau die Datei, die Google Fonts bisher für die App ausgeliefert hat (v391, eine variable Schrift für alle Achsen). B1-F1 ist damit erfüllt: die ganze Schrift.
  - In `index.html` ersetzt ein eigener `@font-face`-Block die 3 Google-Zeilen.
- **Supabase-Bibliothek:** `vendor/supabase-js/2.121.0/`
  - Enthält `supabase.js`, das offizielle Browser-Bündel aus npm, dazu `LICENSE` (MIT) und `PROVENANCE.md`.
  - B1-F2 und B1-F3 sind damit erfüllt.
  - Geladen wird es per `<script>` vor dem App-Modul. Die App nimmt `createClient` aus `window.supabase`. Sonst bleibt der Code unverändert.
- **A-05 (`sw.js`):** Keine Änderung nötig. Die App registriert keinen Service Worker: In `index.html` und den anderen App-Dateien gibt es kein `serviceWorker.register`. `sw.js` ist also nicht aktiv. Das hatte schon der Prüfbericht vom 17.11.2026 festgestellt.
- **Design System:** keine sichtbare Änderung, keine neuen Farben oder Größen. Die Prüfliste nach §10 ist für eine Änderung ohne Oberfläche nicht einschlägig. Hell und Dunkel werden im Praxistest geprüft (AK-02).
- **Automatische Prüfung (AK-04, lokal, Chromium 390 px):**
  - App über einen lokalen Server geöffnet, alle fremden Adressen gesperrt und mitgeschrieben.
  - Ergebnis: **0 Anfragen an fremde Server**, keine Fehler in der Konsole, Anmeldeseite sichtbar.
  - Supabase-Bibliothek vorhanden (`createClient` ist eine Funktion).
  - Symbolschrift geladen: Das Symbol `calendar_month` ist 24 px breit, wird also als Symbol gezeichnet und nicht als Text.
- **Bereitstellung DEV:** Jeder Push auf `develop` startet automatisch „Deploy DEV“ (`dev.kadassist.de`).

## 8. PROD

- Der App-Stand auf `develop` enthält neben B1 auch **E04 Paket 3b** (Bereich „Saisons“, Commit `ff018ef`). Dafür braucht es die Datenbank von E04 Paket 3a, und die ist bisher nur in DEV.
- „Deploy PROD“ bringt immer den ganzen `develop`-Stand nach PROD. **B1 geht deshalb gemeinsam mit dem PROD-Release von E04 Paket 3** live, nicht vorher.
- B1 braucht in PROD keine Datenbank-, Supabase- oder DNS-Änderung.
- Nach dem Release kurz prüfen: In PROD erscheinen die Symbole, und die Anmeldung klappt.

**Stand PROD (25.12.2026 nachgetragen):** B1 ist **seit 24.12.2026 in PROD**. Es ging zusammen mit E04 Paket 3 über „Deploy PROD“ live (Lauf 51671136750, `main` = `132fad3`). Die Sichtprüfung in PROD hat der Product Owner bestanden: „Anmeldung und Symbole wie gewohnt“ (Schritt P6 in `docs/prod-release/E04_PAKET_3_PROD_RELEASE_PLAN_2026-12-24.md`). Keine Datenbank-, Supabase- oder DNS-Änderung.
