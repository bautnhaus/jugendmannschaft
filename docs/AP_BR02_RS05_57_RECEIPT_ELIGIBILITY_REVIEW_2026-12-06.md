# AP-BR02 – RS05.57 Receipt-Eligibility / Restore-V1 Integrationsprüfung (06.12.2026)

- Branch: `develop`
- Prüfart: read-only Code-/Dokumentationsanalyse
- PROD: unverändert
- Supabase DEV-Daten: unverändert
- Keine SQL-/Schemaänderung, kein Deploy, keine Receipt-Ausgabe, kein Apply/Restore.

## 1. Ausgangslage

RS05.55 und RS05.56 sind abgeschlossen:
- Audit-Historie wird bei Disziplin-Backups automatisch exportiert.
- DEV-Paketprüfung bestätigt 29 Datentabellen, 5 Assets / 465,7 KB und 107 Audit-Datensätze.
- Restore-Preview bestätigt 73 KEEP, 711 BLOCKED, 0 Konflikte, 0 manuelle Prüfung und 0 Deletes.
- Alle vier Audit-Tabellen bleiben BLOCKED.
- Die synthetische Sicherheitsregression sowie der read-only Browserlauf sind PASS.

## 2. Receipt-Pfad – Befund im aktuellen Code

### 2.1 Preview-Handler

Datei: `supabase/functions/ap-br02-restore-preview/index.ts`

Der Handler:
1. validiert Manifest und Scope;
2. authentifiziert und autorisiert vor privilegierten Target-SELECTs;
3. liest die vollständige ausgewählte Ziel-/Parent-Closure;
4. validiert Backup-Parent- und Team-Ancestry;
5. berechnet Restore-Plan und Fingerprints;
6. ruft `canIssuePreviewReceipt` auf;
7. ruft bei positiver Eligibility die bereits in DEV vorhandene RPC `ap_br02_issue_restore_preview_receipt_v1` auf.

Der Handler übergibt Package-Version 1 und Snapshot-Version 17. Die DEV-Migration `20261205182000_ap_br02_restore_receipt_snapshot_v17_dev.sql` setzt den Receipt-Versionsgate ebenfalls auf Snapshot 17.

### 2.2 Aktuelle Eligibility-Regeln

Datei: `supabase/functions/ap-br02-restore-preview/restore-preview-fingerprint.ts`

`canIssuePreviewReceipt` verlangt aktuell gleichzeitig:
- Preview `read_only_ready` und vollständig;
- Row-Plan `ready` oder `manual_review`, oder ausschließlich bekannte `TABLE_NOT_IN_CORE_V1_WRITE_SCOPE`-Blockaden;
- keine Konflikte;
- `actorGate === "not_applicable"`;
- `assetsGate === "not_selected"`.

Die 711 bekannten Write-Scope-Blockaden sind daher nicht automatisch ein Receipt-Hindernis, sofern jede Blockade mit genau dem erwarteten Grund im Row-Plan enthalten ist.

### 2.3 Sicherer konkreter Befund für das zuletzt geprüfte Backup

Das vom Nutzer bestätigte Backup enthält die Kategorie `files_images`. Der Handler setzt bei ausgewählten Assets:
`assets_gate = "deferred_not_restored_or_verified_by_preview"`.

Da die Eligibility ausschließlich `assetsGate === "not_selected"` akzeptiert, ist die Receipt-Ausstellung für genau dieses Backup derzeit **sicher ausgeschlossen**, auch wenn der restliche Preview-Plan vollständig und konfliktfrei ist.

Zusätzlich scannt der Handler Actor-Felder (`ACTOR_FIELDS`, einschließlich `user_id`) in sämtlichen ausgewählten Backup-Tabellen und setzt bei vorhandenen UUIDs:
`actor_gate = "manual_review_required_no_user_lookup"`.

Dieser Scan umfasst auch Tabellen, die außerhalb des Core-V1-Write-Scopes liegen, darunter `training_trainers` und `matchday_trainers`. Da diese Tabellen vollständig BLOCKED sind und nicht in den Apply übernommen werden, kann diese pauschale Actor-Prüfung die Receipt-Ausstellung zusätzlich verhindern. Ob die konkreten sechs Trainer-Zuordnungszeilen tatsächlich nicht-null Actor-UUIDs enthalten, ist aus der vom Nutzer übermittelten Paketübersicht allein nicht ablesbar; der Codepfad ist aber eindeutig.

### 2.4 UI zeigt Receipt-Ergebnis derzeit nicht

Datei: `index.html`

Der Browser prüft `status`, `complete` und `write_count === 0` und zeigt danach die Restore-Plan-Zähler. Die UI liest bzw. rendert weder `receipt` noch `receipt_error`.

