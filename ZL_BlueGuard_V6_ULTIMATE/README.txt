ZL BLUEGUARD V6.0 ULTIMATE — FIXED PACKAGE
==========================================

Portable, read-only Windows security posture and evidence collector.

REQUIREMENTS
- Windows 10 or Windows 11
- Windows PowerShell 5.1 or later
- Administrator rights recommended for the broadest collection

STANDARD RUN
1. Copy this entire folder to a local folder or USB drive.
2. Review the PowerShell source before execution.
3. Right-click ZL_BlueGuard_ONE_CLICK.bat -> Run as administrator.
4. Approve elevation only if you trust the source.
5. Wait for AUDIT COMPLETE.
6. Open the generated HTML report under Reports.

ANIMATED REPORT
Keep all three files in this folder:
- ZL_BlueGuard_V6_ULTIMATE.ps1
- ZL_BlueGuard_V6_Animated_ONE_CLICK.bat
- ZL_BlueGuard_Apply_Animated_Design.ps1

Run ZL_BlueGuard_V6_Animated_ONE_CLICK.bat as administrator.
The helper decorates the newest matching HTML report and saves a
.pre-animated.bak copy before changing the report.

OUTPUT
Reports\<computer>_<timestamp>\ contains an HTML report, JSON evidence,
CSV findings/sections, and a PowerShell transcript.

PRIVACY WARNING
Do not publish Reports or raw evidence. Reports may contain computer/user
names, BIOS serials, MAC/IP/DNS details, USB identifiers, installed apps,
scheduled-task actions and service paths. Redact identifiers before sharing.

SCOPE AND LIMITATIONS
The scanner is intended for local inventory. It does not intentionally
upload or download data, and it does not automatically delete, quarantine,
or change security policy. Findings are heuristic leads, not proof of
compromise. Missing evidence is UNKNOWN, not CLEAN. This tool cannot certify
that a device is malware-free or unhackable.

Use only on systems you own or are authorized to inspect.
