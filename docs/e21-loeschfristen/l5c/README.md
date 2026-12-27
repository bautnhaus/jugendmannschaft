# E21 / D07 – Paket L5c: Karten, Sterne und Sperren löschen

- **Status:** Entwurf, 27.12.2026. Lokal (PostgreSQL 16) grün in DEV- und PROD-Fassung. **Nicht in DEV, nicht in PROD.**
- **Frist:** 3 Monate nach Saisonende, höchstens 14 weitere Tage bis zur Löschung. Für die Saison 2026/2027 (Ende 30.06.2027): fällig ab 01.10.2027, gelöscht spätestens 14.10.2027. Ziel: Ende August 2027 in PROD.
- **Löscht nichts von selbst.** Erst Trockenlauf, dann Freigabe der Zahlen, dann der echte Lauf mit genau diesen Zahlen.

## Entscheidungen des Product Owners (27.12.2026)

| Nr. | Entscheidung |
|---|---|
| K1 | 3 Monate gelten für Sterne, Karten und Sperren **und** ihre Protokolle (bisher 3 Jahre) |
| K2 | Gelöscht wird erst nach dem Saisonabschluss. Sonst meldet der Lauf „unklar“ |
| K3 | Protokolle zum Saisonabschluss bleiben 3 Jahre; sie enthalten keine Spielerdaten |
| K4 | Enge Ausnahme vom Schreibschutz der Protokolle nur für diesen Lauf |
| K5 | Alte Trainings zeigen danach keine Karten und Sterne mehr |

## Was gelöscht wird

`training_behavior_events`, `training_suspensions`, `training_suspension_exceptions`, `matchday_early_suspension_resets` und die drei zugehörigen `*_audit`-Protokolle. Karte, Sperre, Ausnahme und Protokoll gehen nur gemeinsam. Eine Löschsperre für Spieler oder Mannschaft schützt den ganzen Zusammenhang.

**Es bleiben:** Trainings, Spieltage, gespeicherte Kaderempfehlungen (nur Reihenfolge), Nominierungs-Vormerkungen, Saisons und Saisonabschluss-Protokolle.

**Laufende Saison:** nicht betroffen. Gelbe Karten zählen je Saison, offene Sperren verfallen beim Abschluss, die Kaderempfehlung nutzt nur die laufende Saison.

## Aufruf (nur System, nach Freigabe)

```sql
select e21_private.retention_run_l5c();                                   -- Trockenlauf
select e21_private.retention_run_l5c(true, '<freigegebene Zahlen>'::jsonb); -- echter Lauf
```

| Zahl | Bedeutung |
|---|---|
| `*_3m` | fällige Einträge je Tabelle |
| `unklar_saison_nicht_abgeschlossen` | Frist um, aber die Saison ist noch offen: Vereinsadmin schließt sie ab |
| `unklar_saison_ohne_ende` | Saison ohne Enddatum: keine Frist möglich |
| `unklar_karte_sperre` | Karte und Sperre passen nicht zusammen: prüfen |

## Weitere Änderungen

- **L2-Trockenlauf:** zählt Karten und Sperren nicht mehr nach 3 Jahren, dafür das Abschluss-Protokoll des Vereins (`e04_club_season_closure_log`).
- **Wochenprüfung:** ruft L5c mit auf und schreibt dadurch 7 statt 6 Protokollzeilen.
- **Rückweg:** stellt alles genau wieder her. Nach einem echten Lauf wird er abgelehnt.

## Tests

`test/run.sh`: Teil A mit den echten E05-Migrationen und dem echten Saisonabschluss (E04 4a), Teil B mit der E21-Kette L1–L7 und Wochenprüfung. Fassung über `E04_VARIANT=dev|prod`. Die Umgebung braucht einen Superuser; die Datenbanken `l5c_a_*` und `l5c_b_*` werden neu angelegt.

**Nicht getestet:** die Vorschau der Wiederherstellung (Edge Function) mit echten gelöschten Karten; geprüft ist der Schutz in der Datenbank. Gehört in den DEV-Praxistest.

## Offen

- **Hinweis beim Saisonabschluss** in der App, dass Karten und Sterne 3 Monate nach Saisonende gelöscht werden: später entscheiden.
- **E04 Paket 5** ändert dieselben Tabellen nicht, kann aber die Vorprüfung berühren. Vor DEV die Reihenfolge abstimmen.
- **Juristisch zu prüfen:** ob 3 Monate genügen, wenn über eine Sperre gestritten wird (dafür gibt es die Löschsperre).

## Nächste Schritte (jeder mit eigener Freigabe)

1. Dateien nach `develop` hochladen, CI mit PostgreSQL 17.6.
2. DEV lesen, dann Migration in DEV, Kontrolle und Praxistest mit eigener Test-Mannschaft.
3. PROD mit Release-Plan.
