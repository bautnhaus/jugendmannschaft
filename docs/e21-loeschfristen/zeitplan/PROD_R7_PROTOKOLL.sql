-- E21 Wochenprüfung PROD R7: die 6 neuesten Protokollzeilen lesen (nur lesen; nur Anzahlen, keine Personendaten)
select id, ran_at, mode, counts
from e21_private.retention_runs
order by id desc
limit 6;
