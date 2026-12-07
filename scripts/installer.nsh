; Pealos NSIS hooks (electron-builder `nsis.include`).
;
; Installing over a running Pealos, or uninstalling it, closes the app
; without letting it restore the Windows proxy. If the proxy still points at
; a local Pealos endpoint, switch it off so the user keeps their internet.
; Also remove Pealos's login entries, so nothing keeps calling a removed exe.
;
; Pealos sets only the PAC address (AutoConfigURL) now; 2.5.4 and earlier
; also set a manual SOCKS proxy (ProxyServer "socks=127.0.0.1:<port>") and
; switched it on. Both are recognised. ProxyEnable is switched off only along
; with that manual proxy: with the PAC alone it is the user's own setting.

!include LogicLib.nsh
!include WinVer.nsh
!include WinMessages.nsh

!define PEALOS_INET "Software\Microsoft\Windows\CurrentVersion\Internet Settings"

!macro pealosResetProxy
  ReadRegStr $0 HKCU "${PEALOS_INET}" "ProxyServer"
  StrCpy $1 $0 16
  ReadRegStr $2 HKCU "${PEALOS_INET}" "AutoConfigURL"
  StrCpy $3 $2 17
  StrCpy $5 $2 "" -10
  ${If} $1 == "socks=127.0.0.1:"
    WriteRegDWORD HKCU "${PEALOS_INET}" "ProxyEnable" 0
    DeleteRegValue HKCU "${PEALOS_INET}" "ProxyServer"
    ReadRegStr $4 HKCU "${PEALOS_INET}" "ProxyOverride"
    ${If} $4 == "<local>;127.*;10.*;172.16.*;192.168.*;localhost"
      DeleteRegValue HKCU "${PEALOS_INET}" "ProxyOverride"
    ${EndIf}
  ${EndIf}
  ; Ours is http://127.0.0.1:<port>/proxy.pac; another local tool's PAC stays.
  ${If} $3 == "http://127.0.0.1:"
  ${AndIf} $5 == "/proxy.pac"
    DeleteRegValue HKCU "${PEALOS_INET}" "AutoConfigURL"
  ${EndIf}
  DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\RunOnce" "PealosProxyRestore"
!macroend

