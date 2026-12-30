@echo off
chcp 65001 >nul
title XSnip v3.1.1 - Chan doan va Sua loi tu dong
set "XSNIP_SELF=%~f0"
set "XSNIP_ARGS=%*"
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$t=[System.IO.File]::ReadAllText($env:XSNIP_SELF,[System.Text.Encoding]::UTF8); $m=':__PS'+'_'+'START__'; $i=$t.IndexOf($m); & ([scriptblock]::Create($t.Substring($i+$m.Length)))"
set "RC=%ERRORLEVEL%"
if "%RC%"=="99" exit /b 0
if "%RC%"=="98" exit /b 0
echo.
pause
exit /b %RC%
:__PS_START__

$ErrorActionPreference = 'Continue'

# ------------------------------------------------------------------
# Helpers: safe 32-bit unsigned conversion & Task/NTSTATUS decoder
# ------------------------------------------------------------------
function ConvertTo-UInt32($Val) {
    if ($null -eq $Val) { return [uint32]0 }
    try {
        $n = [int64]$Val
        return [uint32]($n -band 0xFFFFFFFFL)
    } catch {
        return [uint32]0
    }
}

function Decode-TaskResult($RawCode) {
    $Code = ConvertTo-UInt32 $RawCode
    $hex = '0x{0:X8}' -f $Code
    switch ($hex) {
        '0x00000000' { return "0x00000000 (Thanh cong)" }
        '0x00041301' { return "0x00041301 (Task dang chay)" }
        '0x00041303' { return "0x00041303 (Task chua tung chay)" }
        '0x80070002' { return "0x80070002 (Khong tim thay file XSnip.exe - co the da bi Defender xoa!)" }
        '0x80070005' { return "0x80070005 (Access Denied - bi chan quyen truy cap)" }
        '0x800700E1' { return "0x800700E1 (Bi Antivirus chan vi nhan nham virus/PUA)" }
        '0x800702E4' { return "0x800702E4 (Can quyen Administrator / UAC)" }
        '0x800704C7' { return "0x800704C7 (Nguoi dung da huy UAC)" }
        '0x800711C7' { return "0x800711C7 (BI SMART APP CONTROL / APP CONTROL CHAN!)" }
        '0xC0000135' { return "0xC0000135 (Thieu DLL he thong / STATUS_DLL_NOT_FOUND)" }
        '0xC0000142' { return "0xC0000142 (Khoi tao DLL that bai / STATUS_DLL_INIT_FAILED)" }
        '0xC0000005' { return "0xC0000005 (Access Violation / Crash)" }
        '0xE0434352' { return "0xE0434352 (Loi .NET Exception khi khoi dong)" }
        '0x80008096' { return "0x80008096 (.NET Single-file giai nen that bai)" }
        default      { return $hex }
    }
}

function Parse-ArgValue([string]$Raw, [string]$Name, [string]$Default = '') {
    if ([string]::IsNullOrWhiteSpace($Raw)) { return $Default }
    $pattern = '(?i)(?:^|\s)-' + [regex]::Escape($Name) + '\s+(?:"([^"]*)"|''([^'']*)''|(\S+))'
    $m = [regex]::Match($Raw, $pattern)
    if (-not $m.Success) { return $Default }
    if ($m.Groups[1].Success) { return $m.Groups[1].Value }
    if ($m.Groups[2].Success) { return $m.Groups[2].Value }
    return $m.Groups[3].Value
}

function Has-ArgSwitch([string]$Raw, [string]$Name) {
    if ([string]::IsNullOrWhiteSpace($Raw)) { return $false }
    return [regex]::IsMatch($Raw, '(?i)(?:^|\s)-' + [regex]::Escape($Name) + '(?:\s|$)')
}

