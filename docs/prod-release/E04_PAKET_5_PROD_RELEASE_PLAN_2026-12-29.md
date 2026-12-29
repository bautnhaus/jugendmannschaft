# E04 Paket 5a, 5b und 5c – PROD-Release-Plan (Saisonplanung und gesammelter Wechsel)

- **Stand:** 29.12.2026
- **Status:** **Entwurf. Nichts in PROD ausgeführt.** Jeder Schritt braucht eine eigene Freigabe.
- **Ziel:** Mitte April 2027, spätestens Ende April 2027. Ausführung der Wechsel ab 01.07.2027.
- **PROD-Projekt:** `qdugtpzgefpswnnqbusd`. DEV: `pzazqvvoruqnqhcorbwx`.
- **Grundlage:** `docs/E04_TECHNIKKONZEPT_PAKET_5_SAISONPLANUNG.md`, READMEs in `docs/e04-paket-5a/`, `5b/`, `5c/`.
- **Nicht Teil dieses Plans:** der erste echte gesammelte Wechsel in PROD (durch den Vereinsadmin in der App).

## 1. Umfang

| Teil | Inhalt | Wirkung für Nutzer |
|---|---|---|
| Datenbank 5a | Planung, Vorschau, Ausführung, Protokoll; Mannschaft mit aktiven Spielern nicht stilllegbar | ohne 5b nur: Deaktivieren mit aktiven Spielern wird abgelehnt |
| Datenbank 5c | Löschfristen (D07), Wochenprüfung zählt mit | keine |
| App 5b | Planen und Ausführen im Bereich „Saisons“; Karte „Geplante Wechsel“ für Trainer mit Hinweis „vertraulich“ | Vereinsadmin kann planen, Trainer sehen die Planung ihrer Mannschaft |
| Edge Functions | – | keine |

## 2. DEV-Nachweise

| Nachweis | Ergebnis |
|---|---|
| 5a | Lokal und CI grün; DB-MIG-2026-E04-5A, Ledger `20261227125210`; Nachkontrolle bestanden |
| 5b | 248 Prüfungen; Praxistest vom Product Owner am 29.12.2026 als bestanden gemeldet (DB-DATA-2026-E04-5B-DEV) |
| 5c | Lokal und CI grün (Lauf 52493963283); DB-MIG-2026-E04-5C, Ledger `20261229113049`; Nachkontrolle bestanden |
| Noch offen in DEV | Wochenprüfung einmal echt starten; Kartentext T-40 auf dem iPhone ansehen |

## 3. Bedingungen vor dem Start

1. **Datenschutz:** Vereine und Eltern haben die ergänzte Information, dass Trainer beider Mannschaften die Planung sehen (Konzept Abschnitt 4; Entwürfe 0.7 noch nicht veröffentlicht). Zuständig: Product Owner und E21-Chat.
2. **Offene DEV-Punkte** aus Abschnitt 2 sind erledigt.
3. **Umfang:** „Deploy PROD“ nimmt immer den ganzen `develop`-Stand mit. Umgekehrt nähme ein Deploy aus einem anderen Chat 5b mit.

**Bis P8 gilt daher:** Kein „Deploy PROD“ aus einem anderen Chat, ohne vorher 5b zu klären. Ohne 5a in PROD hätte der Knopf „Wechsel planen“ keine Funktion dahinter; mit 5a, aber ohne Bedingung 1 wäre die Planung zu früh sichtbar.

## 4. Ablauf (je Schritt eigene Freigabe)

| Schritt | Inhalt | Wer |
|---|---|---|
| P1 | Lesende Vorprüfung in PROD mit `docs/e04-paket-5a/vorpruefung.sql` (md5 `9e848117055e3ad1b4562a483824c7ef`). Erwartet: Voraussetzungen `true`, 5a nicht vorhanden, 6 Stellen geprüft, 0 Abweichungen | Claude |
| P2 | PROD-Dateien für 5a und 5c anlegen (Rumpf = DEV-Dateien) und den Testablauf damit in der PROD-Fassung wiederholen | Claude |
| P3 | Sicherung von PROD unmittelbar vor P4 | Product Owner |
| P4 | 5a einspielen, lesende Nachkontrolle wie in DEV | Claude |
| P5 | Lesende Vorprüfung 5c (`docs/e04-paket-5c/vorpruefung.sql`, md5 `d029f95edc30feee1ee62a8ca5bd79f9`), dann 5c einspielen | Claude |
| P6 | Lesende Nachkontrolle 5c (`docs/e04-paket-5c/nachkontrolle.sql`) | Claude |
| P7 | Bedingung 1 bestätigen; `main..develop` direkt vorher prüfen; Rückweg auf den aktuellen `main` festhalten | Product Owner, Claude |
| P8 | „Deploy PROD“ | Claude |
| P9 | Sichtprüfung: Bereich „Saisons“ zeigt „Wechsel für … planen“, sobald die nächste Saison angelegt ist; Mannschaft, Spieler und Kader wie gewohnt | Product Owner |

Stand 29.12.2026: `main` = `b8ac9eb`. In `main..develop` ändern nur `6f49f80` und `7c1f817` (beide E04 Paket 5) die App.

## 5. Rückwege

- **5b:** „Rollback PROD“ auf den in P7 festgehaltenen `main`. Nimmt auch andere Änderungen desselben Deploys zurück.
- **5c:** eigener Rückweg, nur vor dem ersten echten Löschlauf.
- **5a:** eigener Rückweg, nur solange nichts geplant oder ausgeführt ist.
- Reihenfolge: 5b, dann 5c, dann 5a.

## 6. Risiken

- **Gesammelter Wechsel:** verfallene Zusagen und Nominierungen kommen nicht zurück. Vorschau und Häkchen schützen vor Versehen.
- **Abbruch der Verbindung während der Ausführung:** Die App lädt den Stand neu, kann die Fotos dann aber nicht nachziehen.
- **Trainer-Karte:** zeigt den Stand beim Laden der App oder Mannschaft.