; Clear any stale http://127.0.0.1:<port>/proxy.pac from WinINet Connections
; (DefaultConnectionSettings / SavedLegacySettings), even if AutoConfigURL was
; already removed from Internet Settings.
!macro pealosWinInetClear
  ${If} ${FileExists} "$INSTDIR\resources\app.asar.unpacked\electron\tools\core\win32-x64\pealos-core.exe"
    nsExec::Exec `"$INSTDIR\resources\app.asar.unpacked\electron\tools\core\win32-x64\pealos-core.exe" --wininet-clear --only-ours`
    Pop $0
  ${Else}
    nsExec::Exec `"$SYSDIR\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NonInteractive -ExecutionPolicy Bypass -EncodedCommand JABrACAAPQAgACcASABLAEMAVQA6AFwAUwBvAGYAdAB3AGEAcgBlAFwATQBpAGMAcgBvAHMAbwBmAHQAXABXAGkAbgBkAG8AdwBzAFwAQwB1AHIAcgBlAG4AdABWAGUAcgBzAGkAbwBuAFwASQBuAHQAZQByAG4AZQB0ACAAUwBlAHQAdABpAG4AZwBzACcACgAkAGEAIAA9ACAAKABHAGUAdAAtAEkAdABlAG0AUAByAG8AcABlAHIAdAB5ACAALQBMAGkAdABlAHIAYQBsAFAAYQB0AGgAIAAkAGsAIAAtAE4AYQBtAGUAIABBAHUAdABvAEMAbwBuAGYAaQBnAFUAUgBMACAALQBFAHIAcgBvAHIAQQBjAHQAaQBvAG4AIABTAGkAbABlAG4AdABsAHkAQwBvAG4AdABpAG4AdQBlACkALgBBAHUAdABvAEMAbwBuAGYAaQBnAFUAUgBMAAoAJABjACAAPQAgAEcAZQB0AC0ASQB0AGUAbQBQAHIAbwBwAGUAcgB0AHkAIAAtAEwAaQB0AGUAcgBhAGwAUABhAHQAaAAgACgAJABrACAAKwAgACcAXABDAG8AbgBuAGUAYwB0AGkAbwBuAHMAJwApACAALQBFAHIAcgBvAHIAQQBjAHQAaQBvAG4AIABTAGkAbABlAG4AdABsAHkAQwBvAG4AdABpAG4AdQBlAAoAJAByAGUAIAA9ACAAJwBoAHQAdABwADoALwAvADEAMgA3AFwALgAwAFwALgAwAFwALgAxADoAXABkACsALwBwAHIAbwB4AHkAXAAuAHAAYQBjACcACgAkAGgAaQB0ACAAPQAgACgAJABhACAALQBtAGEAdABjAGgAIAAoACcAXgAnACAAKwAgACQAcgBlACAAKwAgACcAJAAnACkAKQAKAGYAbwByAGUAYQBjAGgAIAAoACQAbgAgAGkAbgAgAEAAKAAnAEQAZQBmAGEAdQBsAHQAQwBvAG4AbgBlAGMAdABpAG8AbgBTAGUAdAB0AGkAbgBnAHMAJwAsACcAUwBhAHYAZQBkAEwAZQBnAGEAYwB5AFMAZQB0AHQAaQBuAGcAcwAnACkAKQAgAHsACgAgACAAJABiACAAPQAgACQAYwAuACQAbgAKACAAIABpAGYAIAAoACQAYgAgAC0AaQBzACAAWwBiAHkAdABlAFsAXQBdACAALQBhAG4AZAAgACgAWwBUAGUAeAB0AC4ARQBuAGMAbwBkAGkAbgBnAF0AOgA6AEEAUwBDAEkASQAuAEcAZQB0AFMAdAByAGkAbgBnACgAJABiACkAIAAtAG0AYQB0AGMAaAAgACQAcgBlACkAKQAgAHsAIAAkAGgAaQB0ACAAPQAgACQAdAByAHUAZQAgAH0ACgB9AAoAaQBmACAAKAAkAGgAaQB0ACkAIAB7AAoAIAAgACQAcwByAGMAIAA9ACAAJwB1AHMAaQBuAGcAIABTAHkAcwB0AGUAbQA7ACAAdQBzAGkAbgBnACAAUwB5AHMAdABlAG0ALgBSAHUAbgB0AGkAbQBlAC4ASQBuAHQAZQByAG8AcABTAGUAcgB2AGkAYwBlAHMAOwAgAHAAdQBiAGwAaQBjACAAcwB0AGEAdABpAGMAIABjAGwAYQBzAHMAIABQAGUAYQBsAG8AcwBXACAAewAgAFsAUwB0AHIAdQBjAHQATABhAHkAbwB1AHQAKABMAGEAeQBvAHUAdABLAGkAbgBkAC4AUwBlAHEAdQBlAG4AdABpAGEAbAApAF0AIABwAHUAYgBsAGkAYwAgAHMAdAByAHUAYwB0ACAATAAgAHsAIABwAHUAYgBsAGkAYwAgAHUAaQBuAHQAIABzADsAIABwAHUAYgBsAGkAYwAgAEkAbgB0AFAAdAByACAAYwA7ACAAcAB1AGIAbABpAGMAIAB1AGkAbgB0ACAAbgAsAGUAOwAgAHAAdQBiAGwAaQBjACAASQBuAHQAUAB0AHIAIABwADsAIAB9ACAAWwBEAGwAbABJAG0AcABvAHIAdAAoACIAdwBpAG4AaQBuAGUAdAAuAGQAbABsACIAKQBdACAAcAB1AGIAbABpAGMAIABzAHQAYQB0AGkAYwAgAGUAeAB0AGUAcgBuACAAYgBvAG8AbAAgAEkAbgB0AGUAcgBuAGUAdABRAHUAZQByAHkATwBwAHQAaQBvAG4AVwAoAEkAbgB0AFAAdAByACAAaAAsAHUAaQBuAHQAIABvACwAcgBlAGYAIABMACAAbAAsAHIAZQBmACAAdQBpAG4AdAAgAHoAKQA7ACAAWwBEAGwAbABJAG0AcABvAHIAdAAoACIAdwBpAG4AaQBuAGUAdAAuAGQAbABsACIAKQBdACAAcAB1AGIAbABpAGMAIABzAHQAYQB0AGkAYwAgAGUAeAB0AGUAcgBuACAAYgBvAG8AbAAgAEkAbgB0AGUAcgBuAGUAdABTAGUAdABPAHAAdABpAG8AbgBXACgASQBuAHQAUAB0AHIAIABoACwAdQBpAG4AdAAgAG8ALAByAGUAZgAgAEwAIABsACwAdQBpAG4AdAAgAHoAKQA7ACAAWwBEAGwAbABJAG0AcABvAHIAdAAoACIAdwBpAG4AaQBuAGUAdAAuAGQAbABsACIAKQBdACAAcAB1AGIAbABpAGMAIABzAHQAYQB0AGkAYwAgAGUAeAB0AGUAcgBuACAAYgBvAG8AbAAgAEkAbgB0AGUAcgBuAGUAdABTAGUAdABPAHAAdABpAG8AbgBXACgASQBuAHQAUAB0AHIAIABoACwAdQBpAG4AdAAgAG8ALABJAG4AdABQAHQAcgAgAGIALAB1AGkAbgB0ACAAegApADsAIABwAHUAYgBsAGkAYwAgAHMAdABhAHQAaQBjACAAdgBvAGkAZAAgAEMAbABlAGEAcgAoACkAIAB7ACAAaQBuAHQAIAB2AHMAegAgAD0AIABJAG4AdABQAHQAcgAuAFMAaQB6AGUAIAA9AD0AIAA4ACAAPwAgADgAIAA6ACAAMAA7ACAAaQBuAHQAIABvAHMAegAgAD0AIABJAG4AdABQAHQAcgAuAFMAaQB6AGUAIAA9AD0AIAA4ACAAPwAgADEANgAgADoAIAAxADIAOwAgAGkAbgB0ACAAdgBvAGYAZgAgAD0AIABJAG4AdABQAHQAcgAuAFMAaQB6AGUAIAA9AD0AIAA4ACAAPwAgADgAIAA6ACAANAA7ACAASQBuAHQAUAB0AHIAIABwACAAPQAgAE0AYQByAHMAaABhAGwALgBBAGwAbABvAGMAQwBvAFQAYQBzAGsATQBlAG0AKABvAHMAegAgACoAIAAyACkAOwAgAGYAbwByACAAKABpAG4AdAAgAGkAIAA9ACAAMAA7ACAAaQAgADwAIABvAHMAegAgACoAIAAyADsAIABpACsAKwApACAATQBhAHIAcwBoAGEAbAAuAFcAcgBpAHQAZQBCAHkAdABlACgAcAAsACAAaQAsACAAMAApADsAIABNAGEAcgBzAGgAYQBsAC4AVwByAGkAdABlAEkAbgB0ADMAMgAoAHAALAAgADAALAAgADEAKQA7ACAATQBhAHIAcwBoAGEAbAAuAFcAcgBpAHQAZQBJAG4AdAAzADIAKABwACwAIABvAHMAegAsACAANAApADsAIAB2AGEAcgAgAGwAIAA9ACAAbgBlAHcAIABMACAAewAgAHMAIAA9ACAAKAB1AGkAbgB0ACkATQBhAHIAcwBoAGEAbAAuAFMAaQB6AGUATwBmACgAdAB5AHAAZQBvAGYAKABMACkAKQAsACAAbgAgAD0AIAAyACwAIABwACAAPQAgAHAAIAB9ADsAIAB1AGkAbgB0ACAAegAgAD0AIABsAC4AcwAsACAAZgBsACAAPQAgADEAOwAgAGkAZgAgACgASQBuAHQAZQByAG4AZQB0AFEAdQBlAHIAeQBPAHAAdABpAG8AbgBXACgASQBuAHQAUAB0AHIALgBaAGUAcgBvACwAIAA3ADUALAAgAHIAZQBmACAAbAAsACAAcgBlAGYAIAB6ACkAKQAgAGYAbAAgAD0AIAAoAHUAaQBuAHQAKQBNAGEAcgBzAGgAYQBsAC4AUgBlAGEAZABJAG4AdAAzADIAKABwACwAIAB2AG8AZgBmACkAOwAgAE0AYQByAHMAaABhAGwALgBXAHIAaQB0AGUASQBuAHQAMwAyACgAcAAsACAAdgBvAGYAZgAsACAAKABpAG4AdAApACgAKABmAGwAIAAmACAAfgA0AHUAKQAgAHwAIAAxAHUAKQApADsAIABNAGEAcgBzAGgAYQBsAC4AVwByAGkAdABlAEkAbgB0AFAAdAByACgAcAAsACAAbwBzAHoAIAArACAAdgBvAGYAZgAsACAASQBuAHQAUAB0AHIALgBaAGUAcgBvACkAOwAgAEkAbgB0AGUAcgBuAGUAdABTAGUAdABPAHAAdABpAG8AbgBXACgASQBuAHQAUAB0AHIALgBaAGUAcgBvACwAIAA3ADUALAAgAHIAZQBmACAAbAAsACAAbAAuAHMAKQA7ACAASQBuAHQAZQByAG4AZQB0AFMAZQB0AE8AcAB0AGkAbwBuAFcAKABJAG4AdABQAHQAcgAuAFoAZQByAG8ALAAgADMAOQAsACAASQBuAHQAUAB0AHIALgBaAGUAcgBvACwAIAAwACkAOwAgAEkAbgB0AGUAcgBuAGUAdABTAGUAdABPAHAAdABpAG8AbgBXACgASQBuAHQAUAB0AHIALgBaAGUAcgBvACwAIAAzADcALAAgAEkAbgB0AFAAdAByAC4AWgBlAHIAbwAsACAAMAApADsAIABNAGEAcgBzAGgAYQBsAC4ARgByAGUAZQBDAG8AVABhAHMAawBNAGUAbQAoAHAAKQA7ACAAfQAgAH0AJwAKACAAIABBAGQAZAAtAFQAeQBwAGUAIAAtAFQAeQBwAGUARABlAGYAaQBuAGkAdABpAG8AbgAgACQAcwByAGMACgAgACAAWwBQAGUAYQBsAG8AcwBXAF0AOgA6AEMAbABlAGEAcgAoACkACgB9AA==`
    Pop $0
  ${EndIf}
