# AP-BR02 – Receipt-/Attempt-Grundlage (DEV-Migrationspaket)

Stand: 04.12.2026  
Branch: `develop`  
Status: **In Supabase DEV erfolgreich ausgeführt; PROD unverändert**  
DEV-Projekt: `pzazqvvoruqnqhcorbwx` (Jugendmannschaft DEV)  
PROD-Projekt: `qdugtpzgefpswnnqbusd` (nicht verändert)

## 1. Zweck

Dieses Paket bereitet die persistente Grundlage für den serverseitigen Preview-Receipt und die idempotente Speicherung erfolgreich abgeschlossener Apply-Vorgänge vor. Es ist der erste Datenbank-Baustein des echten Restore-Executors, führt aber selbst noch keinen Restore aus.

## 2. Enthaltene Dateien

- Migration: `supabase/migrations/20261204063000_ap_br02_restore_receipt_attempt_foundation_dev.sql`
- Guarded Rollback: `supabase/rollback/20261204063000_ap_br02_restore_receipt_attempt_foundation_dev_rollback.sql`

Die Migration erzeugt das nicht exponierte Schema `ap_br02_private` und zwei Tabellen:

### `restore_receipts`

Bindet eine Vorschau an:
- `preview_id` (UUID)
- authentifizierten Actor (`actor_user_id`)
- Team-Scope und optional bestätigten Vereinskontext
- Paket-, Preview- und Ziel-Fingerprint (je 64-stelliger SHA-256-Hexwert)
- bestätigte sichere Skip-Konflikt-IDs
- Contract-, Package- und Snapshot-Version
- Status `issued|consumed|expired|revoked`
- Erstellungs-/Ablauf-/Verbrauchszeit

Die vorgesehene maximale Receipt-Laufzeit beträgt 15 Minuten.

### `restore_attempts`

Speichert ausschließlich erfolgreiche, atomar abgeschlossene Versuche:
- clientseitig erzeugte `attempt_id` als Idempotenzschlüssel
- exakte Bindung an Preview, Actor, Team, alle Fingerprints und Contract-Version
- datensparsames JSON-Ergebnis
- Insert-/Update-/Keep-/Skip-/Blocked-Zähler und Write-Zähler
- Commit-Zeit

Ein eindeutiger Preview-Schlüssel verhindert mehrere erfolgreiche Attempts für denselben Receipt. Ein zusammengesetzter FK verhindert, dass ein Attempt mit abweichendem Actor, Team oder Fingerprint an einen Receipt gebunden wird.

## 3. Sicherheits- und Transaktionsregeln

- Schema und Tabellen erhalten keine Rechte für `PUBLIC`, `anon`, `authenticated` oder `service_role`; RLS und FORCE RLS sind aktiviert, es gibt keine Client-Policies.
- Es gibt in dieser Migration absichtlich noch keine RPCs und keine Schreibberechtigung für App-/Clientrollen.
- Die späteren SECURITY DEFINER RPCs müssen `auth.uid()` verwenden, den tatsächlichen Team-/Vereins-/Superadmin-Kontext erneut prüfen, ein festes `search_path` besitzen und ausschließlich den eng begrenzten internen Zugriff ausführen.
- Receipt-Verbrauch, Fachdatenänderungen und erfolgreicher Attempt müssen innerhalb derselben PostgreSQL-Transaktion committen.
- Bei Fehlern muss die gesamte Transaktion zurückrollen. Ein fehlgeschlagener Attempt wird daher nicht dauerhaft in dieser Tabelle protokolliert; Failure-Logging ist eine getrennte Datenschutz-/Sicherheitsentscheidung.
- Ein erfolgreicher Retry gibt den gespeicherten Ergebnisbericht zurück und führt keine Writes erneut aus.
- V1 bleibt Team-Scope-only. Plattform- und Mehrteam-Restore sind nicht Bestandteil dieser Migration.

## 4. DEV-Preflight vor Ausführung

Read-only am 04.12.2026 geprüft:
- Schema `ap_br02_private` existiert noch nicht.
- Keine vorhandenen Receipt-/Attempt-Tabellen.
- `public.teams`, `public.clubs` und `auth.users` sind vorhanden.
- Berechtigungsfunktionen vorhanden:
  - `public.is_team_admin(uuid)`
  - `public.can_manage_club_context(uuid)`
  - `public.has_selected_team_context(uuid)`
  - `public.is_super_admin()`
- Diese Funktionen sind SECURITY DEFINER, Owner `postgres`, `search_path=pg_catalog, public`; `anon` hat kein EXECUTE, `authenticated` hat EXECUTE auf den Ein-Argument-Kontextfunktionen.

