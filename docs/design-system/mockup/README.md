# Mockup E-12 – E-25

Rendert die Backup- und Wiederherstellungs-Ansichten **mit dem echten `index.html`** (Vorher) und die Vorschläge E-12 bis E-25 (Nachher), jeweils bei 390px in Hell und Dunkel. Supabase wird durch `stub.js` ersetzt, Daten kommen aus dem echten Server-Planer (`restore-row-plan.js`). Es gibt keine Netzwerk- oder Datenbankzugriffe außer auf die Icon-Schrift.

```
OUT=/tmp/ds-render node docs/design-system/mockup/shoot.cjs    # Vorher
OUT=/tmp/ds-render node docs/design-system/mockup/shoot2.cjs   # Nachher
cd /tmp/ds-render && python3 <Repo>/docs/design-system/mockup/compose.py   # Vergleichsbilder
```

Hinweis: Im Vorher-Bild „Ergebnis“ erscheint „Die Daten in der App konnten nicht automatisch neu geladen werden“. Das kommt vom Stub, nicht aus der App.