!macroend

; Discord app mode points the Discord app's updater at Pealos (one line in
; Discord's settings.json). Take our line out, so Discord keeps working once
; Pealos is gone. Only our own loopback value is removed; written without a
; byte-order mark, which Discord's JSON reader would reject.
!macro pealosDiscordCleanup
  nsExec::Exec `powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -Command "foreach ($$d in 'discord','discordptb','discordcanary','discorddevelopment') { $$f = Join-Path $$env:APPDATA ($$d + '\settings.json'); if (Test-Path -LiteralPath $$f) { try { $$j = [IO.File]::ReadAllText($$f) | ConvertFrom-Json; if ([string]$$j.NEW_UPDATE_ENDPOINT -match '^http://127\.0\.0\.1:\d+/$$') { $$j.PSObject.Properties.Remove('NEW_UPDATE_ENDPOINT'); [IO.File]::WriteAllText($$f, ($$j | ConvertTo-Json -Depth 32)) } } catch {} } }"`
  Pop $0
!macroend

; Microsoft Store apps reach Pealos through loopback exemptions it added
; (electron/store-apps.js), listed under HKCU\Software\Pealos\LoopbackExemptions,
; one value per SID (before: the LoopbackExempt value, the SIDs joined by ';';
; read too). Take out those, and only those: an exemption the user had is not
; in the list. PowerShell reads the list, not NSIS, whose strings end at 8192
; characters (a long list would read as nothing), so this always runs; with
; no SIDs it does nothing and nothing is asked. Each entry must be an app
; container SID before it reaches CheckNetIsolation, which runs elevated (one
; administrator prompt) from a script that reads them from a file; the file's
; path reaches that script as base64, never inside quotes, so any character
; in TEMP works, and the script deletes it once read. The PowerShell started
; from here is the 32-bit one, so that script reaches the 64-bit tool through
; Sysnative. The list goes once it ran.
!macro pealosLoopbackCleanup
  nsExec::Exec `powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -Command "$$k = 'HKCU:\Software\Pealos'; $$r = Join-Path $$k 'LoopbackExemptions'; $$v = [string](Get-ItemProperty -LiteralPath $$k -Name LoopbackExempt -ErrorAction SilentlyContinue).LoopbackExempt; $$o = Get-Item -LiteralPath $$r -ErrorAction SilentlyContinue; $$ids = @(@($$v -split ';') + @(if ($$o) { $$o.GetValueNames() }) | Where-Object { $$_ -match '^S-1-15-2(-\d{1,10}){7}$$' } | Select-Object -Unique); $$done = $$true; if ($$ids.Count) { $$done = $$false; $$f = Join-Path ([IO.Path]::GetTempPath()) ('pealos-lb-' + [guid]::NewGuid().ToString('N') + '.txt'); [IO.File]::WriteAllLines($$f, [string[]]$$ids); $$b = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($$f)); $$c = '$$f = [Text.Encoding]::Unicode.GetString([Convert]::FromBase64String(''' + $$b + ''')); $$l = [IO.File]::ReadAllLines($$f); Remove-Item -LiteralPath $$f -Force -ErrorAction SilentlyContinue; $$n = if ([Environment]::Is64BitOperatingSystem -and -not [Environment]::Is64BitProcess) { ''Sysnative'' } else { ''System32'' }; $$t = Join-Path $$env:SystemRoot ($$n + ''\CheckNetIsolation.exe''); foreach ($$s in $$l) { if ($$s -match ''^S-1-15-2(-\d{1,10}){7}$$'') { & $$t LoopbackExempt -d (''-p='' + $$s) | Out-Null } }'; $$e = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($$c)); try { Start-Process -FilePath (Join-Path $$env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe') -ArgumentList ('-NoProfile -NonInteractive -ExecutionPolicy Bypass -WindowStyle Hidden -EncodedCommand JABrACAAPQAgACcASABLAEMAVQA6AFwAUwBvAGYAdAB3AGEAcgBlAFwATQBpAGMAcgBvAHMAbwBmAHQAXABXAGkAbgBkAG8AdwBzAFwAQwB1AHIAcgBlAG4AdABWAGUAcgBzAGkAbwBuAFwASQBuAHQAZQByAG4AZQB0ACAAUwBlAHQAdABpAG4AZwBzACcACgAkAGEAIAA9ACAAKABHAGUAdAAtAEkAdABlAG0AUAByAG8AcABlAHIAdAB5ACAALQBMAGkAdABlAHIAYQBsAFAAYQB0AGgAIAAkAGsAIAAtAE4AYQBtAGUAIABBAHUAdABvAEMAbwBuAGYAaQBnAFUAUgBMACAALQBFAHIAcgBvAHIAQQBjAHQAaQBvAG4AIABTAGkAbABlAG4AdABsAHkAQwBvAG4AdABpAG4AdQBlACkALgBBAHUAdABvAEMAbwBuAGYAaQBnAFUAUgBMAAoAJABjACAAPQAgAEcAZQB0AC0ASQB0AGUAbQBQAHIAbwBwAGUAcgB0AHkAIAAtAEwAaQB0AGUAcgBhAGwAUABhAHQAaAAgACgAJABrACAAKwAgACcAXABDAG8AbgBuAGUAYwB0AGkAbwBuAHMAJwApACAALQBFAHIAcgBvAHIAQQBjAHQAaQBvAG4AIABTAGkAbABlAG4AdABsAHkAQwBvAG4AdABpAG4AdQBlAAoAJAByAGUAIAA9ACAAJwBoAHQAdABwADoALwAvADEAMgA3AFwALgAwAFwALgAwAFwALgAxADoAXABkACsALwBwAHIAbwB4AHkAXAAuAHAAYQBjACcACgAkAGgAaQB0ACAAPQAgACgAJABhACAALQBtAGEAdABjAGgAIAAoACcAXgAnACAAKwAgACQAcgBlACAAKwAgACcAJAAnACkAKQAKAGYAbwByAGUAYQBjAGgAIAAoACQAbgAgAGkAbgAgAEAAKAAnAEQAZQBmAGEAdQBsAHQAQwBvAG4AbgBlAGMAdABpAG8AbgBTAGUAdAB0AGkAbgBnAHMAJwAsACcAUwBhAHYAZQBkAEwAZQBnAGEAYwB5AFMAZQB0AHQAaQBuAGcAcwAnACkAKQAgAHsACgAgACAAJABiACAAPQAgACQAYwAuACQAbgAKACAAIABpAGYAIAAoACQAYgAgAC0AaQBzACAAWwBiAHkAdABlAFsAXQBdACAALQBhAG4AZAAgACgAWwBUAGUAeAB0AC4ARQBuAGMAbwBkAGkAbgBnAF0AOgA6AEEAUwBDAEkASQAuAEcAZQB0AFMAdAByAGkAbgBnACgAJABiACkAIAAtAG0AYQB0AGMAaAAgACQAcgBlACkAKQAgAHsAIAAkAGgAaQB0ACAAPQAgACQAdAByAHUAZQAgAH0ACgB9AAoAaQBmACAAKAAkAGgAaQB0ACkAIAB7AAoAIAAgACQAcwByAGMAIAA9ACAAJwB1AHMAaQBuAGcAIABTAHkAcwB0AGUAbQA7ACAAdQBzAGkAbgBnACAAUwB5AHMAdABlAG0ALgBSAHUAbgB0AGkAbQBlAC4ASQBuAHQAZQByAG8AcABTAGUAcgB2AGkAYwBlAHMAOwAgAHAAdQBiAGwAaQBjACAAcwB0AGEAdABpAGMAIABjAGwAYQBzAHMAIABQAGUAYQBsAG8AcwBXACAAewAgAFsAUwB0AHIAdQBjAHQATABhAHkAbwB1AHQAKABMAGEAeQBvAHUAdABLAGkAbgBkAC4AUwBlAHEAdQBlAG4AdABpAGEAbAApAF0AIABwAHUAYgBsAGkAYwAgAHMAdAByAHUAYwB0ACAATAAgAHsAIABwAHUAYgBsAGkAYwAgAHUAaQBuAHQAIABzADsAIABwAHUAYgBsAGkAYwAgAEkAbgB0AFAAdAByACAAYwA7ACAAcAB1AGIAbABpAGMAIAB1AGkAbgB0ACAAbgAsAGUAOwAgAHAAdQBiAGwAaQBjACAASQBuAHQAUAB0AHIAIABwADsAIAB9ACAAWwBEAGwAbABJAG0AcABvAHIAdAAoACIAdwBpAG4AaQBuAGUAdAAuAGQAbABsACIAKQBdACAAcAB1AGIAbABpAGMAIABzAHQAYQB0AGkAYwAgAGUAeAB0AGUAcgBuACAAYgBvAG8AbAAgAEkAbgB0AGUAcgBuAGUAdABRAHUAZQByAHkATwBwAHQAaQBvAG4AVwAoAEkAbgB0AFAAdAByACAAaAAsAHUAaQBuAHQAIABvACwAcgBlAGYAIABMACAAbAAsAHIAZQBmACAAdQBpAG4AdAAgAHoAKQA7ACAAWwBEAGwAbABJAG0AcABvAHIAdAAoACIAdwBpAG4AaQBuAGUAdAAuAGQAbABsACIAKQBdACAAcAB1AGIAbABpAGMAIABzAHQAYQB0AGkAYwAgAGUAeAB0AGUAcgBuACAAYgBvAG8AbAAgAEkAbgB0AGUAcgBuAGUAdABTAGUAdABPAHAAdABpAG8AbgBXACgASQBuAHQAUAB0AHIAIABoACwAdQBpAG4AdAAgAG8ALAByAGUAZgAgAEwAIABsACwAdQBpAG4AdAAgAHoAKQA7ACAAWwBEAGwAbABJAG0AcABvAHIAdAAoACIAdwBpAG4AaQBuAGUAdAAuAGQAbABsACIAKQBdACAAcAB1AGIAbABpAGMAIABzAHQAYQB0AGkAYwAgAGUAeAB0AGUAcgBuACAAYgBvAG8AbAAgAEkAbgB0AGUAcgBuAGUAdABTAGUAdABPAHAAdABpAG8AbgBXACgASQBuAHQAUAB0AHIAIABoACwAdQBpAG4AdAAgAG8ALABJAG4AdABQAHQAcgAgAGIALAB1AGkAbgB0ACAAegApADsAIABwAHUAYgBsAGkAYwAgAHMAdABhAHQAaQBjACAAdgBvAGkAZAAgAEMAbABlAGEAcgAoACkAIAB7ACAAaQBuAHQAIAB2AHMAegAgAD0AIABJAG4AdABQAHQAcgAuAFMAaQB6AGUAIAA9AD0AIAA4ACAAPwAgADgAIAA6ACAAMAA7ACAAaQBuAHQAIABvAHMAegAgAD0AIABJAG4AdABQAHQAcgAuAFMAaQB6AGUAIAA9AD0AIAA4ACAAPwAgADEANgAgADoAIAAxADIAOwAgAGkAbgB0ACAAdgBvAGYAZgAgAD0AIABJAG4AdABQAHQAcgAuAFMAaQB6AGUAIAA9AD0AIAA4ACAAPwAgADgAIAA6ACAANAA7ACAASQBuAHQAUAB0AHIAIABwACAAPQAgAE0AYQByAHMAaABhAGwALgBBAGwAbABvAGMAQwBvAFQAYQBzAGsATQBlAG0AKABvAHMAegAgACoAIAAyACkAOwAgAGYAbwByACAAKABpAG4AdAAgAGkAIAA9ACAAMAA7ACAAaQAgADwAIABvAHMAegAgACoAIAAyADsAIABpACsAKwApACAATQBhAHIAcwBoAGEAbAAuAFcAcgBpAHQAZQBCAHkAdABlACgAcAAsACAAaQAsACAAMAApADsAIABNAGEAcgBzAGgAYQBsAC4AVwByAGkAdABlAEkAbgB0ADMAMgAoAHAALAAgADAALAAgADEAKQA7ACAATQBhAHIAcwBoAGEAbAAuAFcAcgBpAHQAZQBJAG4AdAAzADIAKABwACwAIABvAHMAegAsACAANAApADsAIAB2AGEAcgAgAGwAIAA9ACAAbgBlAHcAIABMACAAewAgAHMAIAA9ACAAKAB1AGkAbgB0ACkATQBhAHIAcwBoAGEAbAAuAFMAaQB6AGUATwBmACgAdAB5AHAAZQBvAGYAKABMACkAKQAsACAAbgAgAD0AIAAyACwAIABwACAAPQAgAHAAIAB9ADsAIAB1AGkAbgB0ACAAegAgAD0AIABsAC4AcwAsACAAZgBsACAAPQAgADEAOwAgAGkAZgAgACgASQBuAHQAZQByAG4AZQB0AFEAdQBlAHIAeQBPAHAAdABpAG8AbgBXACgASQBuAHQAUAB0AHIALgBaAGUAcgBvACwAIAA3ADUALAAgAHIAZQBmACAAbAAsACAAcgBlAGYAIAB6ACkAKQAgAGYAbAAgAD0AIAAoAHUAaQBuAHQAKQBNAGEAcgBzAGgAYQBsAC4AUgBlAGEAZABJAG4AdAAzADIAKABwACwAIAB2AG8AZgBmACkAOwAgAE0AYQByAHMAaABhAGwALgBXAHIAaQB0AGUASQBuAHQAMwAyACgAcAAsACAAdgBvAGYAZgAsACAAKABpAG4AdAApACgAKABmAGwAIAAmACAAfgA0AHUAKQAgAHwAIAAxAHUAKQApADsAIABNAGEAcgBzAGgAYQBsAC4AVwByAGkAdABlAEkAbgB0AFAAdAByACgAcAAsACAAbwBzAHoAIAArACAAdgBvAGYAZgAsACAASQBuAHQAUAB0AHIALgBaAGUAcgBvACkAOwAgAEkAbgB0AGUAcgBuAGUAdABTAGUAdABPAHAAdABpAG8AbgBXACgASQBuAHQAUAB0AHIALgBaAGUAcgBvACwAIAA3ADUALAAgAHIAZQBmACAAbAAsACAAbAAuAHMAKQA7ACAASQBuAHQAZQByAG4AZQB0AFMAZQB0AE8AcAB0AGkAbwBuAFcAKABJAG4AdABQAHQAcgAuAFoAZQByAG8ALAAgADMAOQAsACAASQBuAHQAUAB0AHIALgBaAGUAcgBvACwAIAAwACkAOwAgAEkAbgB0AGUAcgBuAGUAdABTAGUAdABPAHAAdABpAG8AbgBXACgASQBuAHQAUAB0AHIALgBaAGUAcgBvACwAIAAzADcALAAgAEkAbgB0AFAAdAByAC4AWgBlAHIAbwAsACAAMAApADsAIABNAGEAcgBzAGgAYQBsAC4ARgByAGUAZQBDAG8AVABhAHMAawBNAGUAbQAoAHAAKQA7ACAAfQAgAH0AJwAKACAAIABBAGQAZAAtAFQAeQBwAGUAIAAtAFQAeQBwAGUARABlAGYAaQBuAGkAdABpAG8AbgAgACQAcwByAGMACgAgACAAWwBQAGUAYQBsAG8AcwBXAF0AOgA6AEMAbABlAGEAcgAoACkACgB9AA=="`
  Pop $0
