ZL BlueGuard V6 Animated Report - Integration Package

FILES
- ZL_BlueGuard_V6_Animated_ONE_CLICK.bat
- ZL_BlueGuard_Apply_Animated_Design.ps1

REQUIREMENT
Keep BOTH files beside your EXISTING original scanner:
  ZL_BlueGuard_V6_ULTIMATE.ps1 (or a filename beginning with ZL_BlueGuard_V6_ULTIMATE)

RUN
1. Copy these two package files into the same folder as the original V6 scanner.
2. Right-click ZL_BlueGuard_V6_Animated_ONE_CLICK.bat -> Run as administrator.
3. It runs your original scanner first.
4. After the scan completes successfully, it finds the newest
   Reports\...\ZL_BlueGuard_ULTIMATE_Report.html and applies the animated UI.
5. It saves a .pre-animated.bak backup beside the HTML before modifying it.
6. It automatically opens the finished HTML report in your default browser.

NOTES
- This package does not replace or modify the scanner's evidence-collection logic.
- It only decorates the generated HTML after the original scanner succeeds.
- If your scanner uses a different report filename or stores Reports outside its own folder,
  the launcher will report that it could not find the report.
- This does not fix security findings or make the device hacker-proof.
- Use only on a computer you own or are authorized to audit.