# ------------------------------------------------------------------
# Parse switches & optional sandbox / UAC context
# ------------------------------------------------------------------
$rawArgs = if ($env:XSNIP_ARGS) { $env:XSNIP_ARGS } else { '' }
$CheckOnly = Has-ArgSwitch $rawArgs 'CheckOnly'
$NoPause = Has-ArgSwitch $rawArgs 'NoPause'
$IsElevatedChild = Has-ArgSwitch $rawArgs 'IsElevatedChild'
$ForceStandardUser = Has-ArgSwitch $rawArgs 'ForceStandardUser'
$ContextFile = Parse-ArgValue $rawArgs 'ContextFile' ''
$SandboxDir = Parse-ArgValue $rawArgs 'SandboxDir' ''
$TaskName = Parse-ArgValue $rawArgs 'TaskName' 'XSnip'
$ExeFileName = Parse-ArgValue $rawArgs 'ExeName' 'XSnip.exe'
$WaitSeconds = [int](Parse-ArgValue $rawArgs 'WaitSeconds' '30')
if ($WaitSeconds -lt 2) { $WaitSeconds = 2 }
$MinExeBytes = [int64](Parse-ArgValue $rawArgs 'MinExeBytes' '100000000')
$IsSandbox = (-not [string]::IsNullOrWhiteSpace($SandboxDir))

$SelfPath = $env:XSNIP_SELF
if ([string]::IsNullOrWhiteSpace($SelfPath)) {
    $SelfPath = $MyInvocation.MyCommand.Path
}

$identity = [System.Security.Principal.WindowsIdentity]::GetCurrent()
$TargetUser = $identity.Name
$TargetUserSid = $identity.User.Value
$TargetLocalAppData = [Environment]::GetFolderPath('LocalApplicationData')
$TargetDesktop = [Environment]::GetFolderPath('DesktopDirectory')
$TargetStartMenu = [Environment]::GetFolderPath('Programs')

# Load preserved original user context from JSON if elevated via UAC
if (-not [string]::IsNullOrWhiteSpace($ContextFile) -and (Test-Path -LiteralPath $ContextFile)) {
    try {
        $ctxObj = Get-Content -LiteralPath $ContextFile -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($ctxObj.TargetUser)         { $TargetUser = [string]$ctxObj.TargetUser }
        if ($ctxObj.TargetUserSid)      { $TargetUserSid = [string]$ctxObj.TargetUserSid }
        if ($ctxObj.TargetLocalAppData) { $TargetLocalAppData = [string]$ctxObj.TargetLocalAppData }
        if ($ctxObj.TargetDesktop)      { $TargetDesktop = [string]$ctxObj.TargetDesktop }
        if ($ctxObj.TargetStartMenu)    { $TargetStartMenu = [string]$ctxObj.TargetStartMenu }
        if ($ctxObj.SelfPath)           { $SelfPath = [string]$ctxObj.SelfPath }
    } catch {}
    Remove-Item -LiteralPath $ContextFile -Force -ErrorAction SilentlyContinue
}

$SelfDir = if ($SelfPath) { Split-Path -Parent $SelfPath } else { (Get-Location).Path }

$principal = New-Object System.Security.Principal.WindowsPrincipal($identity)
$isAdmin = $principal.IsInRole([System.Security.Principal.WindowsBuiltInRole]::Administrator)

# Auto-elevate via UAC with UTF-8 JSON context file (preserves user paths & special chars)
if (-not $isAdmin -and -not $CheckOnly) {
    if ($IsElevatedChild) {
        Write-Host "[LOI] Khong lay duoc quyen Administrator. Hay chuot phai file nay -> Run as administrator." -ForegroundColor Red
        if (-not $NoPause) { Read-Host "Nhan Enter de dong cua so nay" | Out-Null }
        exit 1
    }
    Write-Host "Dang yeu cau quyen Administrator (bam YES o cua so UAC)..." -ForegroundColor Yellow
    $newCtx = Join-Path ([System.IO.Path]::GetTempPath()) ("xsnip_diag_ctx_" + [Guid]::NewGuid().ToString("N") + ".json")
    $ctxPayload = [ordered]@{
        TargetUser         = $TargetUser
        TargetUserSid      = $TargetUserSid
        TargetLocalAppData = $TargetLocalAppData
        TargetDesktop      = $TargetDesktop
        TargetStartMenu    = $TargetStartMenu
        SelfPath           = $SelfPath
    } | ConvertTo-Json -Depth 3
    [System.IO.File]::WriteAllText($newCtx, $ctxPayload, [System.Text.Encoding]::UTF8)

    $safeCtx = $newCtx.Replace("'", "''")
    $safeExtra = $rawArgs.Replace("'", "''")
    $elevCmd = "& { `$ctx = Get-Content -LiteralPath '$safeCtx' -Raw -Encoding UTF8 | ConvertFrom-Json; `$env:XSNIP_SELF = `$ctx.SelfPath; `$env:XSNIP_ARGS = '-IsElevatedChild -ContextFile ""$safeCtx"" $safeExtra'; `$t = [IO.File]::ReadAllText(`$ctx.SelfPath, [Text.Encoding]::UTF8); `$m = ':__PS'+'_'+'START__'; `$i = `$t.IndexOf(`$m); & ([scriptblock]::Create(`$t.Substring(`$i + `$m.Length))) }"

    try {
        $p = Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-Command', $elevCmd) -PassThru -Wait
        # Return 99 so non-elevated cmd.exe exits cleanly without double-pause
        exit 99
    } catch {
        Remove-Item -LiteralPath $newCtx -Force -ErrorAction SilentlyContinue
        Write-Host "[LOI] Ban da huy UAC hoac khong the nang quyen Admin: $($_.Exception.Message)" -ForegroundColor Red
        exit 1
    }
}