!macroend

; Games and apps mode puts HTTPS_PROXY in the user's environment, pointing at
; Pealos (electron/app-env.js): the session's part of it (Volatile
; Environment, emptied by Windows at logoff), and up to 2.5.12 the part that is
; kept (Environment). With Pealos gone it would point at nothing, so take it
; out of both. Ours only: PEALOS_APP_PROXY holds the value we wrote, and a
; proxy the user set themselves is left alone. Then tell Explorer, so programs
; started from now on no longer get it. $2 says whether anything was removed.
!macro pealosAppEnvCleanupIn _KEY
  ReadRegStr $0 HKCU "${_KEY}" "PEALOS_APP_PROXY"
  ${If} $0 != ""
    ReadRegStr $1 HKCU "${_KEY}" "HTTPS_PROXY"
    ${If} $1 == $0
      DeleteRegValue HKCU "${_KEY}" "HTTPS_PROXY"
      ReadRegStr $1 HKCU "${_KEY}" "NO_PROXY"
      ${If} $1 == "localhost,127.0.0.1,::1,.local,.localhost,.lan,.internal,.home.arpa,.home,.fritz.box,10.0.0.0/8,172.16.0.0/12,192.168.0.0/16,169.254.0.0/16,100.64.0.0/10,fc00::/7,fe80::/10"
        DeleteRegValue HKCU "${_KEY}" "NO_PROXY"
      ${EndIf}
    ${EndIf}
    DeleteRegValue HKCU "${_KEY}" "PEALOS_APP_PROXY"
    StrCpy $2 "1"
  ${EndIf}
  ; Node.js's switch for reading HTTPS_PROXY, when Pealos set it
  ; (PEALOS_NODE_PROXY says so); a value of the user's own is left alone.
  ReadRegStr $0 HKCU "${_KEY}" "PEALOS_NODE_PROXY"
  ${If} $0 != ""
    ReadRegStr $1 HKCU "${_KEY}" "NODE_USE_ENV_PROXY"
    ${If} $1 == "1"
      DeleteRegValue HKCU "${_KEY}" "NODE_USE_ENV_PROXY"
    ${EndIf}
    DeleteRegValue HKCU "${_KEY}" "PEALOS_NODE_PROXY"
    StrCpy $2 "1"
  ${EndIf}