Die Prüfung der bestehenden Funktionen ersetzt nicht die spätere Apply-RPC-Security-Prüfung. Insbesondere muss der Superadmin-Plattformscope außerhalb von Team-Restore V1 behandelt werden; ein Team-Apply muss den ausdrücklich ausgewählten Teamkontext prüfen. Vereinsadmins müssen ihren bereits bestätigten Vereinskontext und die Teamzugehörigkeit nachweisen.

## 5. Ausführungs- und Release-Status

| Schritt | Status |
|---|---|
| SQL-Migration erstellt | Erledigt |
| Guarded Rollback erstellt | Erledigt |
| GitHub auf `develop` versioniert | Erledigt |
| SQL statisch geprüft | In Bearbeitung / kein DB-Ausführungstest |
| Supabase DEV Migration ausgeführt | **Nicht ausgeführt** |
| DEV Postflight | Offen |
| Receipt-Erstellungs-RPC | Offen |
| Apply-RPC | Offen |
| DEV-Apply-/Replay-/Rollbacktests | Offen |
| PROD-Migration | Nicht vorbereitet / nicht freigegeben |

Die ausdrückliche Nutzerfreigabe zur DEV-Ausführung wurde erteilt. Supabase bestätigte die erfolgreiche Ausführung; Ledger-Version: `20261204145315`. PROD bleibt vollständig unangetastet.

## 6. Rollback

Das Rollback-Skript löscht kein Schema mit `CASCADE`. Es bricht ab, wenn:
- nicht exakt die beiden erwarteten Tabellen vorhanden sind,
- Receipt- oder Attempt-Datensätze existieren,
- abhängige Funktionen erkannt werden.

Auch die Rollback-Ausführung benötigt eine separate ausdrückliche Freigabe. Bei vorhandenen Kontroll-/Auditdaten darf nicht automatisch gelöscht werden.

## 7. Offene technische Punkte vor Ausführung

1. SQL-Syntax und Constraint-Kompatibilität gegen eine isolierte PostgreSQL-Testinstanz oder kontrollierte DEV-Validierung prüfen.
2. Receipt-Fingerprint-Kanonisierung und gemeinsame Edge-/DB-Test-Fixtures festlegen; die Migration speichert Hashes, erzeugt sie aber nicht.
3. Exakte Conflict-ID-Referenzen und Contract-Version verbindlich an den bestehenden Preview-Plan anbinden.
4. Receipt-Erstellungs-RPC und Apply-RPC separat implementieren und sicherheitsprüfen.
5. Rollback-/Replay-/Fehlerfall-Tests vor einem realen Restore abschließen.

## 8. Quelltextnachweis

Die vollständigen versionierten SQL-Dateien sind die maßgebliche Release-Quelle:
- `supabase/migrations/20261204063000_ap_br02_restore_receipt_attempt_foundation_dev.sql`
- `supabase/rollback/20261204063000_ap_br02_restore_receipt_attempt_foundation_dev_rollback.sql`

Die Datenbankobjekte wurden ausschließlich in DEV angelegt. Keine Fachdaten oder Storage-Objekte verändert, kein Edge-Function-Deploy ausgeführt und kein PROD-System verändert.


## 9. Tatsächliche DEV-Ausführung und Postflight (04.12.2026)

- Nutzerfreigabe zur Ausführung erteilt.
- Supabase-Migration erfolgreich ausgeführt und registriert.
- Supabase-Ledger-Version: `20261204145315`; Name: `ap_br02_restore_receipt_attempt_foundation_dev`.
- Schema `ap_br02_private` und Tabellen `restore_receipts`, `restore_attempts` vorhanden.
- Beide Tabellen: 0 Zeilen.
- RLS=true und FORCE RLS=true auf beiden Tabellen; keine Policies.
- `anon`, `authenticated` und `service_role`: kein Schema-USAGE und kein SELECT/INSERT/UPDATE/DELETE auf den Tabellen.
- PK/FK-Beziehungen, Constraints und Kommentare im Postflight bestätigt.
- Keine Receipt-/Attempt-Datensätze erzeugt, keine Fachdaten-/Storage-Änderungen, keine RPCs und kein Edge-Function-Deploy.
- PROD unverändert; Rollback nicht ausgeführt.

**TTL-Detail:** Die ausgeführte DB-Migration verwendet `created_at DEFAULT now()` und `expires_at DEFAULT clock_timestamp() + 15 minutes`. Der CHECK begrenzt `expires_at` auf höchstens `created_at + 15 minutes`. Die spätere Receipt-RPC setzt deshalb `created_at` und `expires_at` explizit aus demselben Transaktionszeitpunkt und prüft dies mit einem Grenzfalltest.


