// Each scenario runs in the page. Builds real plans with the server planner.
const setup=async()=>{
  window.__h.set({team:'a9b20000-0000-4000-8000-0000000000a1',name:'U12',sa:true,role:'admin',user:{id:'u'}});
  const P=await import('/supabase/functions/ap-br02-restore-preview/restore-row-plan.js');
  const team='a9b20000-0000-4000-8000-0000000000a1',old='2026-12-01T10:00:00Z',newer='2026-12-02T10:00:00Z';
  const player=(id,x={})=>({id,team_id:team,name:'Lena Mustermann',first_name:'Lena',last_name:'Mustermann',birth_year:2014,preferred_foot:'left',level:'medium',notes:'',active:true,created_at:old,updated_at:old,...x});
  const training=(id,x={})=>({id,team_id:team,training_date:'2026-11-20',name:'Abendtraining',start_time:'17:30:00',duration_minutes:90,location:'Platz',status:'done',note:null,series_id:null,overrides:null,season_id:null,created_at:old,updated_at:old,...x});
  const id=n=>'a9b20000-0000-4000-8000-'+String(n).padStart(12,'0');
  const backupData={players:[player(id(1)),player(id(2),{name:'Mia Testfall',first_name:'Mia',last_name:'Testfall',preferred_foot:'right',notes:'Torwart-Training',updated_at:newer}),player(id(3),{name:'Jonas Beispiel',first_name:'Jonas',last_name:'Beispiel',birth_year:2015}),player(id(4),{name:'Ben Probe',first_name:'Ben',last_name:'Probe'})],
    trainings:[training(id(101)),training(id(102),{training_date:'2026-11-27'})],teams:[{id:team,name:'U12'}]};
  const targetData={players:[player(id(1)),player(id(2),{name:'Mia Testfall',first_name:'Mia',last_name:'Testfall',preferred_foot:'left',notes:null})],trainings:[],teams:[{id:team,name:'U12'}]};
  const plan=P.buildRestoreRowPlan({backupData,targetData,targetTeamId:team,now:Date.now()});
  const manifest={created_at:'2026-12-01T17:30:00Z',snapshot:{data:backupData}};
  const preview={status:'read_only_ready',complete:true,write_count:0,restore_plan:plan,tables:[],receipt:{preview_id:'7f3c0000-0000-4000-8000-0000000091a2',expires_at:new Date(Date.now()+12*60000+20000).toISOString()},receipt_binding:{package_fingerprint:'a'.repeat(64),preview_fingerprint:'b'.repeat(64),target_fingerprint:'c'.repeat(64)},receipt_error:null};
  return {preview,manifest,plan};
};
module.exports={
  r1_uebersicht:async()=>{const S=await (0,eval)('('+SETUP+')')();await window.__h.openRestoreReview(S.preview,S.manifest);},
  r2_bereich:async()=>{document.querySelector('[data-rr="area"][data-table="players"]')?.click();},
  r3_bestaetigen:async()=>{document.querySelector('[data-rr="overview"]')?.click();await new Promise(r=>setTimeout(r,200));document.querySelector('[data-rr="confirm"]')?.click();},
  r4_bestaetigen_an:async()=>{const c=document.getElementById('rrConsent');c.checked=true;c.dispatchEvent(new Event('change',{bubbles:true}));},
  r5_ergebnis:async()=>{window.__invoke=async()=>({data:{status:'succeeded',insert_count:3,update_count:1,keep_count:1,delete_count:0,replayed:false,committed_at:new Date().toISOString(),preview_id:'7f3c'},error:null});document.getElementById('rrApply').click();},
  r6_konflikt:async()=>{const S=await (0,eval)('('+SETUP+')')();const plan=structuredClone(S.preview.restore_plan);plan.rows.push({table:'matchdays',identity:{id:'md-1'},operation:'conflict',status:'manual_review',reason:'KEEP_CURRENT_SKIP_BACKUP',resolution:'KEEP_CURRENT_SKIP_BACKUP',fields:['kickoff_time']});
    const m={...S.manifest,snapshot:{data:{...S.manifest.snapshot.data,matchdays:[{id:'md-1',match_date:'2026-12-13',opponent:'SV Muster'}]}}};
    await window.__h.openRestoreReview({...S.preview,restore_plan:plan,receipt:null,receipt_binding:null,receipt_error:'RESTORE_RECEIPT_NOT_ISSUABLE',tables:[{table:'matchdays',conflictDetails:[{identity:{id:'md-1'},fields:['kickoff_time'],current_values:{kickoff_time:'10:00:00'},backup_values:{kickoff_time:'11:00:00'}}]}]},m);},
  r7_abbruch:async()=>{const S=await (0,eval)('('+SETUP+')')();await window.__h.openRestoreReview(S.preview,S.manifest);document.querySelector('[data-rr="confirm"]').click();const c=document.getElementById('rrConsent');c.checked=true;c.dispatchEvent(new Event('change',{bubbles:true}));window.__invoke=async()=>({data:null,error:{message:'x',context:{status:409,clone(){return{json:async()=>({error_code:'RESTORE_TARGET_CHANGED'})}}}}});document.getElementById('rrApply').click();},
  b1_backup_erstellen:async()=>{await window.__h.exportJSON();},
  b2_backup_pruefen:async()=>{document.querySelector('.modal')?.classList.remove('show');await window.__h.openBackupVerification();},
};
const SETUP=setup.toString();
for(const k of Object.keys(module.exports)){const f=module.exports[k];const src=f.toString().replace(/SETUP/g,JSON.stringify(SETUP));module.exports[k]=new Function('return ('+src+')()');}
