# E04 Paket 5a, 5b und 5c – PROD-Release-Plan (Saisonplanung und gesammelter Wechsel)

- **Stand:** 29.12.2026
- **Status:** **Abgeschlossen am 29.12.2026: P1 bis P9 erledigt, 5a, 5b und 5c in PROD** (App über Deploy PROD Lauf 52525666240, `main` = `4fd5744`). Offen bleibt die Information der Vereine und Eltern (Abschnitt 3, Punkt 1).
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
| Wochenprüfung mit 5c | 29.12.2026 in DEV durchgelaufen (Lauf 52512897891): fällig nein; „unklar“ bestand schon vor 5c |
| Kartentext T-40 | vom Product Owner am 29.12.2026 in DEV gesehen: „passt“ |
| Nicht in DEV geprüft | echter Löschlauf 5c (nur in den Datenbanktests) |

## 3. Bedingungen vor dem Start

1. **Datenschutz:** Vereine und Eltern haben die ergänzte Information, dass Trainer beider Mannschaften die Planung sehen (Konzept Abschnitt 4; Entwürfe 0.7 noch nicht veröffentlicht). Zuständig: Product Owner und E21-Chat. **29.12.2026, Product Owner:** „Unabhängig von den Texten mit prod Paket 5 starten“. P1 bis P6 laufen daher sofort. **Vor P8 entschieden (29.12.2026):** „App jetzt ausliefern, Doku pushen und Deploy PROD starten“. Empfehlung an den Product Owner: Die Vereinsadmins planen erst, wenn die Eltern informiert sind; die App erzwingt das nicht.
2. **Offene DEV-Punkte:** keine, erledigt am 29.12.2026.
3. **Umfang:** „Deploy PROD“ nimmt immer den ganzen `develop`-Stand mit. Umgekehrt nähme ein Deploy aus einem anderen Chat 5b mit.

**Bis P8 galt (seit 29.12.2026 erledigt):** Kein „Deploy PROD“ aus einem anderen Chat, ohne vorher 5b zu klären. Ohne 5a in PROD hätte der Knopf „Wechsel planen“ keine Funktion dahinter; mit 5a, aber ohne Bedingung 1 wäre die Planung zu früh sichtbar.

## 4. Ablauf (je Schritt eigene Freigabe)