## 10. Receipt-Erstellungs-RPC V1 vorbereitet (04.12.2026)

- SQL-Migration: `supabase/migrations/20261204160000_ap_br02_restore_receipt_issue_rpc_v1.sql`.
- Rollback: `supabase/rollback/20261204160000_ap_br02_restore_receipt_issue_rpc_v1_rollback.sql`.
- Statischer Deno-Test: `supabase/functions/ap-br02-restore-preview/receipt-rpc-migration_test.ts`.
- CI-Workflow um den statischen Migrationstest ergänzt.
- Implementiert sind eine private SECURITY DEFINER-Funktion und ein schmaler öffentlicher PostgREST-Wrapper.
- Actor wird ausschließlich über `auth.uid()` abgeleitet. Teamadmin-/Vereinsadmin-Scope wird mit vorhandenen DB-Funktionen und explizitem Clubkontext geprüft.
- EXECUTE ausschließlich für `authenticated` auf dem Wrapper; kein API-EXECUTE für `PUBLIC`, `anon` oder `service_role`; private Implementierung ohne API-EXECUTE-Grant.
- Receipt-TTL wird mit einem Transaktionszeitpunkt auf 15 Minuten gesetzt; identische aktive Receipt-Anfragen werden serialisiert/reused.
- Konfliktlisten müssen derzeit leer sein, weil stabile serverseitige Conflict-IDs in der Preview noch fehlen (fail-closed).
- **Nicht ausgeführt:** keine DEV-/PROD-Migration, kein RPC-Live-Test, kein Edge-Function-Deploy, keine Receipt-Daten.
- Fingerprints müssen vor Nutzung in Preview und Apply serverseitig kanonisch berechnet und erneut geprüft werden.
- CI-Ergebnis und kontrollierte SQL-Syntaxvalidierung stehen aus.


## 11. Korrektur der Club-Bindung in Receipt-RPC (04.12.2026)

Die read-only Constraint-Prüfung der bereits in DEV vorhandenen Receipt-Tabellen ergab, dass der bestehende Unique-Key und der passende zusammengesetzte FK `selected_club_id` nicht enthalten. Die RPC wurde deshalb auf einen kanonischen Wert umgestellt:

- `v_receipt_club_id := v_team_club` nach serverseitiger Auflösung von `teams.club_id`.
- Lookup, Insert und Rückgabewert verwenden ausschließlich diesen kanonischen Club-Anker.
- Der eingehende `p_selected_club_id` wird weiterhin für die Autorisierung des Vereinsadmins geprüft; ein falscher Clubkontext wird abgewiesen.
- Keine Änderung an bestehenden Tabellen, Constraints oder Daten nötig.

**Teststatus:** Der statische Test prüft die Normalisierung. CI Run #113 ist erfolgreich; DEV-Web-Deploy Run #2084 erfolgreich. Diese Nachweise belegen keine SQL-Syntax oder RPC-Laufzeit.

**Ausführung:** Die Receipt-RPC-Migration ist weiterhin **nicht ausgeführt**. Es wurden keine Funktionen angelegt, keine Daten geschrieben und keine Edge Function deployed. PROD unverändert.


## 14. DEV-Ausführung Receipt-Issue-RPC V1 (05.12.2026)

Die Migration 20261205045216_ap_br02_restore_receipt_issue_rpc_v1 wurde nach gesonderter Nutzerfreigabe erfolgreich in Supabase DEV ausgeführt.

### Postflight
- Private Funktion und öffentlicher Wrapper vorhanden.
- Beide SECURITY DEFINER, Owner postgres, search_path pg_catalog, public, ap_br02_private, auth.
- Private Funktion ACL: nur postgres EXECUTE.
- Öffentlicher Wrapper ACL: postgres und authenticated EXECUTE; PUBLIC, anon und service_role nicht berechtigt.
- restore_receipts und restore_attempts: RLS + FORCE RLS aktiv, jeweils 0 Zeilen.
- Kommentar zu selected_club_id stimmt mit kanonischem Team-Club-Anker überein.

### Abgrenzung
- Keine Receipt-Ausgabe durch Tests.
- Keine Fachdatenänderung.
- Kein Apply/Restore.
- PROD unverändert.
- Authentifizierte Teamadmin-/Vereinsadmin-Positiv-/Negativtests und Receipt-Reuse/TTL-Tests stehen noch aus.
- Rollback-Datei ist versioniert, nicht ausgeführt.