!macroend

!macro pealosAppEnvCleanup
  StrCpy $2 ""
  !insertmacro pealosAppEnvCleanupIn "Environment"
  !insertmacro pealosAppEnvCleanupIn "Volatile Environment"
  ${If} $2 != ""
    SendMessage ${HWND_BROADCAST} ${WM_SETTINGCHANGE} 0 "STR:Environment" /TIMEOUT=5000
  ${EndIf}
  DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\RunOnce" "PealosAppEnvRestore"
!macroend

; Games and apps mode also points the links of Roblox's programs (roblox-
; player:, roblox-studio:, ...) at Pealos, which starts the program with the
; setting (electron/link-handlers.js). With Pealos gone they would open
; nothing, so put each back as it was: listed under
; HKCU\Software\Pealos\LinkHandlers (one value per class, its data where the
; entry came from), and only while the entry is still ours (its command is the
; one we wrote): one its program wrote again since stays. "user": the original
; command goes back, with its type ("user-expand": REG_EXPAND_SZ); "machine":
; the user had no entry, ours is removed and the machine's applies again. Our
; values beside it go in every case. _ID keeps the labels apart where it is
; used twice in one script.
!macro pealosLinkCleanup _ID
  Push $R5
  Push $R6
  Push $R7
  Push $R8
  Push $R9
  StrCpy $R5 0
  pealosLinkNext${_ID}:
    EnumRegValue $R6 HKCU "Software\Pealos\LinkHandlers" $R5
    StrCmp $R6 "" pealosLinkDone${_ID}
    IntOp $R5 $R5 + 1
    ReadRegStr $R7 HKCU "Software\Classes\$R6\shell\open\command" ""
    ReadRegStr $R8 HKCU "Software\Classes\$R6\shell\open\command" "PealosCommand"
    ReadRegStr $R9 HKCU "Software\Classes\$R6\shell\open\command" "PealosFrom"
    ${If} $R8 != ""
    ${AndIf} $R7 == $R8
      ${If} $R9 == "machine"
        DeleteRegKey HKCU "Software\Classes\$R6"
        Goto pealosLinkNext${_ID}
      ${EndIf}
      ReadRegStr $R7 HKCU "Software\Classes\$R6\shell\open\command" "PealosOriginal"
      ${If} $R7 != ""
        ${If} $R9 == "user-expand"
          WriteRegExpandStr HKCU "Software\Classes\$R6\shell\open\command" "" $R7
        ${Else}
          WriteRegStr HKCU "Software\Classes\$R6\shell\open\command" "" $R7
        ${EndIf}
      ${EndIf}
    ${EndIf}
    DeleteRegValue HKCU "Software\Classes\$R6\shell\open\command" "PealosOriginal"
    DeleteRegValue HKCU "Software\Classes\$R6\shell\open\command" "PealosFrom"
    DeleteRegValue HKCU "Software\Classes\$R6\shell\open\command" "PealosCommand"
    Goto pealosLinkNext${_ID}
  pealosLinkDone${_ID}:
  DeleteRegKey HKCU "Software\Pealos\LinkHandlers"
  DeleteRegKey /ifempty HKCU "Software\Pealos"
  Pop $R9
  Pop $R8
  Pop $R7
  Pop $R6
  Pop $R5
