# Manifest Compatibility Exceptions

## USBCD 0.6.28 — nonportable Scoop manifest added

USBCD is packaged as a nonportable installer, not as an extracted or portable application. The official Inno Setup package requires elevation, installs under Program Files, registers the `USBCDHelper` service as LocalSystem, installs the MttVDD virtual display driver, and registers the webcam COM class under HKLM.

The Scoop manifest deliberately leaves the vendor-managed application directory outside Scoop's versioned folders. This avoids breaking the restrictive ACLs which protect the helper service and webcam DLL. Scoop update and uninstall call the official Inno Setup uninstaller so that the service, virtual display device/driver package, webcam registration, and application files are handled by the publisher's own cleanup logic.

The manifest preserves the user's `%LOCALAPPDATA%\\USBCD\\usbcd.toml` configuration in Scoop `persist` before the official uninstaller removes it, then restores it after updates or reinstalls. The optional VB-CABLE task is excluded from unattended installation; tablet-speaker routing is not configured unless the user installs that separate audio driver. The silent uninstaller also leaves a pre-existing/shared VB-CABLE driver in place.

The installer still triggers UAC because the vendor requires administrator privileges. It runs with `/NORESTART`, so a driver-triggered restart is left to the user. The dedicated CI validation downloads and verifies the setup executable and tests the manifest hooks, but does not execute the driver/service installer on a runner.

Evidence reviewed on 2026-12-05:

- [USBCD v0.6.28 release and SHA-256](https://github.com/samuelgoestomars2607/USBCD/releases/tag/v0.6.28)
- [Official Inno Setup definition](https://github.com/samuelgoestomars2607/USBCD/blob/main/installer/USBCD.iss)
- [Official privileged setup helper](https://github.com/samuelgoestomars2607/USBCD/blob/main/installer/setup-helper.ps1)
- [Official application configuration path](https://github.com/samuelgoestomars2607/USBCD/blob/main/host/src/config.rs)
