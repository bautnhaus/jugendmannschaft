const ic=(n,c='')=>`<span class="material-symbols-outlined${c?' '+c:''}" aria-hidden="true">${n}</span>`;
const head=(t,{back=false,close=true,sub=''}={})=>`<div class="dlgHead">${back?`<button class="iconBtn" aria-label="Zurück">${ic('arrow_back')}</button>`:''}<h2 class="dlgTitle">${t}${sub?`<span class="dlgSub">${sub}</span>`:''}</h2>${close?`<button class="iconBtn" aria-label="Schließen">${ic('close')}</button>`:''}</div>`;
const tech=lines=>`<details class="disc"><summary>${ic('code','fg-neutral')}<span>Technische Details</span><span class="badge">nur Superadmin</span>${ic('expand_more','exp')}</summary><pre>${lines}</pre></details>`;
const ident=`<div class="ident"><div class="av">${ic('settings_backup_restore')}</div><div><div class="t-s">Mannschaft U12</div><div class="meta">Backup vom 01.12.2026, 17:30 Uhr</div></div></div>`;
const areas=(conf)=>`<div class="lg">
 <button class="lgRow">${ic('groups')}<span class="lgMain"><span class="lgTitle">Spieler</span><span class="lgSub">2 ergänzen · 1 aktualisieren · 1 aktuell</span></span>${ic('chevron_right','chev')}</button>
 <button class="lgRow">${ic('sports')}<span class="lgMain"><span class="lgTitle">Trainings</span><span class="lgSub">2 ergänzen</span></span>${ic('chevron_right','chev')}</button>
 ${conf?`<button class="lgRow">${ic('stadium')}<span class="lgMain"><span class="lgTitle">Spieltage</span><span class="lgSub"><b class="fg-warning">1 Konflikt</b></span></span>${ic('chevron_right','chev')}</button>`:''}</div>`;