$logLines = New-Object System.Collections.Generic.List[string]
function Log-Line([string]$Text, [string]$Color = 'White') {
    Write-Host $Text -ForegroundColor $Color
    $logLines.Add($Text)
}

function Finish-And-Exit([int]$Code) {
    if ($IsElevatedChild -and -not $NoPause) {
        Write-Host ""
        Read-Host "Nhan Enter de dong cua so nay" | Out-Null
        exit $Code
    }
    if ($NoPause -and $Code -eq 0) {
        exit 98
    }
    exit $Code
}

$exeProcName = [System.IO.Path]::GetFileNameWithoutExtension($ExeFileName)
$logFile = Join-Path $TargetDesktop 'XSnip_Diag_Log.txt'

try {
    if ($IsSandbox) {
        $installDir = Join-Path $SandboxDir 'Programs\XSnip'
        $extractCache = Join-Path $SandboxDir 'TempDotNet\XSnip'
        $TargetDesktop = Join-Path $SandboxDir 'Desktop'
        $TargetStartMenu = Join-Path $SandboxDir 'StartMenu'
        $logFile = Join-Path $TargetDesktop 'XSnip_Diag_Log.txt'
        foreach ($d in @($TargetDesktop, $TargetStartMenu)) {
            if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Path $d -Force | Out-Null }
        }
    } else {
        $installDir = Join-Path $TargetLocalAppData 'Programs\XSnip'
        $extractCache = Join-Path $env:TEMP '.net\XSnip'
    }
    $dstExe = Join-Path $installDir $ExeFileName

    Log-Line "==================================================================" "Cyan"
    Log-Line "  XSNIP v3.1.1 - CHAN DOAN & SUA LOI TU DONG (MOI TRUONG HOP)" "Cyan"
    Log-Line "  Thoi gian: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" "Cyan"
    if ($CheckOnly) {
        Log-Line "  [CHE DO CHECK-ONLY: Chi chan doan, KHONG sua he thong]" "Yellow"
    }
    if ($IsSandbox) {
        Log-Line "  [CHE DO SANDBOX CO LAP: $SandboxDir | Task=$TaskName | Exe=$ExeFileName]" "Magenta"
    }
    Log-Line "==================================================================" "Cyan"

    # ------------------------------------------------------------------
    # 1. HE THONG & QUYEN TAI KHOAN
    # ------------------------------------------------------------------
    Log-Line "`n[1/8] Kiem tra Windows va quyen tai khoan..." "Cyan"
    $os = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
    $arch = $env:PROCESSOR_ARCHITECTURE
    Log-Line "  - OS: $($os.Caption) | Build: $([Environment]::OSVersion.Version.Build) | Arch: $arch | 64-bit: $([Environment]::Is64BitOperatingSystem)"
    Log-Line "  - User muc tieu: $TargetUser (SID: $TargetUserSid)"
    Log-Line "  - Dang chay Admin: $isAdmin | Thu muc cai: $installDir"

    $targetIsAdmin = $true
    if ($ForceStandardUser) {
        $targetIsAdmin = $false
        Log-Line "  - Tai khoan muc tieu thuoc nhom Administrators: False (Forced Standard User test)" "Yellow"
    } else {
        try {
            $adminGroup = Get-LocalGroupMember -SID 'S-1-5-32-544' -ErrorAction Stop
            $targetIsAdmin = ($adminGroup.SID.Value -contains $TargetUserSid)
            Log-Line "  - Tai khoan muc tieu thuoc nhom Administrators: $targetIsAdmin" $(if ($targetIsAdmin) { 'Green' } else { 'Yellow' })
        } catch {
            Log-Line "  - Khong kiem tra duoc nhom Administrators (bo qua): $($_.Exception.Message)" "DarkGray"
        }
    }

    # ------------------------------------------------------------------
    # 2. KIEM TRA SMART APP CONTROL (NGUYEN NHAN SO 1 TREN WIN 11)
    # ------------------------------------------------------------------
    Log-Line "`n[2/8] Kiem tra Smart App Control (Win 11)..." "Cyan"
    $sacVal = $null
    try {
        $sacProp = Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy' -Name 'VerifiedAndReputablePolicyState' -ErrorAction SilentlyContinue
        if ($null -ne $sacProp) { $sacVal = $sacProp.VerifiedAndReputablePolicyState }
    } catch {}

    $sacBlocking = $false
    if ($sacVal -eq 1) {
        $sacBlocking = $true
        Log-Line "  [CANH BAO DO] Smart App Control dang BAT (State = 1)!" "Red"
        Log-Line "  -> Tat Real-time Protection KHONG tat duoc Smart App Control." "Yellow"
        Log-Line "  -> Windows 11 se CHAN NGAM moi file .exe chua mua chu ky so (nhu XSnip.exe)." "Yellow"
        Log-Line "  -> Cach tat: Windows Security -> App & browser control -> Smart App Control -> Off." "Yellow"
    } elseif ($sacVal -eq 2) {
        Log-Line "  [CANH BAO] Smart App Control dang o che do Evaluation (State = 2) - co the chan file khong chu ky so." "Yellow"
    } elseif ($sacVal -eq 0) {
        Log-Line "  [OK] Smart App Control dang TAT (State = 0)." "Green"
    } else {
        Log-Line "  [INFO] Smart App Control State: $sacVal (khong xac dinh / khong bat)." "Gray"
    }

    try {
        $ciEvents = Get-WinEvent -FilterHashtable @{
            LogName = 'Microsoft-Windows-CodeIntegrity/Operational'
            Id = 3076, 3077
            StartTime = (Get-Date).AddDays(-2)
        } -MaxEvents 40 -ErrorAction SilentlyContinue | Where-Object { $_.Message -match 'XSnip|wpfgfx|PresentationNative|vcruntime140_cor3' } | Select-Object -First 5
        if ($ciEvents) {
            $sacBlocking = $true
            Log-Line "  [PHAT HIEN CHINH XAC] CodeIntegrity Log ghi nhan Windows DA CHAN XSnip:" "Red"
            foreach ($ev in $ciEvents) {
                $msgOneLine = ($ev.Message -replace '\s+', ' ').Trim()
                if ($msgOneLine.Length -gt 220) { $msgOneLine = $msgOneLine.Substring(0, 220) + "..." }
                Log-Line "    * [$($ev.TimeCreated)] Event $($ev.Id): $msgOneLine" "Red"
            }
        }
    } catch {}

    # ------------------------------------------------------------------
    # 3. KIEM TRA ANTIVIRUS / DEFENDER / QUARANTINE / CONTROLLED FOLDER
    # ------------------------------------------------------------------
    Log-Line "`n[3/8] Kiem tra Windows Defender va Antivirus ben thu 3..." "Cyan"
    try {
        $avs = Get-CimInstance -Namespace 'root\SecurityCenter2' -ClassName 'AntiVirusProduct' -ErrorAction SilentlyContinue
        if ($avs) {
            foreach ($av in $avs) {
                Log-Line "  - Antivirus phat hien: $($av.displayName) (state=0x$('{0:X}' -f $av.productState))"
            }
        }
    } catch {}

    $defenderBlocked = $false
    try {
        $mpStatus = Get-MpComputerStatus -ErrorAction SilentlyContinue
        if ($mpStatus) {
            Log-Line "  - Defender RealTime=$($mpStatus.RealTimeProtectionEnabled), Behavior=$($mpStatus.BehaviorMonitorEnabled), Tamper=$($mpStatus.IsTamperProtected)"
        }
        $mpPref = Get-MpPreference -ErrorAction SilentlyContinue
        if ($mpPref) {
            Log-Line "  - Controlled Folder Access: $($mpPref.EnableControlledFolderAccess) (0=Off, 1=On, 2=Audit)"
            if ($mpPref.EnableControlledFolderAccess -eq 1) {
                $defenderBlocked = $true
                Log-Line "  [CANH BAO] Controlled Folder Access dang BAT - co the chan XSnip ghi anh / giai nen." "Yellow"
            }
        }
        $threats = Get-MpThreatDetection -ErrorAction SilentlyContinue | Where-Object {
            ($_.Resources -join ' ') -match 'XSnip' -and $_.InitialDetectionTime -gt (Get-Date).AddDays(-7)
        } | Select-Object -First 5
        if ($threats) {
            $defenderBlocked = $true
            Log-Line "  [CANH BAO] Defender tung chan/cach ly XSnip gan day:" "Yellow"
            foreach ($t in $threats) {
                Log-Line "    * [$($t.InitialDetectionTime)] ThreatID=$($t.ThreatID) | $($t.Resources -join '; ')" "Yellow"
            }
            Log-Line "  -> Mo Windows Security -> Virus & threat protection -> Protection history -> chon Allow/Restore cho XSnip." "Yellow"
            Log-Line "  -> Hoac them Exclusion thu cong cho thu muc: $installDir" "Yellow"
        }
    } catch {}

    # ------------------------------------------------------------------
    # 4. KIEM TRA FILE XSNIP.EXE & GO MARK-OF-THE-WEB
    # ------------------------------------------------------------------
    Log-Line "`n[4/8] Kiem tra file $ExeFileName va go chan Mark-of-the-Web..." "Cyan"
    $exeOk = $false
    if (Test-Path -LiteralPath $dstExe) {
        $fi = Get-Item -LiteralPath $dstExe
        $ver = $fi.VersionInfo.FileVersion
        $mb = [math]::Round($fi.Length / 1MB, 2)
        Log-Line "  - Tim thay: $dstExe"
        Log-Line "  - Kich thuoc: $($fi.Length) bytes ($mb MB) | Version: $ver"
        if ($fi.Length -lt $MinExeBytes) {
            Log-Line "  [LOI] File $ExeFileName qua nho (<$MinExeBytes bytes), co the bi giai nen loi hoac bi AV cat!" "Red"
        } else {
            $exeOk = $true
        }
    } else {
        Log-Line "  [LOI] KHONG TIM THAY $dstExe (co the da bi Defender/AV xoa hoac cach ly!)" "Red"
        $nearbyExe = if ($IsSandbox) { Join-Path $SandboxDir ("app\" + $ExeFileName) } else { Join-Path $SelfDir ("app\" + $ExeFileName) }
        if ((Test-Path -LiteralPath $nearbyExe) -and -not $CheckOnly) {
            New-Item -ItemType Directory -Path $installDir -Force | Out-Null
            Copy-Item -LiteralPath $nearbyExe -Destination $dstExe -Force
            $fi2 = Get-Item -LiteralPath $dstExe
            if ($fi2.Length -ge $MinExeBytes) {
                Log-Line "  [OK] Da chep khoi phuc $ExeFileName tu $nearbyExe ($($fi2.Length) bytes)" "Green"
                $exeOk = $true
            }
        }
    }

    if (-not $CheckOnly -and (Test-Path -LiteralPath $installDir)) {
        Get-ChildItem -LiteralPath $installDir -Recurse -File -ErrorAction SilentlyContinue | Unblock-File -ErrorAction SilentlyContinue
        Log-Line "  [OK] Da go Mark-of-the-Web (Zone.Identifier) cho thu muc cai dat." "Green"
    }

    # ------------------------------------------------------------------
    # 5. KIEM TRA TASK SCHEDULER CU & MA LOI LASTTASKRESULT
    # ------------------------------------------------------------------
    Log-Line "`n[5/8] Kiem tra trang thai Task Scheduler '$TaskName' truoc khi sua..." "Cyan"
    $task = Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
    if ($task) {
        $tInfo = Get-ScheduledTaskInfo -TaskName $TaskName -ErrorAction SilentlyContinue
        $rawRes = if ($tInfo) { ConvertTo-UInt32 $tInfo.LastTaskResult } else { [uint32]0 }
        $decoded = if ($tInfo) { Decode-TaskResult $rawRes } else { "N/A" }
        Log-Line "  - State=$($task.State) | RunLevel=$($task.Principal.RunLevel) | User=$($task.Principal.UserId)"
        Log-Line "  - Execute=$($task.Actions[0].Execute)"
        Log-Line "  - LastRunTime=$($tInfo.LastRunTime) | LastTaskResult=$decoded" $(if ($rawRes -eq 0 -or $rawRes -eq 0x41301) { 'Green' } else { 'Yellow' })
    } else {
        Log-Line "  [!] Chua co Task Scheduler '$TaskName'." "Yellow"
    }

    # ------------------------------------------------------------------
    # 6. DON CACHE GIAI NEN .NET BI HONG & SUA TASK + SHORTCUT
    # ------------------------------------------------------------------
    if (-not $CheckOnly -and $exeOk) {
        Log-Line "`n[6/8] Don cache giai nen .NET cu va cai lai Task Scheduler..." "Cyan"
        Stop-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
        if ($IsSandbox) {
            Get-Process -Name $exeProcName -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
        } else {
            Get-Process -Name 'XSnip', 'FastSnip' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
        }
        Start-Sleep -Milliseconds 500

        if (Test-Path -LiteralPath $extractCache) {
            Remove-Item -LiteralPath $extractCache -Recurse -Force -ErrorAction SilentlyContinue
            Log-Line "  [OK] Da xoa cache giai nen cu: $extractCache" "Green"
        }

        $action = New-ScheduledTaskAction -Execute $dstExe -WorkingDirectory $installDir
        $trigger = New-ScheduledTaskTrigger -AtLogOn -User $TargetUser
        $taskPrincipal = New-ScheduledTaskPrincipal -UserId $TargetUser -LogonType Interactive -RunLevel Highest
        $settings = New-ScheduledTaskSettingsSet `
            -AllowStartIfOnBatteries `
            -DontStopIfGoingOnBatteries `
            -ExecutionTimeLimit ([TimeSpan]::Zero) `
            -MultipleInstances IgnoreNew `
            -RestartCount 99 `
            -RestartInterval (New-TimeSpan -Minutes 1)

        Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger -Principal $taskPrincipal -Settings $settings -Force | Out-Null

        $wsh = New-Object -ComObject WScript.Shell
        $dstIco = Join-Path $installDir 'XSnip.ico'
        $iconPath = if (Test-Path -LiteralPath $dstIco) { "$dstIco,0" } else { "$dstExe,0" }
        foreach ($lnkDir in @($TargetDesktop, $TargetStartMenu)) {
            if ([string]::IsNullOrWhiteSpace($lnkDir) -or -not (Test-Path -LiteralPath $lnkDir)) { continue }
            $lnkPath = Join-Path $lnkDir 'XSnip.lnk'
            $sc = $wsh.CreateShortcut($lnkPath)
            if ($targetIsAdmin) {
                $sc.TargetPath = 'schtasks.exe'
                $sc.Arguments = "/run /tn `"$TaskName`""
                $sc.WindowStyle = 7
            } else {
                $sc.TargetPath = $dstExe
                $sc.Arguments = ''
                $sc.WindowStyle = 1
            }
            $sc.WorkingDirectory = $installDir
            $sc.IconLocation = $iconPath
            $sc.Save()
        }
        Log-Line "  [OK] Da cap nhat Task '$TaskName' va Shortcut (AdminMode=$targetIsAdmin)." "Green"

        # ------------------------------------------------------------------
        # 7. KHOI DONG XSNIP (CHO TOI DA WaitSeconds) + THU CHAY TRUC TIEP NEU LOI
        # ------------------------------------------------------------------
        Log-Line "`n[7/8] Dang khoi dong $ExeFileName (cho toi da $WaitSeconds giay cho lan bung dau)..." "Cyan"
        Start-ScheduledTask -TaskName $TaskName
        $procObj = $null
        $maxPolls = $WaitSeconds * 2
        for ($i = 1; $i -le $maxPolls; $i++) {
            Start-Sleep -Milliseconds 500
            $procObj = Get-Process -Name $exeProcName -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($procObj -and $procObj.Responding) { break }
            if ($i % 6 -eq 0) {
                Write-Host "  ... dang doi $ExeFileName khoi dong ($($i * 0.5)s / ${WaitSeconds}s)" -ForegroundColor DarkGray
            }
        }

        if ($procObj -and $procObj.Responding) {
            $ramMb = [math]::Round($procObj.WorkingSet64 / 1MB, 1)
            Log-Line "  [THANH CONG] $ExeFileName DA CHAY ON DINH! PID=$($procObj.Id), Responding=True, RAM=${ramMb}MB" "Green"
            if (-not $IsSandbox) {
                Log-Line "  -> Thu bam Win+Shift+S ngay bay gio!" "Green"
            }
        } else {
            $tInfo2 = Get-ScheduledTaskInfo -TaskName $TaskName -ErrorAction SilentlyContinue
            $dec2 = if ($tInfo2) { Decode-TaskResult $tInfo2.LastTaskResult } else { "N/A" }
            Log-Line "  [THAT BAI QUA TASK] LastTaskResult sau khi chay lai: $dec2" "Red"

            Log-Line "  [*] Thu chay truc tiep $ExeFileName de bat thong bao loi that tu Windows..." "Yellow"
            try {
                $directProc = Start-Process -FilePath $dstExe -WorkingDirectory $installDir -PassThru
                for ($w = 0; $w -lt 12; $w++) {
                    Start-Sleep -Milliseconds 500
                    if ($directProc.HasExited) { break }
                }
                if (-not $directProc.HasExited) {
                    Log-Line "  [CHAY DUOC TRUC TIEP!] $ExeFileName dang chay (PID $($directProc.Id)). Van de chi nam o Task Scheduler." "Green"
                } else {
                    $exitDec = Decode-TaskResult $directProc.ExitCode
                    Log-Line "  [LOI TRUC TIEP] $ExeFileName thoat ngay voi ExitCode: $($directProc.ExitCode) | $exitDec" "Red"
                }
            } catch {
                Log-Line "  [LOI WINDOWS KHI MO $ExeFileName] $($_.Exception.Message)" "Red"
                if ($_.Exception.InnerException) {
                    Log-Line "  [CHI TIET] $($_.Exception.InnerException.Message)" "Red"
                }
            }
        }
    } else {
        Log-Line "`n[6/8 & 7/8] Bo qua buoc sua/khoi dong (CheckOnly=$CheckOnly, ExeOk=$exeOk)." "Yellow"
    }

    # ------------------------------------------------------------------
    # 8. DOC APPLICATION EVENT LOG (LOI .NET / CRASH) & XUAT LOG RA DESKTOP
    # ------------------------------------------------------------------
    Log-Line "`n[8/8] Kiem tra Windows Event Log (loi .NET / Application Error trong 24h)..." "Cyan"
    try {
        $appEvents = Get-WinEvent -FilterHashtable @{
            LogName = 'Application'
            Level = 1, 2
            StartTime = (Get-Date).AddHours(-24)
        } -MaxEvents 50 -ErrorAction SilentlyContinue | Where-Object {
            $_.Message -match 'XSnip|\.NET Runtime|coreclr|wpfgfx'
        } | Select-Object -First 5
        if ($appEvents) {
            foreach ($ev in $appEvents) {
                $m = ($ev.Message -replace '\s+', ' ').Trim()
                if ($m.Length -gt 350) { $m = $m.Substring(0, 350) + "..." }
                Log-Line "  * [$($ev.TimeCreated)] [$($ev.ProviderName)] $m" "Yellow"
            }
        } else {
            Log-Line "  - Khong co loi .NET / Application Crash nao lien quan den XSnip trong 24h." "Gray"
        }
    } catch {}

    try {
        Set-Content -LiteralPath $logFile -Value $logLines -Encoding UTF8
        Log-Line "`n[LOG] Da luu bao cao day du tai: $logFile" "Cyan"
        Log-Line "Neu van chua chay duoc, hay gui file XSnip_Diag_Log.txt tren Desktop cho nguoi gui." "Cyan"
    } catch {}

    if ($sacBlocking -and -not $CheckOnly -and -not $IsSandbox) {
        Log-Line "`n[HUONG DAN TAT SMART APP CONTROL]" "Yellow"
        Log-Line "  Dang mo san Windows Security -> App & browser control..." "Yellow"
        Log-Line "  Bam 'Smart App Control settings' -> chon 'Off' -> chay lai file nay." "Yellow"
        try { Start-Process 'windowsdefender://appbrowser' } catch {}
    }

    Finish-And-Exit 0
} catch {
    Log-Line "`n[LOI NGOAI LE] $($_.Exception.Message)" "Red"
    try { Set-Content -LiteralPath $logFile -Value $logLines -Encoding UTF8 } catch {}
    Finish-And-Exit 1
}