!macroend

; The installer crashed on some first installs: an access violation in
; NSIS's System.dll (offset 0x1581), after which it exits having installed
; nothing — about one fresh install in five on Windows 11 x64, and in 2.4.2's
; installer as well. The cause is electron-builder's per-user folder lookup:
; it asks Windows for the user's Programs folder and then copies a fixed 2 KB
; out of the much shorter string Windows returned, which faults whenever that
; string sits at the end of a memory page. The lookup only runs when no install
; location is recorded yet, so on a first install preInit records the same
; folder Windows would have returned, and the lookup is skipped. Tested: 3 of
; 15 plain first installs crashed, 0 of 15 with the location recorded.
!macro preInit
  !ifndef BUILD_UNINSTALLER
    !insertmacro check64BitAndSetRegView
    ReadRegStr $0 HKLM "${INSTALL_REGISTRY_KEY}" InstallLocation
    ReadRegStr $1 HKCU "${INSTALL_REGISTRY_KEY}" InstallLocation
    ; Only on a first install, where the per-user mode is chosen anyway; an
    ; existing installation, per user or per machine, decides as before.
    ${If} $0 == ""
    ${AndIf} $1 == ""
      WriteRegStr HKCU "${INSTALL_REGISTRY_KEY}" InstallLocation "$LOCALAPPDATA\Programs\${APP_FILENAME}"
    ${EndIf}
  !endif
