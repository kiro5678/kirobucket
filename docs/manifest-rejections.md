# Manifest Compatibility Exceptions

## USBCD 0.6.28 — rejected for Scoop installation

USBCD currently publishes a Windows setup executable, not a portable archive. Its official Inno Setup project declares `PrivilegesRequired=admin` and installs into Program Files by default. The setup does considerably more than copy application files:

- Installs a virtual display driver and creates the `Root\\MttVDD` device.
- Registers `USBCDHelper` as a Windows service running as LocalSystem.
- Registers the tablet webcam COM class under HKLM.
- May install the optional VB-CABLE virtual audio driver.
- Hardens the application directory and system data directories with explicit ACLs. The installer source explains that only Administrators may modify the app directory because the helper service and webcam run with system privileges.
- The official uninstaller has to stop/remove the service, device, driver package, camera service lock, and related scheduled-task remnants.

This is incompatible with the normal Scoop lifecycle. The app-folder ACL hardening can prevent a normal-user Scoop process from replacing or deleting version files. In addition, installing and removing the service and kernel/display/audio driver packages requires privileged system changes that cannot safely be represented as ordinary extraction and file cleanup. A manifest that merely extracts the setup would leave the application non-functional; a manifest that silently runs the installer would make Scoop responsible for privileged system state and driver removal.

For those reasons, no `usbcd.json` manifest is provided. Use the publisher's official installer when you intentionally want its system-level driver, service, and webcam integration.

Evidence reviewed on 2026-12-05:

- [USBCD v0.6.28 release](https://github.com/samuelgoestomars2607/USBCD/releases/tag/v0.6.28)
- [Official Inno Setup definition](https://github.com/samuelgoestomars2607/USBCD/blob/main/installer/USBCD.iss)
- [Official privileged setup helper](https://github.com/samuelgoestomars2607/USBCD/blob/main/installer/setup-helper.ps1)
- [Official installer build script](https://github.com/samuelgoestomars2607/USBCD/blob/main/installer/build-installer.ps1)
