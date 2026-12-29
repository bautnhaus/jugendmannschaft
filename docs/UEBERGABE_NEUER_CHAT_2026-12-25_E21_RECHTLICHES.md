# KADAssist – Übergabe für einen neuen Chat: E21 Rechtliches und Datenschutz

**Stand:** 25.12.2026 (Branch `develop`)
**Zweck:** Ein neuer Chat soll E21 fortsetzen, ohne Erledigtes neu zu prüfen oder bestandene Tests zu wiederholen.

## 1. Verbindlicher Einstieg im neuen Chat

1. Diese Datei, `CLAUDE.md`, `docs/legal/README.md` und `docs/legal/OFFENE_PUNKTE_RECHT.md` frisch aus GitHub `develop` lesen.
2. Kein Thema eigenmächtig starten. Der Product Owner nennt den nächsten Schritt; Empfehlungen sind erlaubt, immer nur **ein** nächster Schritt.
3. Erledigtes (Abschnitt 4) nicht erneut prüfen, außer es gibt einen konkreten Anlass.

## 2. Arbeitsregeln des Product Owners (wörtlich, gelten weiter)

- „`develop` = DEV und Dokumentation, `main` = PROD. Nur in DEV entwickeln und testen.“
- „Keine SQL-, Supabase-, PROD-, `main`-, DNS- oder Registraränderung ohne meine ausdrückliche Freigabe. Vor jedem SQL-Zugriff (auch lesend) vollständiges SQL, Zweck und Zielumgebung vorlegen und auf Zustimmung warten. Keine Migration ohne Freigabe. Dokumentation in `DB_MIGRATION_LOG.md`, `DB_CHANGELOG.md` bzw. `SUPABASE_CHANGELOG.md`.“
- „**Löschen ist nicht umkehrbar.** Jeder Löschlauf erst als „Trockenlauf“ (nur zählen, was gelöscht würde), dann nach Freigabe in DEV, nie direkt in PROD. Die synthetischen G-Junioren-Testdaten in DEV und der PROD-Testverein dürfen nicht ungewollt gelöscht werden.“
- „Dateien vor jeder Änderung frisch aus GitHub `develop` holen.“
- „Ablauf: Anforderungen → (falls sichtbar) Userflow/UI nach Design System `docs/design-system/` → DEV-Umsetzung → DEV-Praxistest. Bestandene Tests nicht ohne Anlass wiederholen.“
- „Ich habe keine Programmiererfahrung: verständlich erklären, immer nur den nächsten sinnvollen Schritt geben. Bei Unklarheit nachfragen, nicht raten.“
- „Du bist keine Rechtsberatung. Juristische Fragen als „juristisch zu prüfen“ kennzeichnen, nicht selbst entscheiden.“
- „Übernimm nichts stillschweigend. Ich entscheide, was gilt.“

**Bewährte Praxis:**
- Jeder SQL-, Deploy-, Workflow- oder DNS-Schritt bekommt ein eigenes „Ja“, nachdem vollständiges SQL bzw. Aktion, Zweck und Ziel gezeigt wurden. Die Freigabefrage steht als eigener letzter Absatz und nennt Aktion und Ziel.
- Eine andere Sitzung (E04) arbeitet parallel: vor jedem Push `git pull --rebase`.
- Schlüssel legt der Product Owner selbst an und hinterlegt sie; nie im Chat danach fragen.
- Das Repository ist **öffentlich**: keine personenbezogenen Daten committen.
- Sprache: Deutsch, „Du“, einfach.

**Nachtrag 29.12.2026 – kein „Deploy PROD“ ohne Rücksprache:** Vor jedem „Deploy PROD“ erst mit dem Product Owner klären; der Workflow nimmt immer den ganzen `develop`-Stand mit. Anlass war E04 Paket 5b; Paket 5 (5a, 5b, 5c) ist seit 29.12.2026 in PROD (Lauf 52525666240). Die Regel gilt weiter.

**Nachtrag 29.12.2026 – Entwürfe 0.7:** `D02_Datenschutzerklaerung_v0.7.md` und `D05_Spieler_Elterninformation_v0.7.md` ergänzen die Saisonplanung (Trainer beider Mannschaften sehen geplante Wechsel vorab). Die Information der Vereine und Eltern steht noch aus (Release-Plan E04 Paket 5, Abschnitt 3 Punkt 1); neue Prüffragen J-34, J-35.

