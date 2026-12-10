# Orbit 0.0.18 Windows installer inspection

- Official source: https://github.com/Yasine8710/orbit-releases
- Official release: https://github.com/Yasine8710/orbit-releases/releases/tag/v0.0.18
- Windows asset: https://github.com/Yasine8710/orbit-releases/releases/download/v0.0.18/Orbit-Setup-0.0.18.exe
- Published SHA-256: `54d1ae416eba398f6fea3e273a9fe8d7d33ec5524c5e1deff523331ebd075d2a`
- Installer family: NSIS 3 Unicode.
- Extraction: the NSIS setup contains `$PLUGINSDIR/app-64.7z`; both the outer setup and nested 7-Zip payload passed integrity tests and extracted without running the installer.
- Application: `Orbit.exe`, version `0.0.18.0`; nested payload contains 74 files and two executables. Scoop extraction places the application files at the app root.
- Electron metadata: package name `orbit`, main entry `dist/main.js`; application code reads Electron `userData` and no custom `setPath('userData', ...)` override was found.
- User data: Electron's default Windows userData path is `%APPDATA%\orbit`; settings remain outside the Scoop app directory.
- Scoop packaging: use the official Scoop `Expand-7zipArchive` helper to extract the nested payload. The Start Menu shortcut targets the root-level `Orbit.exe`.

The resulting manifest is portable at the application-file level. User settings remain in the normal Windows profile location.
