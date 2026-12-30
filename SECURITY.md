# Security Policy

## Supported Versions

| Version | Supported |
| :--- | :--- |
| `3.1.x` | Yes |
| `< 3.1.0` | No |

## Download & Integrity Verification

Download official releases only from **[GitHub Releases](https://github.com/HugoNguyenAn/XSnip/releases/latest)** and verify checksums against [`SHA256SUMS.txt`](SHA256SUMS.txt):

```powershell
Get-FileHash .\XSnip-v3.1.1-Setup.zip -Algorithm SHA256
```

## Windows Warnings & Privileges

- **Code Signing:** Releases are currently unsigned. Windows SmartScreen may show a warning on first run, and Windows 11 Smart App Control (`State=1/2`) may block unsigned executables.
- **Administrator Task (`RunLevel=Highest`):** Setup registers a single Task Scheduler entry so low-level capture hooks and Raw Input touchpad gestures continue working over elevated windows (such as Task Manager or Admin Terminal).
- **Offline Operation:** XSnip operates locally with zero telemetry, zero cloud uploads, and zero ads.
- **Diagnostics:** [`XSnip_Diagnose_And_Fix.cmd`](XSnip_Diagnose_And_Fix.cmd) inspects Mark-of-the-Web, Smart App Control, and Task Scheduler state without modifying Windows Defender settings.

## Reporting a Vulnerability

Please report security issues privately via **Security → Advisories → Report a vulnerability** on this repository rather than opening a public issue.
