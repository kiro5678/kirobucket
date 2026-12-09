# Couch Launcher 1.0.0 — Windows installer inspection

- **Official product page:** https://cloudgamingcouch.com/couch-launcher/
- **Direct Windows installer:** https://downloads.couchlauncher.com/CouchLauncherSetup-1.0.0.exe
- **Asset size:** 62,240,788 bytes.
- **SHA-256:** `557398a7bc84b33533291cc1f6f20368b64c491758a7906803258ffbeb0690c1`.
- **Authenticode:** `NotSigned`; no signer certificate is present. PE metadata identifies Product Name `Couch Launcher` and File Description `Couch Launcher Setup`.
- **Installer type:** Detect It Easy 4.0.0 identifies a PE32 Delphi 12.0 executable containing an Inno Setup module.
- **Scoop extraction:** the official Scoop manifest flag `innosetup: true` successfully extracted the package without executing Setup. The extracted package contains 486 files; the only EXE is root-level `CouchLauncher.exe`, with Product Name `Couch Launcher` and File Version `1.0.0`. Its `_internal/` directory contains the bundled runtime and application dependencies.
- **Manifest:** [`bucket/couch-launcher.json`](../../bucket/couch-launcher.json) uses the verified URL and digest, Inno payload extraction, and the verified root executable for its shim and shortcut.
- **Version tracking:** no `checkver` or `autoupdate` rule is supplied because no upstream release index or future versioned URL pattern has been verified.
- **License:** `Unknown`; no license statement was found on the retrieved official product page.
- **Safety and test scope:** the setup and extracted application were not executed. Authenticode is unsigned. The Scoop install/uninstall validation checks the extracted executable and shortcut only; app runtime behavior, configuration location, startup behavior, and external writes remain unverified.
- **CI evidence:** [initial static inspection](https://github.com/kiro5678/kirobucket/actions/runs/48406893491) and [Scoop Inno extraction/lifecycle inspection](https://github.com/kiro5678/kirobucket/actions/runs/48407262020).