| Schritt | Inhalt | Wer |
|---|---|---|
| P1 | Lesende Vorprüfung in PROD mit `docs/e04-paket-5a/vorpruefung.sql` (md5 `9e848117055e3ad1b4562a483824c7ef`). Erwartet: Voraussetzungen `true`, 5a nicht vorhanden, 6 Stellen geprüft, 0 Abweichungen. Dazu `docs/e04-paket-5c/vorpruefung_vor_5a.sql`: Voraussetzungen `true`, 5c nicht vorhanden, Wochenprüfung 1 Treffer. **Erledigt 29.12.2026** (DB-READ-2026-12-29-E04-25): alles wie erwartet | Claude |
| P2 | PROD-Dateien für 5a und 5c anlegen (Rumpf = DEV-Dateien) und den Testablauf damit in der PROD-Fassung wiederholen. **Erledigt 29.12.2026:** `supabase/migrations/20261229180000_e04_paket_5a_season_plan_prod.sql` (md5 `d5965ef4278a5b0eb4b7be630bda265f`) und `20261229181000_e04_paket_5c_plan_retention_prod.sql` (md5 `e327a87ca60ee1729ef10b0bf8d8146b`), Rückwege unter `supabase/rollback/` (md5 `fd36f47baad84a03a40e4e1ecdec105a`, `11b27b92a009ae76d84df1b9169434fd`); alle Prüfungen lokal mit diesen Dateien bestanden | Claude |
| P3 | Sicherung von PROD unmittelbar vor P4. **Erledigt 29.12.2026** | Product Owner |
| P4 | 5a einspielen, lesende Nachkontrolle wie in DEV. **Erledigt 29.12.2026:** Ledger `20261229123232`, Nachkontrolle wie erwartet (DB-MIG-2026-E04-5A-PROD) | Claude |
| P5 | Lesende Vorprüfung 5c (`docs/e04-paket-5c/vorpruefung.sql`, md5 `d029f95edc30feee1ee62a8ca5bd79f9`), dann 5c einspielen. **Erledigt 29.12.2026:** Ledger `20261229125635` (DB-MIG-2026-E04-5C-PROD) | Claude |
| P6 | Lesende Nachkontrolle 5c (`docs/e04-paket-5c/nachkontrolle.sql`). **Erledigt 29.12.2026:** wie erwartet | Claude |
| P7 | Bedingung 1 bestätigen; `main..develop` direkt vorher prüfen; Rückweg auf den aktuellen `main` festhalten. **Erledigt 29.12.2026:** App-Commits nur `6f49f80` und `7c1f817`. Rückweg: „Rollback PROD“ auf `b8ac9eb`. Bedingung 1 ist nicht erfüllt; der Product Owner hat trotzdem ausliefern lassen (Abschnitt 3) | Product Owner, Claude |
| P8 | „Deploy PROD“. **Erledigt 29.12.2026:** Lauf 52525666240 erfolgreich, `main` = `4fd5744` | Claude |
| P9 | Sichtprüfung: Bereich „Saisons“ zeigt „Wechsel für … planen“, sobald die nächste Saison angelegt ist; Mannschaft, Spieler und Kader wie gewohnt. **Bestanden 29.12.2026** („Sichtprüfung passt“) | Product Owner |

Stand vor P8 (29.12.2026): `main` = `b8ac9eb`. In `main..develop` ändern nur `6f49f80` und `7c1f817` (beide E04 Paket 5) die App.

## 5. Rückwege

- **5b:** „Rollback PROD“ auf den in P7 festgehaltenen `main`. Nimmt auch andere Änderungen desselben Deploys zurück.
- **5c:** eigener Rückweg, nur vor dem ersten echten Löschlauf.
- **5a:** eigener Rückweg, nur solange nichts geplant oder ausgeführt ist.
- Reihenfolge: 5b, dann 5c, dann 5a.

## 6. Risiken

- **Gesammelter Wechsel:** verfallene Zusagen und Nominierungen kommen nicht zurück. Vorschau und Häkchen schützen vor Versehen.
- **Abbruch der Verbindung während der Ausführung:** Die App lädt den Stand neu, kann die Fotos dann aber nicht nachziehen.
- **Trainer-Karte:** zeigt den Stand beim Laden der App oder Mannschaft.

## 7. Nachtrag: Touren und Hinweise (E-37)

Seit 29.12.2026 in DEV (`39a56c0`), auf dem iPhone in DEV geprüft („DEV-Test passt“). Keine Datenbankänderung. Einzelheiten: `docs/design-system/ENTSCHEIDUNGEN.md` (E-37).

| Schritt | Inhalt | Stand |
|---|---|---|
| N1 | Symbole in „Geplante Wechsel“ und Tour-Seiten `neu/saisonplanung.html`, `neu/geplante-wechsel.html`. Gehen mit dem nächsten „Deploy PROD“ mit, auch wenn ein anderer Chat es startet | offen |
| N2 | Neue Hinweise in PROD einschalten: in `index.html` `const SEASON_NEWS_ENABLED=true;`. Erst wenn die Datenschutztexte veröffentlicht und die Eltern informiert sind; braucht eine eigene Freigabe und ein eigenes „Deploy PROD“ | offen |
| N3 | Sichtprüfung in PROD: Vereinsadmin unter „Mehr“, Trainer mit geplanten Wechseln auf der Startseite | offen |

Zieht sich N2 bis nach dem 30.09.2027 hin, vorher das Datum `until` der beiden Hinweise anpassen.