!macroend

; "Is Pealos running?" for the installer and the uninstaller. electron-
; builder's version starts by reading the installer's own process details
; with GetProcessInfo, raw System::Call code of the same kind (it calls a
; kernel32 function that does not exist on desktop Windows and passes a
; pointer where a length belongs). The installer is not named Pealos.exe,
; so that step is not needed: this does the same job with tasklist and
; taskkill only — ask the app to close, force it if it does not, and ask the
; user if even that fails.
!macro pealosFindApp _OUT
  !ifdef INSTALL_MODE_PER_ALL_USERS
    nsExec::Exec `"$SYSDIR\cmd.exe" /c tasklist /FI "IMAGENAME eq ${APP_EXECUTABLE_FILENAME}" /FO csv | "$SYSDIR\find.exe" "${APP_EXECUTABLE_FILENAME}"`
  !else
    nsExec::Exec `"$SYSDIR\cmd.exe" /c tasklist /FI "USERNAME eq %USERNAME%" /FI "IMAGENAME eq ${APP_EXECUTABLE_FILENAME}" /FO csv | "$SYSDIR\find.exe" "${APP_EXECUTABLE_FILENAME}"`
  !endif
  Pop ${_OUT}
!macroend

!macro pealosKillApp _FORCE
  !ifdef INSTALL_MODE_PER_ALL_USERS
    nsExec::Exec `"$SYSDIR\cmd.exe" /c taskkill ${_FORCE} /im "${APP_EXECUTABLE_FILENAME}"`
  !else
    nsExec::Exec `"$SYSDIR\cmd.exe" /c taskkill ${_FORCE} /im "${APP_EXECUTABLE_FILENAME}" /fi "USERNAME eq %USERNAME%"`
  !endif
  Pop $R0
