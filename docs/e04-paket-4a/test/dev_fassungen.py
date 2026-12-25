# Gibt die in DEV ausgeführten Fassungen der E05-Funktionen aus (Variante „dev“ des Tests).
# Aufruf aus dem Repo-Stamm. Liest nur Dateien aus docs/ und supabase/.
import re
def fn(path, name, last=True):
    t = open(path, encoding="utf-8").read()
    m = re.findall(r"(?is)create or replace function public\.%s\s*\(.*?\$function\$.*?\$function\$\s*;" % name, t)
    assert m, (path, name)
    return m[-1]
D = "docs/"
P10 = "supabase/migrations/20261111161403_e05_package_10_training_date_suspensions.sql"
print("\\set ON_ERROR_STOP on")
for path, name in [
    (P10, "award_training_behavior_event"), (P10, "e05_assign_player_suspensions"),
    (P10, "e05_reconcile_suspensions_after_event_correction"), (P10, "correct_suspension"),
    (D + "E05_PAKET_04_SPIELTAG_ZUORDNUNG_UND_ABLEISTUNG_2026-11-08.sql", "serve_matchday_suspensions"),
    (D + "E05_PAKET_06_WIDERRUF_SPERRAUSNAHME_2026-11-08.sql", "grant_suspension_exception"),
    (D + "E05_SQL_ENTWURF_WIDERRUF_AUSNAHME_MIT_NOMINIERUNGSENTFERNUNG_2026-11-12.sql", "revoke_suspension_exception"),
    (D + "e04-paket-2a/test/fixture_2a.sql", "close_team_season"),
    (D + "E05_PAKET_08_VORZEITIGER_SPERRAUSGLEICH_2026-11-08.sql", "schedule_early_suspension_reset"),
    (D + "E05_PAKET_08_VORZEITIGER_SPERRAUSGLEICH_2026-11-08.sql", "cancel_early_suspension_reset"),
    (D + "E05_PAKET_09_FIX_KARTENKORREKTUR_SPIELERLOCK_2026-11-08.sql", "correct_training_behavior_event"),
]:
    print(fn(path, name))
print("\\i supabase/migrations/20261112055415_e05_all_matchdays_suspension_targets.sql")
