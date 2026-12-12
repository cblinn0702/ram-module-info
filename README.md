# RAM Module Info

A PowerShell script that displays information Windows reports about installed RAM modules, including manufacturer, part number, memory generation, form factor, capacity, configured and rated data rates, voltage, bus widths, and all other reported module properties. It also shows memory-array details when available.

## Run

1. Download `Get-RamInfo.ps1` from this repository.
2. Open PowerShell in the folder where you saved it.
3. Run:

   ```powershell
   .\Get-RamInfo.ps1
   ```

The report is displayed in the PowerShell window; it is not saved to a text file. Press Enter when finished. Some fields may show as not reported if the system firmware does not provide them.
