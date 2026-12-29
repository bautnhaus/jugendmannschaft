# E04 Paket 5c – Löschfristen der Saisonplanung

- **Status (29.12.2026):** **In DEV ausgeführt am 29.12.2026 (Ledger `20261229113049`, DB-MIG-2026-E04-5C) und in PROD am 29.12.2026 (Ledger `20261229125635`, DB-MIG-2026-E04-5C-PROD).** Lokal (PostgreSQL 16) grün in DEV- und PROD-Fassung, CI (PostgreSQL 17.6) grün (Lauf 52493963283).
- **Anlass:** Vorgaben aus D07 vom 27.12.2026, die in 5a und 5b fehlten (Technikkonzept Paket 5, Abschnitt 4).
- **Entscheidungen (29.12.2026):** T-39 A (jetzt, zusammen mit 5a und 5b nach PROD), T-40 A (Satz auf der Trainer-Karte).
- **Löscht nichts von selbst.** Erst zählen, dann Freigabe der Zahlen, dann der echte Lauf mit genau diesen Zahlen.

## Was gelöscht wird

| Daten | Frist | Zahl im Lauf |
|---|---|---|
| Geplante, nie ausgeführte Wechsel | 3 Monate nach Ende der geplanten Saison, auch wenn sie nie abgeschlossen wird | `geplante_wechsel_3m` |
| Protokoll der Sammelwechsel (nur Anzahlen, keine Spielernamen) | 12 Monate nach der Ausführung | `sammelwechsel_protokoll_12m` |

Eine Löschsperre schützt den Eintrag: Spieler und beide Mannschaften bei der Planung, Konto und beteiligte Mannschaften beim Protokoll. Ausgeführte Wechsel stehen weiter im Wechselprotokoll (E24).

**Unverändert (5a):** Nach der Ausführung und beim Saisonabschluss verschwindet die Planung sofort.

## Weitere Änderungen

- **Schreibschutz des Protokolls:** Ausnahme nur für die Zeilen des Löschlaufs, nur in dessen Vorgang.
- **Saison löschen:** Eine Saison mit ausgeführten Wechseln bleibt unlöschbar, auch wenn das Protokoll schon weg ist. Dafür gibt es einen Merker ohne Personendaten (`e21_private.e04_executed_seasons`).
- **Wochenprüfung (E21):** zählt beide Fristen mit und schreibt dadurch eine Protokollzeile mehr. Die Reihenfolge zu E21 L5c ist egal; getestet in beiden Richtungen.
- **Rückweg:** stellt alles genau wieder her, muss vor dem Rückweg von 5a laufen und wird nach einem echten Löschlauf abgelehnt.
- **App (T-40):** Auf der Trainer-Karte steht zusätzlich „Bitte behandle diese Planung vertraulich.“ Bild: `T40_vertraulich_vorher_nachher.png`.

## Aufruf (nur System, nach Freigabe)

```sql
select e21_private.retention_run_e04_plan();                                    -- nur zählen
select e21_private.retention_run_e04_plan(true, '<freigegebene Zahlen>'::jsonb); -- echter Lauf
```

## Tests

`E04_VARIANT=dev|prod bash docs/e04-paket-5c/test/run.sh` (PG-Umgebungsvariablen mit Superuser; legt `e04_5c_a_*` und `e04_5c_b_*` neu an). Teil A: alle 5a-Prüfungen, danach 21 Einzelprüfungen zu 5c. Teil B: echte E21-Kette mit Wochenprüfung und L5c.

**DEV (29.12.2026):** Wochenprüfung mit 5c läuft durch (Lauf 52512897891: fällig nein, unklar ja; „unklar“ bestand schon vor 5c). Kartentext T-40 vom Product Owner in der App gesehen: „passt“. Ein echter Löschlauf wurde nur in den Tests ausgeführt.

## Nächste Schritte (jeder mit eigener Freigabe)

1. D07-Vermerk „Noch nicht umgesetzt“ im E21-Chat anpassen lassen.
2. PROD zusammen mit 5a und 5b: `docs/prod-release/E04_PAKET_5_PROD_RELEASE_PLAN_2026-12-29.md`.
