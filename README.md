# ZL BlueGuard V6.0 ULTIMATE

**Portable, read-only Windows security posture and evidence collector**

ZL BlueGuard is a defensive inspection utility for Windows 10/11. It collects selected system-security configuration and endpoint evidence, then creates a local HTML dashboard plus CSV/JSON evidence files.

> **Important:** ZL BlueGuard is an inspection aid, not an antivirus product, penetration-testing framework, malware-removal tool, or certification that a device is secure.

## Project status

- Version: **6.0 ULTIMATE**
- Platform: Windows 10 / Windows 11
- Runtime: Windows PowerShell 5.1 or later
- Execution: Administrator recommended for broader evidence collection
- Network behavior: The V6 scanner source is designed for local collection and contains no intentional network upload/download logic.
- Remediation: No automatic cleanup, deletion, quarantine, or security-policy changes are performed by the V6 scanner.

## Features

- Windows version, build, architecture, firmware and Secure Boot/TPM posture
- Windows Firewall profiles and network profile information
- Listening TCP ports and Remote Desktop setting
- Local users and local Administrators group membership
- Startup Run keys, non-Microsoft scheduled tasks and running automatic services
- UAC, SMB1, SMB shares and BitLocker status
- Hosts file, proxy and DNS client configuration
- Connected USB storage and removable-drive `autorun.inf` presence
- Recent System event errors and installed application inventory
- HTML dashboard and CSV/JSON evidence exports

The tool uses heuristic review flags. A flag is a lead for human review, **not proof of malware**.

## Quick start

1. Copy the `ZL_BlueGuard_V6_ULTIMATE` folder to a local folder or USB drive.
2. Review the scripts before running them.
3. Right-click `ZL_BlueGuard_ONE_CLICK.bat` and choose **Run as administrator**.
4. Approve the Windows elevation prompt if you trust the source.
5. Wait for `AUDIT COMPLETE`.
6. Open the generated HTML report in the `Reports` subfolder.

For the animated report, keep these files beside the original scanner:
- `ZL_BlueGuard_V6_ULTIMATE.ps1`
- `ZL_BlueGuard_V6_Animated_ONE_CLICK.bat`
- `ZL_BlueGuard_Apply_Animated_Design.ps1`

Then run `ZL_BlueGuard_V6_Animated_ONE_CLICK.bat` as administrator.

## Output files

Each run creates a timestamped folder under `Reports` containing:
- `ZL_BlueGuard_ULTIMATE_Report.html` — human-readable dashboard
- `ZL_BlueGuard_Evidence.json` — structured summary and collected sections
- `Findings.csv` — heuristic findings
- Section-specific CSV files
- `ZL_BlueGuard_Evidence.txt` — PowerShell transcript

## Privacy and data handling

**Do not publish generated reports or raw evidence.** Reports can contain sensitive device information, including:
- Computer name and Windows account name
- BIOS serial number and device identifiers
- MAC addresses, IP/DNS/network configuration and listening ports
- Installed applications, scheduled task names/actions and service paths
- USB device model and Plug-and-Play identifiers

The `.gitignore` excludes `Reports/`, logs, archives, common credential files and key files. This is a safety net, not a substitute for reviewing `git status` and the exact staged file list before every commit.

Before sharing a report with a teacher or reviewer, redact personal identifiers and obtain permission from the device owner.

## Security model and limitations

- The V6 scanner is intended to perform local inventory and read-only checks.
- Administrator privileges improve collection coverage but also increase the impact of running untrusted code. Inspect the source first.
- The launchers use PowerShell `-ExecutionPolicy Bypass` for the current process so the included script can run. This does **not** establish that the script is safe or signed.
- The scanner does not prove absence of malware, firmware compromise, unknown vulnerabilities, persistence mechanisms outside its coverage, or malicious hardware.
- Some commands may be unavailable or denied on particular Windows editions/configurations. Missing evidence must be treated as **unknown**, not clean.
- The animated report helper modifies only the generated HTML report and creates a `.pre-animated.bak` backup. It does not change the scanner's evidence-collection logic.
- Review findings manually and confirm publishers/signatures before taking action.

## Repository layout

```text
.
├── README.md
├── CHANGELOG.md
├── SECURITY.md
├── LICENSE.txt
├── .gitignore
└── ZL_BlueGuard_V6_ULTIMATE/
    ├── README.txt
    ├── README_ZL_BlueGuard_V6_Animated_Integration.txt
    ├── ZL_BlueGuard_V6_ULTIMATE.ps1
    ├── ZL_BlueGuard_ONE_CLICK.bat
    ├── ZL_BlueGuard_V6_Animated_ONE_CLICK.bat
    └── ZL_BlueGuard_Apply_Animated_Design.ps1
```

## Responsible use

Use only on computers you own or are explicitly authorized to inspect. Do not use this tool to access, modify, or monitor another person's device without permission.

## Feedback

For bugs, include the Windows edition/build, PowerShell version, the exact command, and a redacted error message. Never attach raw reports, tokens, passwords, serial numbers, or private network details to a public issue.
