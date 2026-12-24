# @supabase/supabase-js (selbst ausgeliefert) – Herkunft

- **Paket:** `@supabase/supabase-js`
- **Version:** `2.121.0` (neueste 2.x am 24.12.2026)
- **Quelle:** npm, `npm pack @supabase/supabase-js@2.121.0`
- **Datei:** `dist/umd/supabase.js`
  - Eigenständiges Browser-Bündel ohne weitere Abhängigkeiten.
  - Stellt die globale Variable `supabase` bereit; die App nutzt daraus `createClient`.
  - Größe: 223 499 Byte.
  - SHA-256: `4ec3b7e87b1e41c3b11e62ff3a5a066bb8f35cc18a9f06ea97e03ed58952b782`.
- **Lizenz:** MIT, `LICENSE` aus demselben Paket.
- **Vorher:** Die App lud `https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2/+esm`, also ohne feste Version immer die neueste 2.x.
- **Zweck:** E21 Strang B, B1 (`docs/e21-rechtstexte/b1-lokale-ressourcen/ANFORDERUNG.md`). Beim Öffnen der App geht keine Anfrage mehr an jsDelivr, und die Version ist festgelegt.
- **Aktualisieren:** nur bewusst, als neuer Versionsordner, mit Test in DEV.
