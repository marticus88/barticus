# Barticus — stato del progetto (in standby)

Tool per organizzare le icone della barra dei menu: 5 fisse a scelta + una sezione scorrevole che ne mostra 5 per volta. Riscritto da zero (non fork), ispirato a "Ice" (jordanbaird/Ice, GPL-3.0 — solo analizzato per capire la tecnica, non copiato).

**In standby**: bloccati sul permesso Accessibilità (vedi sotto) — riprendere da lì.

## Cosa sappiamo (dalla ricerca su Ice + test diretti)

- **Enumerare** le icone della barra menu: `CGWindowListCopyWindowInfo`, filtrando `kCGWindowLayer == 25` — API pubblica, nessun permesso richiesto. Confermato funzionante.
- **Il vero bersaglio su questo Mac è "Centro di Controllo"** (pid unico, dal Big Sur in poi consolida WiFi/Bluetooth/batteria/audio/ecc. sotto un solo processo), non app di terze parti — l'utente non ne ha in esecuzione al momento del test.
- **Spostare/riordinare** un'icona di un'altra app: nessuna API pubblica. Si simulano eventi mouse (`CGEventCreate`/`CGEventPost`, tap `.cghidEventTap`) per un vero drag. **Serve il flag `.maskCommand`** sugli eventi — senza Cmd, macOS interpreta il click come apertura del pannello dell'icona, non come inizio riordino (bug trovato e corretto, non ancora verificato per mancanza di permesso).
- **Cattura immagine icona** (per anteprime): `CGWindowListCreateImage` (deprecata) + permesso Registrazione Schermo. Non ancora implementato.
- **Permessi**: Accessibilità obbligatorio per il movimento; Registrazione Schermo solo per le anteprime visive.
- **Le nostre finestre Nookticus finiscono nello stesso filtro** (`layer 25`, perché usiamo `.level = .statusBar`) — serve un filtro per altezza (`height <= 40`) per escluderle dall'enumerazione, già applicato.

## Il blocco attuale: permesso Accessibilità con firma ad-hoc

Nessuna identità di firma reale disponibile (`security find-identity -v -p codesigning` → 0 identità, nessun Apple ID in Xcode). Con la firma ad-hoc (`Sign to Run Locally`), ogni rebuild produce un binario "diverso" per TCC:

- Il toggle in Impostazioni > Privacy e Sicurezza > Accessibilità a volte resta acceso visivamente ma `AXIsProcessTrusted()` continua a restituire `false` per il processo in esecuzione.
- Rimuovere e riaggiungere la voce, rilanciare l'app, richiedere di nuovo il permesso: non ha risolto in modo stabile durante i test.

**Prossimo passo per riprendere**: aggiungere un Apple ID gratuito a Xcode (Xcode → Impostazioni → Accounts → "+" → Apple ID) per ottenere un certificato di firma stabile (non ad-hoc), poi impostare `DEVELOPMENT_TEAM` in `project.yml` con quel team. Questo dovrebbe rendere il permesso stabile tra i rebuild, sbloccando il test dello spike di spostamento.

## Struttura attuale del codice

- `Barticus/App/AppDelegate.swift` — status item con menu di test: richiedi permesso, elenca icone, prova spostamento (spike).
- `Barticus/MenuBar/AccessibilityPermission.swift` — wrapper `AXIsProcessTrusted`/`AXIsProcessTrustedWithOptions`.
- `Barticus/MenuBar/MenuBarItemEnumerator.swift` — enumerazione via `CGWindowListCopyWindowInfo`.
- `Barticus/MenuBar/MenuBarItemMover.swift` — drag simulato con `CGEventPost` + flag Cmd (fix applicato, non verificato).

Non ancora implementato: la UI vera e propria (5 fisse + scorrevole), la logica di "layout" che decide dove spostare cosa, la cattura immagine icone.