const S={
 n1_uebersicht:`${head('Wiederherstellung prüfen')}
 <section class="dsCard">${ident}
  <div class="notice">${ic('visibility')}<div><b>Nur Vorschau</b> – es wurde noch nichts geändert.</div></div>
  <div class="stats"><div class="stat tone-success"><strong>4</strong><span>werden ergänzt</span></div><div class="stat tone-info"><strong>1</strong><span>wird aktualisiert</span></div><div class="stat"><strong>0</strong><span>werden gelöscht</span></div></div>
  <p class="meta">1 Eintrag ist bereits aktuell und bleibt, wie er ist.</p></section>
 <h3 class="secTitle">Nach Datenbereich</h3>${areas(false)}
 <div class="notice tone-neutral">${ic('lock')}<div><b class="nt">Nicht Teil dieser Wiederherstellung</b>Mannschaftsdaten, Bilder und Dateien bleiben genau so, wie sie jetzt sind.</div></div>
 <div class="timer">${ic('timer')}<span>Vorschau gültig noch 12:18 Minuten</span></div>
 <div class="foot"><button class="btn primary">Weiter zur Bestätigung ${ic('arrow_forward')}</button></div>
 ${tech('players · insert 2 · update 1 · keep 1\ntrainings · insert 2')}`,
 n2_bereich:`${head('Spieler',{back:true})}
 <p class="bodyS">Diese Änderungen schlägt die Wiederherstellung vor. Noch ist nichts davon ausgeführt. Übernommen wird immer alles zusammen oder gar nichts.</p>
 <h4 class="grpTitle fg-success">${ic('add_circle')}Wird ergänzt (2)</h4>
 <div class="lg"><div class="lgRow">${ic('add_circle','fg-success')}<span class="lgMain"><span class="lgTitle">Jonas Beispiel</span><span class="lgSub">Jahrgang 2015 · fehlt aktuell, kommt aus dem Backup zurück</span></span></div>
 <div class="lgRow">${ic('add_circle','fg-success')}<span class="lgMain"><span class="lgTitle">Ben Probe</span><span class="lgSub">Jahrgang 2014 · fehlt aktuell, kommt aus dem Backup zurück</span></span></div></div>
 <h4 class="grpTitle fg-info">${ic('sync')}Wird aktualisiert (1)</h4>
 <div class="lg"><div class="lgItem"><div class="lgRow">${ic('sync','fg-info')}<span class="lgMain"><span class="lgTitle">Mia Testfall</span><span class="lgSub">Jahrgang 2014 · die Version im Backup ist neuer</span></span></div>
 <div class="diff"><div><span>Feld</span><span>Heute</span><span>Danach</span></div><div><span>Starker Fuß</span><span class="was">links</span><span class="wins">rechts</span></div><div><span>Notiz</span><span class="was">–</span><span class="wins">Torwart-Training</span></div></div></div></div>
 <h4 class="grpTitle fg-neutral">${ic('lock_clock')}Weicht ab – bleibt wie heute (1)</h4>
 <div class="lg"><div class="lgItem"><div class="lgRow">${ic('lock_clock','fg-neutral')}<span class="lgMain"><span class="lgTitle">Lena Mustermann</span><span class="lgSub">Jahrgang 2014</span></span></div>
 <div class="diff keep"><div><span>Feld</span><span>Heute (bleibt)</span><span>Im Backup</span></div><div><span>Aktiv</span><span class="wins">nein</span><span class="was">ja</span></div></div></div></div>
 <h4 class="grpTitle fg-neutral">${ic('check_circle')}Bereits aktuell (1)</h4>
 <details class="disc" open><summary><span>1 Spieler anzeigen – keine Änderung nötig</span>${ic('expand_more','exp')}</summary><div class="lgRow">${ic('check','fg-neutral')}<span class="lgMain"><span class="lgTitle">Tom Muster</span></span></div></details>
 <div class="foot"><button class="btn">${ic('arrow_back')}Zurück zur Übersicht</button></div>`,
 n3_bestaetigen:(on)=>`${head('Wiederherstellung bestätigen',{back:true})}
 <section class="dsCard"><div><div class="t-s">Bitte prüfe ein letztes Mal</div><div class="meta">Mannschaft U12 · Backup vom 01.12.2026, 17:30 Uhr</div></div>
  <div class="label">Das wird übernommen</div>
  <div class="ident" style="align-items:flex-start">${ic('add_circle','fg-success')}<div><div class="t-s">4 Einträge ergänzt</div><div class="meta">2 Spieler, 2 Trainings</div></div></div>
  <div class="ident" style="align-items:flex-start">${ic('sync','fg-info')}<div><div class="t-s">1 Eintrag aktualisiert</div><div class="meta">Mia Testfall</div></div></div></section>
 <div class="notice tone-success">${ic('verified_user')}<div><b class="nt">Das bleibt sicher unverändert</b><ul><li>Es wird <b>nichts gelöscht</b>.</li><li>Mannschaftsdaten, Bilder und Dateien bleiben, wie sie sind.</li></ul></div></div>
 <div class="notice">${ic('all_inclusive')}<div><b>Alles oder nichts:</b> Falls sich während der Wiederherstellung etwas an den Daten ändert oder ein Fehler auftritt, wird gar nichts übernommen.</div></div>
 <label class="consent${on?' on':''}"><input type="checkbox"${on?' checked':''}><span>Ich habe die Vorschau geprüft und möchte <b>alle 5 Änderungen</b> übernehmen.</span></label>
 <div class="timer">${ic('timer')}<span>Vorschau gültig noch 12:15 Minuten</span></div>
 <div class="foot"><button class="btn primary"${on?'':' disabled'}>${ic('settings_backup_restore')}Jetzt wiederherstellen</button>${on?'':'<p class="help">Erst nach dem Häkchen oben möglich.</p>'}<button class="btn">${ic('arrow_back')}Zurück zur Vorschau</button></div>`,
 n5_ergebnis:`${head('Wiederherstellung')}
 <section class="dsCard hero"><div class="heroIcon tone-success">${ic('check_circle')}</div><h3>Wiederherstellung abgeschlossen</h3><p>5 Änderungen wurden übernommen.<br><b style="color:var(--text)">Nichts wurde gelöscht.</b></p></section>
 <div class="lg"><div class="lgRow">${ic('groups')}<span class="lgMain"><span class="lgTitle">Spieler</span></span><span class="lgCount fg-success">+2</span><span class="lgCount fg-info">1 aktualisiert</span></div><div class="lgRow">${ic('sports')}<span class="lgMain"><span class="lgTitle">Trainings</span></span><span class="lgCount fg-success">+2</span></div></div>
 <div class="notice tone-neutral">${ic('history')}<div>Abgeschlossen am 10.12.2026, 12:10 Uhr. Der Vorgang ist im Protokoll festgehalten. Die Daten in der App wurden neu geladen.</div></div>
 <div class="foot"><button class="btn primary">Fertig</button></div>
 ${tech('status · succeeded\ninsert 4 · update 1 · keep 1 · delete 0')}`,
 n6_konflikt:`${head('Wiederherstellung prüfen')}
 <section class="dsCard">${ident}
  <div class="stats"><div class="stat tone-success"><strong>4</strong><span>werden ergänzt</span></div><div class="stat tone-info"><strong>1</strong><span>wird aktualisiert</span></div><div class="stat"><strong>0</strong><span>werden gelöscht</span></div></div></section>
 <div class="notice tone-warning">${ic('info')}<div><b class="nt">1 Konflikt – Wiederherstellung derzeit nicht möglich</b>Diese Einträge wurden nach dem Backup geändert. Damit keine neueren Änderungen verloren gehen, wird nichts ausgeführt. <b>Es wurde nichts geändert.</b><ul><li><b>Spieltage: 13.12.2026 gegen SV Muster</b><br>Anstoß: heute 10:00 Uhr, im Backup 11:00 Uhr</li></ul></div></div>
 <h3 class="secTitle">Nach Datenbereich</h3>${areas(true)}
 <div class="notice tone-neutral">${ic('lock')}<div><b class="nt">Nicht Teil dieser Wiederherstellung</b>Mannschaftsdaten, Bilder und Dateien bleiben genau so, wie sie jetzt sind.</div></div>
 ${tech('matchdays · conflict 1 · KEEP_CURRENT_SKIP_BACKUP\nreceipt · RESTORE_RECEIPT_NOT_ISSUABLE')}`,
 n7_abbruch:`${head('Wiederherstellung')}
 <section class="dsCard hero"><div class="heroIcon tone-warning">${ic('do_not_disturb_on')}</div><h3>Nicht wiederhergestellt</h3><p><b style="color:var(--text)">Es wurde nichts geändert.</b><br>Deine Daten sind genau so wie vorher.</p></section>
 <div class="notice tone-warning">${ic('edit_note')}<div><b class="nt">Die Daten haben sich inzwischen geändert</b>Seit der Vorschau wurde etwas bearbeitet. Bitte erstelle eine neue Vorschau.</div></div>
 <div class="foot"><button class="btn primary">${ic('refresh')}Neue Vorschau erstellen</button></div>
 ${tech('RESTORE_TARGET_CHANGED · HTTP 409')}`,
 n8_backup_erstellen:`${head('Backup erstellen')}
 <p class="bodyS">Das Backup wird auf Deinem Gerät verschlüsselt. Das Passwort wird nicht an den Server übertragen.</p>
 <label class="field"><span class="lbl">Umfang</span><select><option>Eigene Mannschaft</option></select></label>
 <div class="field"><span class="lbl">Datenbereiche</span><div class="checkGroup">
  <label class="checkRow all"><input type="checkbox" checked>Alle auswählen</label>
  <label class="checkRow"><input type="checkbox" checked>Mannschaft &amp; Stammdaten</label>
  <label class="checkRow"><input type="checkbox" checked>Training &amp; Anwesenheit</label>
  <label class="checkRow"><input type="checkbox" checked>Spieltage &amp; Kader</label>
  <label class="checkRow"><input type="checkbox" checked>Saison &amp; Historie</label>
  <label class="checkRow"><input type="checkbox" checked>Sperren &amp; Historie</label>
  <label class="checkRow"><input type="checkbox" checked>Dateien &amp; Bilder</label></div></div>
 <label class="field"><span class="lbl">Backup-Passwort *</span><input type="password" value="geheimespasswort" ><span class="help">Mindestens 12 Zeichen. Bitte sicher aufbewahren – ohne Passwort lässt sich das Backup nicht öffnen.</span></label>
 <label class="field"><span class="lbl">Passwort bestätigen *</span><input type="password" value="geheimespasswort"></label>
 <div class="notice" role="status">${ic('lock')}<div><b class="nt">Schritt 2 von 3</b>Backup wird auf diesem Gerät verschlüsselt. Bitte lass die App geöffnet.<div class="progress"><i style="width:60%"></i></div></div></div>
 <div class="foot"><button class="btn primary busy" disabled>${ic('progress_activity')}Backup wird erstellt …</button></div>`,
 n9_backup_pruefen:`${head('Backup prüfen')}
 <p class="bodyS">Das Backup wird nur auf diesem Gerät geöffnet und geprüft. Es wird nichts geändert.</p>
 <div class="field"><span class="lbl">Backup-Datei</span><button class="btn accent md" style="align-self:flex-start">${ic('upload_file')}Datei auswählen</button><div class="fileName has">${ic('description','fg-neutral')}<span class="fn">KADAssist-Backup-2026-12-01.kadbackup</span></div></div>
 <label class="field"><span class="lbl">Backup-Passwort</span><input type="password" value="geheimespasswort"></label>
 <div class="notice tone-success">${ic('verified')}<div><b class="nt">Backup ist in Ordnung</b>Datei geöffnet und vollständig geprüft. Es wurde nichts wiederhergestellt.</div></div>
 <section class="dsCard"><div class="t-s">Was ist gesichert?</div><dl class="kv">
  <div><dt>Umfang</dt><dd>Mannschaftsbackup</dd></div><div><dt>Verein</dt><dd>TSV Beispiel</dd></div><div><dt>Mannschaft</dt><dd>U12</dd></div><div><dt>Erstellt</dt><dd>01.12.2026, 17:30 Uhr</dd></div><div><dt>Datenbereiche</dt><dd>Mannschaft &amp; Stammdaten, Training &amp; Anwesenheit, Spieltage &amp; Kader</dd></div><div><dt>Dateien &amp; Bilder</dt><dd>12 Dateien, 3,4 MB</dd></div></dl></section>
 <div class="foot"><button class="btn primary">Wiederherstellung prüfen (Vorschau)</button><p class="help">Die Vorschau ändert nichts.</p></div>
 ${tech('Tabellen 21 · Assets 12 · 3,4 MB geprüft\nSchema kadassist.backup.v1')}`,
 k1_bausteine:`${head('Bausteine E-12 · E-23 · E-24',{close:false})}
 <div class="notice tone-neutral">${ic('info')}<div><b class="nt">neutral</b>Bleibt wie heute, nicht Teil, bitte beachten.</div></div>
 <div class="notice">${ic('info')}<div><b class="nt">info</b>Nur Vorschau, Alles oder nichts.</div></div>
 <div class="notice tone-success">${ic('check_circle')}<div><b class="nt">success</b>Geschafft, sicher.</div></div>
 <div class="notice tone-warning">${ic('warning')}<div><b class="nt">warning</b>Nichts ist passiert – Du musst etwas tun.</div></div>
 <div class="notice tone-danger">${ic('error')}<div><b class="nt">danger</b>Ein Vorgang ist fehlgeschlagen.</div></div>
 <div class="label">Buttons: normal · deaktiviert mit Grund · beschäftigt</div>
 <div class="foot"><button class="btn primary">Backup erstellen</button><button class="btn primary" disabled>Backup erstellen</button><p class="help">Bitte zuerst mindestens einen Datenbereich wählen.</p><button class="btn primary busy" disabled>${ic('progress_activity')}Backup wird erstellt …</button></div>
 <div class="label">Toast (unten über der Navigation)</div>
 <div class="toast">${ic('check_circle','tYes')}<span>Verschlüsseltes Backup wurde erstellt.</span></div>
 <div class="toast">${ic('error','tNo')}<span>Backup fehlgeschlagen. Antippen zum Schließen.</span></div>`,
};
module.exports=S;
