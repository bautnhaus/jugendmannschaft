import sys
src=sys.argv[2] if len(sys.argv)>2 else 'index.html'
s=open(src).read()
def R(a,b,n=1):
    global s
    c=s.count(a);assert c==n,(a[:90],c);s=s.replace(a,b)
a=s.index("            '<div class=\"card\" style=\"padding:20px\">',")
b=s.index("          ].join('');",a)
new='''            '<div class="detailHeader isSpaced"><div class="playerListAvatar clubCrestAvatar"><span class="playerAvatar">'+(crestUrl||'<span class="material-symbols-outlined" aria-hidden="true">shield</span>')+'</span></div>',
            '<div class="detailHeaderText"><h2>'+esc(teamInfo.name||'Mannschaft')+'</h2><p class="muted small pageHeaderSub">'+esc(clubInfo?.name||'Kein Verein zugeordnet')+'</p></div></div>',
            '<div class="card isSpaced"><h3>Mannschaft</h3><dl class="kvList">',
            '<dt>Kadergröße</dt><dd>'+esc(String(teamInfo.recommended_squad_size??'—'))+'</dd>',
            '<dt>Saison</dt><dd>'+(activeSeason?esc(activeSeason.name||'—'):'Keine aktive Saison hinterlegt')+'</dd>',
            '<dt>Deine Rolle</dt><dd>'+esc(currentTeamRoles.includes('admin')?'Mannschaftsadmin':'Trainer')+'</dd>',
            '</dl></div>',
            clubInfo?'<div class="card isSpaced"><h3>Verein</h3><dl class="kvList">'
              +(clubInfo.short_name?'<dt>Kurzname</dt><dd>'+esc(clubInfo.short_name)+'</dd>':'')
              +'<dt>Heimspielstätte</dt><dd>'+(venue.length?esc(venue):'Nicht hinterlegt')+'</dd>'
              +'<dt>Trainingsort</dt><dd>'+(clubInfo.training_location_differs&&trainingVenue.length?esc(trainingVenue):'Wie Heimspielstätte')+'</dd>'
              +'</dl></div>':''
'''
s=s[:a]+new+s[b:]
# nicht mehr genutzte Regeln
for r in ["html[data-theme] .teamInfoTitle{margin:0 0 var(--space-6);font-size:var(--fs-title-l);font-weight:var(--fw-bold);line-height:var(--lh-title)}",
          "html[data-theme] .teamInfoClub{margin:0 0 var(--space-1);font-size:var(--fs-title-m);font-weight:var(--fw-bold);line-height:var(--lh-title)}",
          "html[data-theme] .teamInfoNumber{margin:0;font-size:var(--fs-display);font-weight:var(--fw-bold);line-height:var(--lh-tight)}",
          "html[data-theme] :is(.clubCrestPlaceholder,.clubCrestBox){display:flex;align-items:center;justify-content:center;width:76px;height:76px;flex:0 0 76px;border-radius:var(--radius-card);background:var(--surface-2);overflow:hidden}",
          "html[data-theme] .clubCrestBox > img{width:100%;height:100%;object-fit:contain}",
          "html[data-theme] .clubCrestPlaceholder > .material-symbols-outlined{font-size:40px;color:var(--muted)}"]:
    R(r,"")
open(sys.argv[1],'w').write(s)
