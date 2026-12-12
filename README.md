# Jugendmannschaft

## Zentrale Dokumentation
- [Projektkontext, aktueller Status, Hosting/DNS und verbindliche Arbeitsregeln](PROJECT_CONTEXT.md)
- [Aktuelle Übergabe für den nächsten Backlog-Chat](docs/UEBERGABE_NEUER_CHAT_2026-11-06.md)
- [Kopierprompt für den nächsten Backlog-Chat](docs/PROMPT_NEUER_CHAT_BACKLOG_2026-11-06.txt)
- [Datenbank-Changelog](DB_CHANGELOG.md) – technische Datenbankobjekte, Änderungen und Prüfungen
- [SQL-Migrationsprotokoll](DB_MIGRATION_LOG.md) – tatsächliche Ausführungsnachweise für schreibende SQL-Anweisungen

## Rechtliche und Datenschutz-Dokumentation
- [KadAssist Datenschutz-Entscheidungsregister und Löschfristenmatrix](docs/legal/README.md) – T01/T02 und D07 Version 1.0 (fachlich freigegeben am 17.11.2026; Umsetzung offen)

## Releases und fachliche Dokumentation
- [Epic 23 – Nominierung vormerken (17.11.2026)](docs/FEATURE_NOMINIERUNGSVORMERKUNG_2026-11-17.md) – abgeschlossen, in PROD seit 18.11.2026 ([Release Notes](docs/prod-release/RELEASE_NOTES_E23_2026-11-18.md))
- [E05 – Frontend-Vereinfachung der Sperrenlogik (12.11.2026)](docs/E05_FRONTEND_SPIELARTEN_ENTKOPPELN_2026-11-12.md)
- [Release Notes 1.5.2](RELEASE_NOTES_1.5.2_PROD_2026-11-02.md)\n- [Hotfix 09.11.2026 – Spielerstatistiken ab Mannschaftsbeitritt und Main Deploy](docs/HOTFIX_PLAYER_STATS_JOIN_DATE_2026-11-09.md)
- [AP01–AP03 Release-Katalog](docs/AP01-03_RELEASE_KATALOG_2026-11-01.md)
- [AP01–AP03 Migrations- und Testzuordnung](docs/AP01-03_MIGRATION_TEST_MAPPING_2026-11-01.md)
- [AP04 – Profile und geschützte Rollenänderungen](docs/AP04-profile-management.md)
- [AP05 – Mitgliedereinladung: DEV und PROD](docs/AP05_INVITE_MEMBER_DEV_DOMAIN_2026-11-05.md)
- [Vereins- und Mannschaftsanlage](docs/CLUB_TEAM_CREATION_PLAN_2026-10-29.md)

- [IMG-SEC-01 Paket 1A – Private Bildspeicherung (DEV)](docs/IMG_SEC_01_PAKET_1A_PRIVATE_IMAGE_STORAGE_2026-11-18.md) – ausgeführt und strukturell nachkontrolliert
- [IMG-SEC-02 Paket 2 – Frontend-Unterbau private Bilder](docs/IMG_SEC_02_FRONTEND_PRIVATE_IMAGES_PLAN_2026-11-18.md) – vorbereitet, noch nicht umgesetzt

## Deployment und Umgebungen
- `develop` ist die zentrale Quelle für Entwicklung und Dokumentation.
- Der Workflow [Deploy PROD](.github/workflows/deploy-prod.yml) übernimmt den getesteten Stand aus `develop` nur dann nach `main`, wenn `main` ein Vorfahr des ausgewählten `develop`-Commits ist. Bei unabhängigen Commits auf `main` bricht der Workflow ab, statt diese zu überschreiben.\n- Der ergänzende Workflow [Main Deploy](.github/workflows/deploy-main.yml) deployt manuell ausschließlich den bereits vorhandenen `main`-Stand. Er übernimmt nichts aus `develop` und verändert keine Branches. Er ist für isolierte, bereits gemergte Hotfixes gedacht; kein Ersatz für den regulären Releaseprozess.
- Der Workflow konfiguriert vor dem Pages-Upload die PROD-Supabase-Projektadresse und den PROD-Publishable-Key in `index.html`.
- Die Datei `CNAME` in `develop` ordnet die PROD-Website der Domain `kadassist.de` zu. Der DEV-Spiegelworkflow muss dagegen `dev.kadassist.de` setzen.
- Ein erfolgreicher Edge-Function-Deploy ist nicht gleichbedeutend mit einem erfolgreichen Website-Deploy oder einem bestandenen End-to-End-Test.

## Aktuelle Arbeitsübergabe

- **PROD-Hotfix 28.11.2026:** [Spieltagsteams nach tatsächlicher Anwesenheit – erfolgreich deployed](docs/PROD_HANDOFF_MATCHDAY_ATTENDANCE_2026-11-28.md). Isoliert auf main; Backup/Restore aus develop bleibt unveröffentlicht.
- **Main Deploy:** Historischen main-only Workflow wiederhergestellt; für isolierte Hotfix-Deployments verwenden.

## Aktuelle Arbeitsübergabe

- **Aktueller DEV-Stand (28.11.2026):** [Spieltagsteams anhand tatsächlicher Anwesenheit](docs/DEV_HANDOFF_MATCHDAY_TEAM_ATTENDANCE_2026-11-28.md) – Code in develop committed; DEV-Praxistest noch offen.

## Aktuelle Arbeitsübergabe
- Die Einladungsthematik AP05 ist abgeschlossen; die Dokumente vom 02.11.2026 sind historische Übergaben und kein offener Arbeitsauftrag.
- [Aktuelle Übergabe für den nächsten Backlog-Chat](docs/UEBERGABE_NEUER_CHAT_2026-11-06.md)
- [Kopierprompt für den nächsten Backlog-Chat](docs/PROMPT_NEUER_CHAT_BACKLOG_2026-11-06.txt)

## Archive
- [Archivübersicht](docs/archive/README.md)
- [Historische PROD-SQL-Anfragen 1–43](docs/database/archive/PROD_Migrationen_01-43/README.md)

Nach einem regulären PROD-Release sollen `develop` und `main` denselben Dokumentationsstand enthalten. Die aktuelle Dokumentationspflege erfolgt zunächst ausschließlich in `develop`; danach kann der Nutzer den bestehenden Deploy-PROD-Workflow ausführen. Archivierte Dokumente bleiben zur Nachvollziehbarkeit erhalten und gelten nicht automatisch als aktueller Arbeitsstand. Domainrollen: STRATO ist Registrar, Cloudflare verwaltet die DNS-Zone; Details und URLs stehen in `PROJECT_CONTEXT.md`.
