# Software candidates without a current Scoop-ready Windows package

**Last checked:** 2026-12-13

This page records software from repository research that does not currently have a suitable, version-pinned Windows download for a maintainable Scoop manifest. These are documentation-only entries: they are not active manifests and are not kept as placeholder JSON files in `bucket/` or `under review scoop bucket/`.

## Talon — Raven Development Team

- **Source:** [ravendevteam/talon](https://github.com/ravendevteam/talon)
- **Latest GitHub release checked:** `v2026.9.26.18` ([release page](https://github.com/ravendevteam/talon/releases/tag/v2026.9.26.18)); the release has no downloadable assets.
- **Community distribution:** the upstream README directs Community users to run the remote PowerShell command `irm https://debloat.win | iex`. This is a live script/bootstrapper route, not a version-pinned Windows package URL with a static checksum suitable for a normal Scoop download.
- **Legacy direct-download test:** the repository's Review Manifest Installer and Archive Inspector workflow downloaded the legacy `https://raventechnologiesgroup.com/download?product=talon` endpoint and identified the response as a non-7-Zip file; the candidate had no SHA-256. See [workflow run 42837223588](https://github.com/kiro5678/kirobucket/actions/runs/42837223588). The upstream's older README description of a ZIP is not sufficient evidence that the current endpoint still serves that archive.
- **Publisher's distribution tiers:** the [official Talon page](https://raventechnologiesgroup.com/talon/) lists direct prebuilt downloads as a Commercial feature, while the Community option uses the PowerShell method. Building from source is documented, but the current build fetches external scripts and creates a build from the current source rather than providing the missing pinned Community release artifact ([build instructions](https://github.com/ravendevteam/talon/blob/main/DOCUMENTATION.md)).
- **Decision:** do not create or stage a Scoop manifest until the publisher provides a stable, public Community Windows package URL and a verifiable checksum, or publishes a reproducible release artifact that can be validated independently. Do not put the mutable remote PowerShell command in a manifest as a substitute for a pinned package.

## MiaDock — Miamo

- **Source:** [mymiamo/MiaDock](https://github.com/mymiamo/MiaDock)
- **Current upstream distribution:** the repository README identifies source version `1.7.3.0` and says updates are distributed through Microsoft Store. The README's Store badge uses product ID `9pml784d0fdk`.
- **Latest GitHub release checked:** [`v1.6.0.0_Release`](https://github.com/mymiamo/MiaDock/releases/tag/v1.6.0.0_Release), published 2026-08-24, has no downloadable assets. Its release notes explicitly direct users to Microsoft Store for official releases and updates.
- **Older installer:** release [`v1.2.2.0_Release_Emergency`](https://github.com/mymiamo/MiaDock/releases/tag/v1.2.2.0_Release_Emergency) contains `MiaDock.Installer.exe`, but it is an older release and does not match the current source version or current Store distribution. It is not used as the basis for a current manifest.
- **Decision:** do not create a Scoop manifest from an obsolete installer or invent a direct MSIX URL. Revisit only if upstream publishes a current, directly downloadable Windows package with a stable version and verifiable checksum, or a documented distribution path that can be managed correctly by Scoop.

## Awesome MyGo AI category — Windows native apps (checked 2026-11-13)

### AIO Proxy

- **Source:** [aio-proxy/aio-proxy](https://github.com/aio-proxy/aio-proxy)
- **Windows asset:** v0.42.5 publishes `aio-proxy-0.42.5-x64-setup.exe`, an NSIS setup package. The separate `cli-win32-x64` archive is the CLI, not the desktop app.
- **Installation behavior:** the desktop setup installs into the current user's LocalAppData, creates a Start Menu shortcut and HKCU uninstall registration. Its uninstaller includes cleanup logic for the app-owned service/task, user PATH shims, startup value and support directory.
- **Decision:** do not treat the setup EXE as portable or unpack it as a normal archive. A maintainable Nonportable manifest needs tested upgrade/uninstall behavior so Scoop updates do not remove the app's external service state or user data.

### InferYard Studio

- **Source:** [sunny0826/inferyard](https://github.com/sunny0826/inferyard/tree/main/studio)
- **Latest release checked:** v0.0.3 publishes a Python wheel, source archive and runtime constraints; it does not publish a Windows Studio executable or installer.
- **Build requirements:** Studio is a separate Go/MyGo desktop project. Its README requires Go 1.27.3 and a separately installed InferYard CLI, plus configured local model/engine assets and directories.
- **Decision:** wait for a versioned Windows desktop release or a fully reproducible, tested source-build manifest. Do not use the Python CLI wheel as a substitute for the native Studio app.

### MangaTrans

- **Source:** [roketskiy/mangatrans](https://github.com/roketskiy/mangatrans)
- **Current distribution:** no GitHub Releases or versioned Windows binary assets are published.
- **Build/runtime requirements:** the upstream README requires CUDA 13, cuDNN, a CUDA build of `llama-server.exe`, ONNX Runtime cuda13, a MinGW-w64 toolchain for the engine and multiple separately downloaded OCR, inpainting and translation models.
- **Decision:** do not create a Scoop manifest that pretends this is a self-contained Windows app or downloads several gigabytes of model files. Revisit when upstream publishes a versioned Windows package with a documented runtime strategy.

## Reconsideration requirements

Before adding a candidate to `bucket/`, verify the current official Windows artifact, version mapping, architecture, installer/package type, SHA-256, extracted application files, and real launch executable. Use an installer-inspection workflow when the package type cannot be established from upstream documentation. A successful HTTP download alone does not establish that a valid Scoop manifest can be created.

These entries describe why no manifest was created; they do not represent failed or installable manifests.

## Awesome MyGo System category (checked 2026-11-13)

### Projects not added

- **MyCast** — [feiniao233/MyCast](https://github.com/feiniao233/MyCast). The current Windows release is `v0.1.0-alpha`; the upstream README identifies it as an alpha candidate and says key Windows behaviors (IME, tray/hotkey, clipboard return, DPI and multi-monitor) have not completed real-device acceptance. Revisit after a stable Windows release and acceptance.
- **Mochi** — [maximousblk/mochi](https://github.com/maximousblk/mochi). The available Windows assets are published through a mutable `canary` pre-release; upstream describes the app as alpha. Do not track the canary as a stable Scoop release.
- **Chrome Profile Router** — [chinnsenn/chrome-profile-router](https://github.com/chinnsenn/chrome-profile-router). Its README describes Windows support as experimental and not tested on native Windows; the repository has no declared license. Revisit after Windows support and licensing are clarified.
- **MyClip** — [L92-Labs/myclip](https://github.com/L92-Labs/myclip). The current GitHub release does not provide a usable Windows desktop package; do not build a manifest from source alone.
- **Shixin Input** — [shixin-labs/shixin-input](https://github.com/shixin-labs/shixin-input). The latest Windows assets are explicitly unsigned preview installers, not a verified stable Windows distribution.
- **Clipboard-go**, **Locklark** and **Tendedero** — the project repositories currently expose no versioned GitHub Windows release asset suitable for a pinned manifest. Revisit when a versioned Windows package and checksum are published.

## Awesome MyGo showcase — audit of the previously reported 46 candidates

**Checked:** 2026-11-13

The earlier filename comparison overstated the number of missing manifests. Four projects already have matching manifests under different Scoop names:

| Showcase name | Existing manifest | Upstream |
| --- | --- | --- |
| Gist | `gistmanager` | [Oranjekop/GistManager](https://github.com/Oranjekop/GistManager) |
| RNAxRay Desktop | `rnaxray` | [Vicky-0256/RNAxRAY](https://github.com/Vicky-0256/RNAxRAY) |
| Nomo | `nomo-mygo` | [ZeroDevi1/nomo-mygo](https://github.com/ZeroDevi1/nomo-mygo) |
| Xiangqi Go | `xiangqi` | [ch1y1z1/xiangqi_go](https://github.com/ch1y1z1/xiangqi_go) |

The remaining 41 names do not currently qualify for a new active manifest based on the Windows release assets and upstream documentation checked. They are listed here to prevent duplicate research and placeholder manifests.

| Category | Candidate | Current blocker |
| --- | --- | --- |
| Agents | [omo](https://github.com/QinYangWang/omo), [Mux](https://github.com/nomyfan/mux), [GoCode](https://github.com/ijry/GoCode), [Cyrene Terminal](https://github.com/YanChenBai/cyrene-terminal), [DeepSeek Harness](https://github.com/dhx007/mygo-dsh) | No versioned GitHub Windows release asset was published. |
| Dev | [SBDb](https://github.com/congthien2003/dbl), [Patch](https://github.com/darylcecile/patch), [Twill](https://github.com/ziludev/twill), [MyCode](https://github.com/hunghg255/mycode) | No versioned Windows release asset was published. |
| Dev | [Zeus](https://github.com/J4ck1e2000/Zeus) | The checked release contains a macOS DMG only. |
| Dev | [KeyDepot](https://github.com/tbdsux/keydepot) | The available Windows package is a beta; upstream explicitly says its Windows build is untested, and asks users to try it only with backup copies of their keys. Revisit after Windows acceptance and security review. |
| AI | [HyperAI](https://github.com/lesenelir/hyperai-desktop) | No versioned Windows release asset was published. |
| AI | [InferYard Studio](https://github.com/sunny0826/inferyard/tree/main/studio) | The checked release contains a Python wheel and source archive, not the Windows desktop application. |
| Network | [Jalin](https://github.com/firdausmntp/Jalin), [MyGo Browser](https://github.com/cecil-su/mygo-browser), [Site Sucker](https://github.com/maksqi/site-sucker) | No versioned Windows application package was published. MyGo Browser is currently source-only. |
| Network | [WGM](https://github.com/qmaru/wgm) | The checked release tag has no downloadable assets. |
| Network | [Meridian](https://github.com/alanbulan/meridian-vpn) | The Windows installer belongs to an alpha whose Windows build has the interface but no VPN backend. |
| Notes | [Kata](https://github.com/yaffalhakim1/kata) | No versioned Windows release asset was published. |
| System | [Desk](https://github.com/jitunayak/android-desk), [Sokki](https://github.com/sorrycc/Sokki), [Floater](https://github.com/Uninen/floater) | The checked project/release evidence is macOS-only; no suitable Windows package was found. |
| System | [MyCast](https://github.com/feiniao233/MyCast) | A Windows alpha ZIP exists, but upstream documents the release as an alpha candidate and lists uncompleted real-device acceptance for IME, tray/hotkey, clipboard return, DPI and multi-monitor behavior. Do not promote it to an ordinary package before acceptance. |
| System | [Clips](https://clips.5km.tech/) | No version-pinned Windows download with a verifiable checksum and inspectable package layout was confirmed. |
| System | [Firn](https://github.com/frostyard/firn) | The checked releases publish Linux packages only. |
| System | [MyClip](https://github.com/L92-Labs/myclip) | The checked release publishes Linux and macOS assets, but no Windows build. |
| System | [Locklark](https://github.com/jihuayu/locklark), [Calculus](https://github.com/tortoise10h/calculus), [Downloader](https://github.com/josexy/go-downloader), [Clipboard-go](https://github.com/1e4DouWine/clipboard_go), [OpenUXP Installer](https://github.com/Moonvy/UPX-Installer-GO), [Tendedero in MyGo](https://github.com/HycJack/mygo-tendedero) | No versioned GitHub Windows release asset was published. |
| System | [Chrome Profile Router](https://github.com/chinnsenn/chrome-profile-router) | A Windows ZIP exists, but upstream labels Windows experimental and untested on native Windows; the repository also has no declared license. |
| Devices | [beekb](https://github.com/Kutius/beekb-driver), [NVR Status](https://github.com/dongsheng512/NVR-Status-Go) | No versioned Windows release asset was published. |
| Media | [Ottr](https://github.com/QinYangWang/ottr), [Dual PNG](https://github.com/SinarPandora/dual-png), [MujicaCut](https://github.com/HycJack/mujicacut), [SmartImage Toolkit](https://github.com/Shirolin/SmartImage-Toolkit) | No versioned Windows release asset was published. MujicaCut is explicitly a timeline/demo project without a decoder or finished video renderer. |
| Media | [Haruhikage](https://github.com/yxxbc/haruhikage-app) | The checked Windows release metadata contains updater files, but no Windows executable or archive asset. |
| Game | [lom-dx2metal](https://github.com/li-yifei/lom-dx2metal) | This converts Direct3D 11 game assets for Apple's Metal player; the checked project has no Windows release package. |

Open Aria Exporter is now available as [`open-aria-exporter`](../bucket/open-aria-exporter.json), using the published Windows amd64 release and its GitHub SHA-256 digest. Its license is recorded as `Unknown`; the manifest links directly to the upstream installer and does not rehost it.

No JSON placeholders were created. A candidate can move into `bucket/` only after a current official Windows artifact, version mapping, architecture, SHA-256, package type, executable paths and install/uninstall behavior are established. Record a missing or unclear license as `Unknown`; public availability does not make a package open source. Beta packages, where deliberately accepted, must be named and tracked as beta manifests rather than presented as stable releases.

## Music software — Windows desktop package review (checked 2026-11-18)

### Koog — realityinspector

- **Source:** [realityinspector/koog](https://github.com/realityinspector/koog)
- **Current distribution:** the upstream README presents Koog as a browser application for Chrome and Edge. Its hosted demo is [koog-demo.fly.dev](https://koog-demo.fly.dev); running the local web application requires the source project and Node.js.
- **GitHub Releases:** the repository currently has no published GitHub Releases and no versioned Windows executable, installer, or archive.
- **Desktop build inspection:** `package.json` contains a `build:app` script, but [desktop/pack.mjs](https://github.com/realityinspector/koog/blob/main/desktop/pack.mjs) hardcodes `platform: 'darwin'` and `arch: 'arm64'`, creates `Koog.app`, and calls macOS-only tools (`sips`, `iconutil`, and `codesign`). This is a macOS Apple Silicon packaging target, not a Windows build. The separate `build:web` target creates browser assets and is not a Windows desktop installer.
- **Decision:** do not create a portable or nonportable Scoop manifest. There is no Windows package for Scoop to install, and a shortcut to the hosted demo or a manifest that installs a development server and runs npm during installation would misrepresent the app as a native Windows package. Revisit only after upstream adds a Windows desktop build and publishes a versioned Windows artifact with a stable download URL and a verifiable SHA-256 checksum.

### Dial — steeben

- **Source:** [steeben/Dial](https://github.com/steeben/Dial)
- **Current release:** [v1.7.1](https://github.com/steeben/Dial/releases/tag/v1.7.1), published 2026-11-13; its only release asset is `Dial-v1.7.1.apk`.
- **Windows support in source:** the repository contains a `desktopApp` module and [DESKTOP.md](https://github.com/steeben/Dial/blob/main/DESKTOP.md) documents building Windows packages with Java 21 and WiX Toolset 3. However, the current [release workflow](https://github.com/steeben/Dial/blob/main/.github/workflows/release.yml) builds and publishes an Android APK only; no versioned Windows package is attached to the current releases.
- **Decision:** do not create a Scoop manifest from source or invent a Windows download URL. Revisit when upstream publishes a versioned Windows portable ZIP or installer with a verifiable checksum and a tested package layout.

### BitChord — kushagrasinghx

- **Source:** [kushagrasinghx/BitChord](https://github.com/kushagrasinghx/BitChord)
- **Current release:** [v1.9.1](https://github.com/kushagrasinghx/BitChord/releases/tag/v1.9.1), published 2026-11-06; its assets are Android phone and Android TV APKs.
- **Last Windows desktop package:** [v1.8](https://github.com/kushagrasinghx/BitChord/releases/tag/v1.8), published 2026-10-05, included Windows beta assets (`BitChord-1.8-beta1-windows-x64-portable.zip`, setup EXE and MSI). Subsequent releases v1.8.1, v1.9 and v1.9.1 publish Android APKs only. The current default branch no longer contains the desktop module or its desktop build documentation.
- **Decision:** the Windows download is an old, one-off beta and is no longer updated by the current release line. Do not create a maintainable Scoop manifest from that obsolete beta. Revisit if upstream restores Windows desktop releases with current versioned packages and checksums.

These projects are Android-first releases for Scoop purposes unless their upstreams resume publishing current Windows desktop artifacts. Android APK files are not Windows packages and must not be added as Scoop manifests.

## Windows Scoop candidate batch — checked 2026-11-19

### Candidates already represented by an existing manifest or bucket

- [Skwir](https://github.com/skwir-org/skwir): already represented by [skwir.json](../bucket/skwir.json).
- [S.A.K. Utility](https://sakutility.com/): the official site points to the same v0.9.3 project already represented by [sak-utility.json](../bucket/sak-utility.json).
- [Nexonic Download Manager](https://shahrukhalid.github.io/nexonic-download-manager/): already represented by [nexonic-download-manager.json](../bucket/nexonic-download-manager.json).
- [Wireless Device Battery Monitor](https://github.com/krisgfx9/Wireless-Device-Battery-Monitor): already represented by [wireless-battery.json](../bucket/wireless-battery.json).
- [Stream Goat](https://github.com/sherazi5110/stream-goat): already represented by [stream-goat.json](../bucket/stream-goat.json).
- [Huedra](https://github.com/apixelsnet/huedra): already represented by [huedra-apixelsnet.json](../bucket/huedra-apixelsnet.json).
- [NixanDeck](https://github.com/nurikhsanuddin/nixandeck): now represented by [nixandeck.json](../bucket/nixandeck.json); the MSIX payload is extracted with Scoop's `Expand-ZipArchive` and runs unpackaged from the Scoop version directory.
- [DiskWatch](https://github.com/matthart1983/diskwatch): already represented by [diskwatch.json](../bucket/diskwatch.json).
- [DropTidy](https://github.com/ahmeto55/DropTidy): already represented by [droptidy.json](../bucket/droptidy.json).
- [Parabolic](https://github.com/NickvisionApps/Parabolic): already present in the official Scoop Extras bucket as `parabolic.json`.

### Candidates withheld because no suitable portable Windows package was confirmed

- [alter-zero](https://github.com/linuztx/alter-zero): the checked release publishes macOS and Linux archives, with no Windows asset.

- [Magpie Search](https://magpiesearch.app/): this candidate is now represented by [magpie-search.json](../bucket/magpie-search.json). The supplied 3.3.1 MSI was downloadable and its ProductVersion was verified from MSI metadata; see the successful [package inspection run](https://github.com/kiro5678/kirobucket/actions/runs/44442611954). The public download page still reports 3.2.4, so the manifest's checkver uses a no-downgrade floor until the upstream page catches up.
- [BentoPDF](https://github.com/alam00000/bentopdf): the main project is a web toolkit, not a native Windows desktop application. The PDFium viewer repository is an engine component.
- [BentoPDF Hyper Compress](https://github.com/alam00000/bentopdf-hyper-compress): the Windows archive provides worker/render executables, qpdf and a Node add-on, but no standalone `hyper.exe` CLI entry point suitable for a Scoop app manifest.

### Package test evidence

The Windows inspection workflow verified official release SHA-256 values and extracted ZIP, MSI and standalone EXE assets without running vendor installers or application binaries. MSI extraction was checked using both `msiexec /a` and 7-Zip. See [successful archive inspection run 44433299379](https://github.com/kiro5678/kirobucket/actions/runs/44433299379), [standalone EXE and ZIP inspection run 44434128597](https://github.com/kiro5678/kirobucket/actions/runs/44434128597), and [MSI 7-Zip verification run 44435159442](https://github.com/kiro5678/kirobucket/actions/runs/44435159442).


## Requested candidates without a current Scoop-ready Windows package (checked 2026-12-09)

### Mush — Drew-Chase

- **Source:** [Drew-Chase/mush](https://github.com/Drew-Chase/mush)
- **Windows support:** the upstream README advertises native Windows x64 support and lists an NSIS installer or portable ZIP under GitHub Releases. The project can also be built from source with Rust.
- **Latest release checked:** [v0.2.0](https://github.com/Drew-Chase/mush/releases/tag/v0.2.0), published 2026-04-14. The GitHub release API currently lists no attached release assets; GitHub's automatically generated source archives are not ready-to-install Windows packages.
- **Decision:** no versioned Windows binary URL or checksum can currently be pinned. Do not create a Scoop manifest from the source archive or invent the promised installer/ZIP URLs. Revisit when the publisher attaches the Windows x64 installer or portable archive with a verifiable SHA-256.

### Corvo — Ayushxxy

- **Source:** [Ayushxxy/Corvo](https://github.com/Ayushxxy/Corvo)
- **Latest release checked:** [v5.1](https://github.com/Ayushxxy/Corvo/releases/tag/v5.1), published 2026-12-02. Its release assets are an Android APK and an HTML map-cutter page.
- **Platform:** upstream describes Corvo as an offline running companion for Android; no Windows desktop build or Windows release asset is published.
- **Decision:** Android-only; not a Windows Scoop candidate. Do not package the APK as a Windows application.

### Tessera — tessera-foss

- **Source:** [tessera-foss/Tessera](https://gitlab.com/tessera-foss/tessera)
- **Platform:** the GitLab project describes Tessera as an Android home-screen launcher, built with Kotlin/Jetpack Compose. Its project topics identify Android and launcher/home-screen development.
- **Windows package:** no Windows application target or versioned Windows installer/archive is published.
- **Decision:** Android-only; not a Windows Scoop candidate. Do not create a manifest for the Android project.


### Debloat.net — Turtlecute33

- **Source:** [Turtlecute33/Debloat.net](https://github.com/Turtlecute33/Debloat.net); [official website](https://debloat.net/).
- **Category:** System / privacy and operating-system debloating.
- **Distribution:** the upstream README describes a browser-based application and explicitly says there is no installation. It generates the selected Windows, macOS or Linux scripts in the browser; users download and run those scripts themselves. The current project uses a Vue/Vite web build, not a Windows desktop packaging target.
- **Latest GitHub release checked:** [v0.18.3](https://github.com/Turtlecute33/Debloat.net/releases/tag/v0.18.3), published 2026-11-18. The release has no attached assets, and no versioned Windows EXE, MSI or portable archive with a checksum is published.
- **Related existing manifest:** [Scoop Extras `privacy.sexy.json`](https://github.com/ScoopInstaller/Extras/blob/master/bucket/privacy.sexy.json) packages the older Electron desktop application from [undergroundwires/privacy.sexy](https://github.com/undergroundwires/privacy.sexy) at v0.13.8. It is not a manifest for the current `Turtlecute33/Debloat.net` web application and must not be copied or renamed as one.
- **Decision:** the website is usable on Windows in a browser, but it does not publish a Scoop-installable Windows desktop package. Do not create a manifest. Revisit only if upstream publishes a versioned Windows desktop artifact with a stable download URL and verifiable SHA-256.


## Reclassified candidates

- **Couch Launcher** was removed from this unavailable list after the publisher's direct Windows Setup 1.0.0 URL and SHA-256 were verified, and the payload was extracted with Scoop's Inno Setup helper. It is now represented by [`bucket/couch-launcher.json`](../bucket/couch-launcher.json). See the [installer probe log](https://github.com/kiro5678/kirobucket-logs/blob/logs/manifests/couch-launcher-1.0.0-installer-probe.md) and portability inventory.

## Additional candidates reviewed (checked 2026-12-10)

### TorrentX — TheOGHuzzi

- **Source:** [TheOGHuzzi/TorrentX](https://github.com/TheOGHuzzi/TorrentX)
- **Distribution:** the project is published as a Node.js package and documents running it through `npx torrentx` or a global npm installation. It requires Node.js 22 or newer.
- **Windows package status:** no standalone, versioned Windows executable or portable Windows archive is attached to GitHub Releases.
- **Decision:** do not package the source repository or create a manifest that performs a network-dependent global npm installation. Revisit if upstream publishes a versioned Windows binary/archive or a stable packaged distribution suitable for Scoop.

### Internet File Downloader (IFD) — eWorLdConnect

- **Source:** [eworldconnect/internet-file-downloader](https://github.com/eworldconnect/internet-file-downloader)
- **Distribution:** the repository contains architecture, technical specifications, and project documentation for the Windows desktop application.
- **Windows package status:** the repository currently has no GitHub Releases or versioned Windows installer/portable archive with a verifiable SHA-256.
- **Decision:** documentation alone is not an installable package. Do not create a Scoop manifest until the publisher provides a versioned Windows asset and checksum.


### MRBURN — Acolyte Labs

- **Source:** [Acolyte Labs MRBURN](https://acolytelabs.com/mrburn/).
- **Windows package status:** no verifiable Windows-target build, versioned Windows installer, portable archive, or published Windows SHA-256 was found during this review.
- **Platform:** not confirmed; this entry does not assume MRBURN is Android-only or otherwise non-Windows.
- **Decision:** do not create a Scoop manifest until the publisher identifies a Windows build and provides a stable download with a verifiable checksum.


## Additional candidates reviewed (checked 2026-12-10)

### Winja 101

- **Source:** [Twistx77/Winja101](https://github.com/Twistx77/Winja101)
- **Project type:** ESP32 IoT learning hardware and embedded-programming platform. The upstream README describes a physical microcontroller board and its electronics features, not a Windows desktop application.
- **Decision:** do not create a Scoop manifest; this is not Windows software.

### UnattendedWinstall

- **Source:** [memstechtips/UnattendedWinstall](https://github.com/memstechtips/UnattendedWinstall)
- **Project type:** Windows unattended-setup answer files (including `autounattend.xml`) and configuration instructions for customizing Windows installation media.
- **Distribution:** the answer file is copied to Windows installation media or included in a custom ISO; the repository does not provide a standalone Windows application to install and run.
- **Decision:** do not create a Scoop manifest; this is a Windows setup configuration project, not an installable application.

### OpenCut

- **Source:** [OpenCut-app/OpenCut](https://github.com/OpenCut-app/OpenCut)
- **Project type:** Browser-based, open-source video editor. The repository's desktop implementation is still an early development skeleton and the published releases do not provide a usable Windows desktop package.
- **Decision:** do not create a Scoop manifest until a functional, versioned Windows release is published.

## Windows candidates pending packaging


### ImmerShot

- **Source:** [ImmerShot](https://immershot.com/) · [Windows download](https://i.immershot.com/download) · [Trust and update security](https://i.immershot.com/trust) · [IT deployment guide](https://i.immershot.com/teams/it)
- **Windows package status:** the direct Windows endpoint returns a 150,539,776-byte PE64 file with product metadata `ImmerShot`, file version `1.1.16.0`, and SHA-256 `bb9375739feb8f49d198d53be1bb39da312c19664bb5cf9800991af9efd68f16`. It is not Authenticode-signed. Detect It Easy 4.0.0 identifies a Rust/MSVC PE64 executable but no installer family; 7-Zip exposes PE sections rather than an application payload. The endpoint is unversioned, and the calculated digest has not been verified against the publisher's Ed25519-signed update list.
- **Outstanding:** the public IT guide documents a machine-wide `ImmerShot.msi` and silent `msiexec` installation/uninstallation, but does not expose a direct MSI download URL. The custom EXE's silent install and uninstall switches, install location, and cleanup behavior have not been established.
- **Decision:** keep deferred until the publisher provides a discoverable MSI URL or a documented, reproducible EXE install/uninstall procedure, and the signed update metadata can be matched to the downloaded file.

### Mahou

- **Source:** [iamkarlson/Mahou](https://github.com/iamkarlson/Mahou)
- **Windows package status:** Windows utility, but no current versioned GitHub release asset or stable official Windows download with a verifiable checksum was found.
- **Decision:** defer until a reproducible Windows package is published.



## Requested candidates reviewed (checked 2026-12-13)

### Horizon One — Webforgelabs-projects

- **Source:** [Webforgelabs-projects/horizon-one](https://github.com/Webforgelabs-projects/horizon-one)
- **Platform:** native Android browser; the upstream README requires Android 10 or later and publishes an APK.
- **Windows package status:** no Windows desktop target or Windows release asset is published.
- **Decision:** Android-only; do not create a Windows Scoop manifest.

### Orion Emu — GunaCharanTeja

- **Source:** [GunaCharanTeja/Orion](https://github.com/GunaCharanTeja/Orion)
- **Platform:** Android 9+ arm64 application for running Windows PC games and applications through compatibility layers.
- **Windows package status:** the project itself is an Android application and does not publish a Windows desktop build.
- **Decision:** Android-only; do not package the APK as a Windows application.

### Ardia — ardia-browser

- **Source:** [ardia-browser/ardia](https://github.com/ardia-browser/ardia)
- **Current release status:** the current GPUI application release track is macOS-only. The upstream README states that Linux and Windows releases are paused until the GPUI application port reaches those platforms; older legacy desktop builds are maintained separately.
- **Windows package status:** no current supported Windows application asset is published by the active release track.
- **Decision:** defer until the maintained Windows port and a versioned Windows package are released. Do not package engine-only Windows artifacts as the browser application.

### g502-hub — Ahmedxsaad

- **Source:** [Ahmedxsaad/g502-hub](https://github.com/Ahmedxsaad/g502-hub)
- **Platform:** unofficial Logitech G502 configuration utility for Linux, including DPI, buttons, profiles, macros and lighting.
- **Windows package status:** no Windows application target or Windows release package is published.
- **Decision:** Linux-only; do not create a Windows Scoop manifest.