Folge: Eine vollständig erfolgreiche read-only Vorschau kann ohne Receipt enden, ohne dass der Nutzer den Grund in der Oberfläche sieht. Der erfolgreiche Browser-Preview-Nachweis ist deshalb kein Beleg für eine erfolgreich ausgestellte Receipt-ID.

## 3. Weitere Dokumentationsabweichung

Die Datei `docs/AP_BR02_RESTORE_COVERAGE_MATRIX_V1.md` beschreibt noch den früheren Exportumfang von 25 Datenbanktabellen und snapshot-v16-Grundlagen. Der aktuelle Export umfasst nach RS05.55 29 Tabellen und Snapshot v17 einschließlich der vier Audit-Tabellen.

Die Matrix ist in ihrer V1-Kernaussage weiterhin nützlich (sechs Core-Tabellen, übrige Tabellen BLOCKED), aber die Export-Coverage-/Kategorieliste und Versionsbezüge müssen auf den aktuellen Stand gebracht werden, bevor sie als verbindliche Gesamtübersicht verwendet wird.

## 4. Empfohlener nächster Schritt – RS05.58

Vor einer Apply-RPC-Implementierung muss ein expliziter Receipt-Eligibility-Vertrag für den begrenzten DB-only Restore V1 beschlossen und getestet werden.

### A. Assets

Produkt-/Sicherheitsentscheidung erforderlich:
- Option 1: Receipt nur ausstellen, wenn `files_images` nicht ausgewählt wurde. Dann muss die UI klar erklären, dass ein DB-only Restore ein Backup ohne Assets voraussetzt.
- Option 2: Receipt für einen ausdrücklich bestätigten DB-only Restore ausstellen, obwohl Assets im Paket enthalten sind. Dann muss der Receipt-Fingerprint das vollständige Paket binden, der Receipt/Preview-Bericht die Assets ausdrücklich als **nicht wiederhergestellt** ausweisen und Apply diese Kategorie unveränderlich ignorieren. Keine Storage-Writes in V1.

Eine stillschweigende Auslassung von Assets ist nicht zulässig.

### B. Actor-Referenzen

- Actor-IDs in Tabellen, die vollständig BLOCKED sind und nicht in den Apply gelangen, dürfen die Eligibility nicht pauschal verhindern, sofern deren Daten vollständig als BLOCKED angezeigt und nie importiert werden.
- Actor-Referenzen in tatsächlich schreibbaren Core-Zeilen müssen weiterhin fail-closed geprüft werden.
- Keine Profile-/Auth-User-Abfrage anhand beliebiger Backup-IDs; kein Actor-Remapping und keine Anlage von Benutzern.

### C. UI / Nachweis

- Receipt-Ausstellung und Ablehnung müssen sichtbar dargestellt werden.
- Bei Erfolg: Receipt-ID, Ablaufzeit (15 Minuten), gebundener Teamkontext und Hinweis „noch keine Änderungen“.
- Bei Ablehnung: stabiler, nutzerverständlicher Grund; Preview bleibt read-only.
- Browser-Regression für das reale 29-Tabellen-/5-Asset-Backup muss zeigen, ob Receipt erwartungsgemäß ausgestellt oder aufgrund einer ausdrücklich gewählten Regel abgelehnt wird.

### D. Tests

- Eligibility-Tests für bekannte 711 Write-Scope-Exclusions einschließlich aller vier Audit-Tabellen.
- Assets ausgewählt / nicht ausgewählt.
- Actor-IDs nur in BLOCKED-Tabellen vs. Actor-Referenz in einer schreibbaren Zeile.
- Konflikt, unerwartete Blockade, unvollständige Preview und stale target bleiben fail-closed.
- Receipt-RPC: Berechtigung, Team-/Club-Kontext, TTL, Reuse und Versionsbindung.
- Noch keine Apply-RPC, keine Receipt-Änderung an echten Fachdaten, keine Restore-Writes.

## 5. Status / Sicherheitsgrenze

RS05.57 ist eine Codeanalyse, keine Änderung der Receipt- oder Restore-Logik. Die vorhandenen Eligibility-Guards bleiben unverändert. Kein SQL, keine Migration, kein Supabase-Deploy, keine Receipt-Ausgabe, keine Daten-/Storage-Writes, kein Apply/Restore, kein PROD.

**Nächster Entscheidungspunkt:** Vor Umsetzung von RS05.58 ist festzulegen, ob ein DB-only Restore-Receipt trotz ausgewählter, ausdrücklich ausgeschlossener Assets ausgestellt werden darf. Die bestehende Sicherheitsregel wird bis zu dieser Entscheidung nicht gelockert.