!macroend

!macro customCheckAppRunning
  !insertmacro pealosFindApp $R0
  ${if} $R0 == 0
    ${ifNot} ${isUpdated}
      MessageBox MB_OKCANCEL|MB_ICONEXCLAMATION "$(appRunning)" /SD IDOK IDOK pealosStop
      Quit
    ${endIf}
    pealosStop:
    DetailPrint `Closing running "${PRODUCT_NAME}"...`
    !insertmacro pealosKillApp ""
    Sleep 300
    StrCpy $R1 0
    pealosLoop:
      IntOp $R1 $R1 + 1
      !insertmacro pealosFindApp $R0
      ${if} $R0 == 0
        Sleep 1000
        !insertmacro pealosKillApp "/f"
        !insertmacro pealosFindApp $R0
        ${if} $R0 == 0
          DetailPrint `Waiting for "${PRODUCT_NAME}" to close.`
          Sleep 2000
          ${if} $R1 > 1
            MessageBox MB_RETRYCANCEL|MB_ICONEXCLAMATION "$(appCannotBeClosed)" /SD IDCANCEL IDRETRY pealosLoop
            Quit
          ${endIf}
          Goto pealosLoop
        ${endIf}
      ${endIf}
  ${endIf}
!macroend

!macro customInit
  ; Electron 43 does not run on Windows 8.1 or earlier. Without this the
  ; installer would succeed and the app would then fail to start with nothing
  ; to explain why, so say it here instead and stop.
  ${IfNot} ${AtLeastWin10}
    MessageBox MB_OK|MB_ICONSTOP \
      "Pealos needs Windows 10 or later.$\r$\n$\r$\n\
Pealos, Windows 10 veya daha yenisini gerektirir."
    Abort
  ${EndIf}
  !insertmacro pealosResetProxy
  !insertmacro pealosWinInetClear
  !insertmacro pealosLinkCleanup "i"
  !insertmacro pealosAppEnvCleanup
!macroend

!macro customUnInstall
  !insertmacro pealosResetProxy
  !insertmacro pealosWinInetClear
  !insertmacro pealosLinkCleanup "u"
  !insertmacro pealosAppEnvCleanup
  ; An update also runs the old uninstaller: keep the user's auto-start then.
  ${ifNot} ${isUpdated}
    !insertmacro pealosDiscordCleanup
    !insertmacro pealosLoopbackCleanup
    DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "Pealos"
    DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "electron.app.Pealos"
    DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "com.pealos.app"
    DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "me.codeshare.pealos"
  ${endIf}
!macroend