## 3. Umgebung

| | DEV | PROD |
|---|---|---|
| Supabase | `pzazqvvoruqnqhcorbwx` | `qdugtpzgefpswnnqbusd` |
| App | https://dev.kadassist.de (jeder Push auf `develop` veröffentlicht DEV automatisch) | https://kadassist.de (Workflow „Deploy PROD“ übernimmt `develop` nach `main`) |

- DNS: Cloudflare (alle Einträge „DNS only“, kein Proxy). Registrar und Postfach: STRATO. E-Mails der App: Brevo.
- Der Cloudflare-Connector kann nur lesen; DNS-Änderungen macht der Product Owner selbst.
- Workflows mit `workflow_dispatch`/`schedule` müssen auf `main` liegen.

## 4. Erledigt (nicht erneut prüfen)

### Strang A – Löschfristen (D07)

- Pakete L0–L4, L4a, L6a, L7 und L3 (Wiederherstellung holt fristgerecht Gelöschtes nicht zurück) sind umgesetzt. Details je Paket unter `docs/e21-loeschfristen/<paket>/`.
- **Wöchentliche Prüfung** (Zeitplan) in DEV und PROD fertig: Montag 02:41 UTC gegen PROD, Ergebnis nur „fällig ja/nein“ und „unklar ja/nein“. Die Löschung selbst stößt der Product Owner nach Prüfung an.
  - PROD: Migration `20261223200000_e21_weekly_check_prod.sql`, Serverfunktion `e21-weekly-check` (SUPA-2026-036; die Nummer 034 war doppelt vergeben), erster Lauf → DB-PROD-2026-12-24-01.
  - Am 24.12.2026 zeigte PROD „unklar“ (5 Trainings, 1 Spieltag ohne Saison; Z-F11). **Nachtrag 25.12.2026:** E04 Paket 3 ist abgeschlossen; laut DB-READ-2026-12-25-E04-19 gibt es in PROD keine Trainings und Spieltage ohne Saison mehr. Ab dem nächsten Wochenlauf (Montag 28.12.2026) ist „unklar nein“ zu erwarten – nicht neu abfragen, sondern das Laufergebnis abwarten.
- Unterlagen: `docs/e21-loeschfristen/zeitplan/` (KONZEPT, README, PROD-Plan unter `docs/prod-release/E21_WOCHENPRUEFUNG_PROD_RELEASE_PLAN_2026-12-23.md`).

### Strang B – Rechtstexte

- Bestandsaufnahme: `docs/legal/STRANG_B_BESTANDSAUFNAHME_2026-12-24.md` (Fragen B-F1 bis B-F10).
  - Entschieden: B-F3 A (Rechtspaket als Grundlage), B-F6 A (Ressourcen selbst ausliefern), B-F8 (DEV nur synthetische Testdaten), B-F9 (Cloudflare nur DNS), B-F2 (Mail-Adressen), B-F10 (`datenschutz@kadassist.de` in D02).
- **B1 – Ressourcen selbst ausliefern:** Google Fonts und jsDelivr entfernt (`vendor/`), seit 24.12.2026 in PROD (Deploy PROD Lauf 51671136750). Die Sichtprüfung in PROD hat der Product Owner gemacht.
- **Mail:** `kontakt@` und `datenschutz@kadassist.de` sind Aliasse von `webmaster@`. Empfang und Versand getestet (auch vom iPhone). SPF-Eintrag `v=spf1 redirect=_spf.strato.com` hat der Product Owner in Cloudflare angelegt.
- **Alle Texte als Entwurf 0.6** in `docs/legal/rechtspaket/` (0.2 liegt daneben, Änderungen mit ‹0.6› markiert, Belegtabellen oben):

