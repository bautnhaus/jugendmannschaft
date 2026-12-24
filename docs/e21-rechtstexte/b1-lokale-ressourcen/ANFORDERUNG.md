# E21 Strang B – B1: Schriften und Bibliothek selbst ausliefern (Anforderung)

- **Stand:** 24.12.2026
- **Status:** Anforderung, Entwurf. Noch keine Änderung an der App.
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
