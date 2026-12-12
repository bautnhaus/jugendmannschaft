import sys
src=sys.argv[2] if len(sys.argv)>2 else 'index.html'
s=open(src).read()
def R(a,b):
    global s
    assert s.count(a)==1,a[:80];s=s.replace(a,b)
# 1) Während eine Mannschaft geöffnet wird, bleibt der Verwaltungsbereich (Kadergröße, Positionen …) verborgen.
R("  document.querySelectorAll('.adminOnly').forEach(x=>x.classList.toggle('hidden',role!=='admin'||(contextReadOnly&&!isSuperAdmin)));",
  "  document.querySelectorAll('.adminOnly').forEach(x=>x.classList.toggle('hidden',role!=='admin'||(contextReadOnly&&!isSuperAdmin)||!!window.teamContextTransition));")
# 2) Kopf der Mannschaftsansicht sofort mit der gewählten Mannschaft füllen, nicht mit der vorherigen.
R("$('superAdminTeamSettingView')?.classList.add('hidden');$('superAdminTeamDetailView')?.classList.remove('hidden');\n  await window.refreshSelectedAdminTeamSummary(window.selectedAdminTeam);",
  "$('superAdminTeamSettingView')?.classList.add('hidden');\n  {const name=$('superAdminTeamDetailName');if(name){name.textContent=teamRow?.name||'Mannschaft';name.dataset.teamId=teamRow?.id||'';}const meta=$('superAdminTeamDetailMeta');if(meta)meta.textContent='';const info=$('superAdminTeamDetailInfo');if(info)info.innerHTML='<p class=\"muted small\">Mannschaftsinformationen werden geladen …</p>';}\n  $('superAdminTeamDetailView')?.classList.remove('hidden');\n  await window.refreshSelectedAdminTeamSummary(window.selectedAdminTeam);")
open(sys.argv[1],'w').write(s)