| Datei | Inhalt |
|---|---|
| `D01_Impressum_v0.6.md` | Kontakt, Internetadresse, Erreichbarkeit; Name/Anschrift Platzhalter |
| `D02_Datenschutzerklaerung_v0.6.md` | Dienstleister, Datenkategorien, Browser-Speicher, Fristentabelle mit Umsetzungsstand |
| `D03_Nutzungsbedingungen_v0.6.md` | Einladung, Superadmin-Rolle, Sicherung, Löschfristen, Kontolöschung |
| `D04_AVV_v0.6.md` | Superadmin-Zugriff, Fristen als Weisung, Anlagen 1–5 aktualisiert; **nicht unterschriftsreif** |
| `D05_Spieler_Elterninformation_v0.6.md` | Vorlage für Vereine; konkrete Fristen, Ausscheiden |
| `D06_Einwilligungen_v0.6.md` | Vorlage für Vereine; Foto-Speicherdauer, Widerruf |

- **Übersicht für die juristische Prüfung:** `docs/legal/JURISTISCHE_PRUEFUNG_UEBERSICHT_2026-12-25.md` mit den Fragen J-01 bis J-33. Zur Übergabe an die prüfende Stelle.

## 5. Offen

### Beim Product Owner

- **B-F7:** Wer prüft juristisch? (Anwalt IT-/Datenschutzrecht, Landesverband/DFB, Datenschutzberatung). Übergabe: Übersicht und Ordner `docs/legal/rechtspaket/`.
- **B-F1:** Name und ladungsfähige Anschrift des Betreibers, Betreiberstatus.
- Wie sich ein Verein anmeldet und wer die Vertretungsbefugnis bestätigt (D03 Abschn. 1).
- Optional: DKIM bei STRATO.

### Wartet auf die juristische Prüfung

- **B-F5:** Nutzungsbedingungen beim Einladen nur verlinken oder Zustimmung speichern (J-14). Davon hängt eine App-Erweiterung ab.
- **B4 – Rechtstexte in der App:** eigene Seiten ohne Anmeldung (z. B. `/impressum`, `/datenschutz`), Links auf Anmeldeseite, Seite „Deine Einladung“ und unter „Mehr“ → „Einstellungen“ → „Rechtliches“. Vor Umsetzung: Userflow/UI nach `docs/design-system/DESIGN_SYSTEM.md`, dann DEV, dann PROD. **Erst nach der Prüfung bauen.**

### Technisch, noch nicht begonnen

- ~~J-24~~ **technisch geklärt am 29.12.2026:** Fotos kommen über die Wiederherstellung nie zurück (`docs/e21-rechtstexte/j24-foto-wiederherstellung/ERGEBNIS.md`).
- **L5** (Saisondaten: Training 2 Jahre, Spieltage/Historie 3 Jahre nach Saisonende): Konzept `docs/e21-loeschfristen/l5/KONZEPT.md` entschieden, zurückgestellt. Frühestens Mitte 2029 fällig. **Nicht mehr durch E04 blockiert:** Paket 3 (einschließlich 3c) ist seit 25.12.2026 abgeschlossen (DB-DATA-2026-E04-3C-PROD-TV, DB-READ-2026-12-25-E04-19). Offen bleibt aus dem Konzept: Saisons ohne Enddatum und das Zusammenspiel mit E04 Paket 4 (Saisonabschluss im Verein, Technikkonzept in Arbeit) vor der Umsetzung abgleichen.
- **L6b** (Spieler-Stammdaten 3 volle Kalenderjahre nach Ausscheiden): Konzept-Entwurf vom 29.12.2026 in `docs/e21-loeschfristen/l6b/KONZEPT.md`, Fragen L6b-F0 bis L6b-F7 warten auf Entscheidung. Frühestens fällig 01.01.2030.
- Funktion zum Löschen aller Daten eines Vereins bei Beendigung (J-16).
- Erneute Sicherheitsprüfung (RLS, SECURITY DEFINER, Schutz vor kompromittierten Passwörtern) und Sicherungszyklus bei Supabase für die TOM (D04 Anlage 2).
- Gültigkeit der Einladungslinks.

## 6. Empfohlener nächster Schritt

Der Product Owner klärt B-F7 und gibt die Übersicht weiter. Bis dahin sinnvoll und unabhängig von der Prüfung: ein **Konzept für L6b** (J-24 ist erledigt). Beides erst nach Freigabe beginnen.
