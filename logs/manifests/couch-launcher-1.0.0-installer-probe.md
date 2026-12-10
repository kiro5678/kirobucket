# Couch Launcher 1.0.0 — Windows installer inspection

- **Official product page:** https://cloudgamingcouch.com/couch-launcher/
- **Direct Windows installer supplied by the user:** https://downloads.couchlauncher.com/CouchLauncherSetup-1.0.0.exe
- **Reported release:** 1.0.0 (derived from the official download filename; installer metadata must confirm the internal product/file version).
- **Windows-runner inspection:** downloaded successfully (62,240,788 bytes); SHA-256 `557398a7bc84b33533291cc1f6f20368b64c491758a7906803258ffbeb0690c1`. Authenticode status: `NotSigned`; PE metadata reports Product Name `Couch Launcher` and File Description `Couch Launcher Setup`. Detect It Easy 4.0.0 identifies a PE32 Delphi 12.0 installer using an Inno Setup Module. The installer was not executed.
- **Safety:** the inspection workflow downloads and analyzes the installer without executing it. No Scoop manifest is created until the package type, extraction/install behavior, actual executable path, and uninstall behavior are established.


- **Final manifest lifecycle test:** CI now installs the published `bucket/couch-launcher.json` through Scoop, verifies its executable and Start Menu shortcut target, then uninstalls it. The setup and application remain unexecuted.
