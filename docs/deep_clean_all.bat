@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Deep Windows System and App Storage Cleaner
color 0A

:: ======================================================================
::  ADMINISTRATOR ELEVATION
:: ======================================================================
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo ======================================================================
    echo   [!] ADMINISTRATOR PRIVILEGES REQUIRED
    echo   Attempting to auto-elevate this script...
    echo ======================================================================
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process cmd.exe -ArgumentList '/k \"\"%~f0\"\"' -Verb RunAs" 2>nul
    if !errorlevel! neq 0 (
        echo.
        echo   Auto-elevation could not be started or was cancelled.
        echo   Right-click this .bat file and choose "Run as administrator".
        echo.
        pause
    )
    exit /b
)

:: Always run from the folder that contains this script
cd /d "%~dp0"

:: ----------------------------------------------------------------------
::  PATHS, LOG FILES AND WORK FOLDER
:: ----------------------------------------------------------------------
set "LOG=%USERPROFILE%\Desktop\deep_clean_log.txt"
set "REPORT=%USERPROFILE%\Desktop\deep_clean_report.txt"
set "CLEANWORK=%LOCALAPPDATA%\DeepClean"
if not exist "%CLEANWORK%" mkdir "%CLEANWORK%" >nul 2>&1

echo ====================================================================== > "%LOG%"
echo               WINDOWS DEEP CLEANUP LOG - STARTED                      >> "%LOG%"
echo Date/Time : %date% %time%                                             >> "%LOG%"
echo Computer  : %COMPUTERNAME%                                            >> "%LOG%"
echo User      : %USERNAME%                                                >> "%LOG%"
echo ====================================================================== >> "%LOG%"

cls
echo ======================================================================
echo          WINDOWS DEEP SYSTEM, APP CACHE AND JUNK FILE CLEANER
echo ======================================================================
echo  Consolidated All-In-One Deep Storage Cleaner:
echo   - Storage size shown BEFORE cleanup and AFTER cleanup (all drives)
echo   - Windows and User Temporary Files, Logs and Memory Dumps
echo   - Windows Update Download Cache and Delivery Optimization Cache
echo   - Prefetch, ReadyBoot, DirectX and GPU Shader Caches
echo   - Web Browser Caches (Chrome, Edge, Brave, Firefox, Opera, Vivaldi)
echo   - Desktop App Caches (VS Code, Cursor, Discord, Slack, Teams, Office)
echo   - Uninstalled Software Leftovers and Temp Installers
echo   - Windows Store (UWP) App Cache Folders
echo   - Developer Package Caches (pip, npm, yarn, NuGet, Gradle, pub)
echo   - Network and DNS Resolver Cache Flush
echo   - Optional Windows.old / Upgrade Leftover Removal
echo   - Windows Component Store (DISM WinSxS) Cleanup
echo   - Complete Recycle Bin Purge (All Drives)
echo   - Optional TRIM / Defrag to optimize the freed space
echo.
echo  Note: The MSI "Package Cache" is intentionally preserved because
echo        deleting it breaks repair/uninstall of installed programs.
echo.
echo  Progress and details will be logged to:
echo  %LOG%
echo ======================================================================
echo.

:: ----------------------------------------------------------------------
::  MEASURE STORAGE BEFORE CLEANUP
:: ----------------------------------------------------------------------
echo [i] Measuring storage on all fixed drives BEFORE cleanup...
call :ShowStorage BEFORE
set "BEFORE_BYTES=%SFREE%"
echo.

:: ----------------------------------------------------------------------
::  INTERACTIVE OPTIONS (WITH TIMEOUT DEFAULTS)
:: ----------------------------------------------------------------------
set "CLOSE_BROWSERS=0"
set "DISABLE_HIBER=0"
set "CLEAN_OLD=0"
set "CLEAN_HEAVY=0"

echo [Option 1/4] Web Browser Processes:
choice /c YN /t 8 /d Y /m "Close running browsers (Chrome, Edge, Firefox, Brave) to clean locked caches? (Y/N)"
if errorlevel 2 (
    echo [-] Browsers will remain open. Locked cache files will be safely skipped.
    echo Browsers kept open >> "%LOG%"
) else (
    set "CLOSE_BROWSERS=1"
    echo [+] Closing browser processes...
    taskkill /f /im chrome.exe /im msedge.exe /im firefox.exe /im brave.exe /im opera.exe /im vivaldi.exe >nul 2>&1
    echo Browsers closed for cache cleaning >> "%LOG%"
)
echo.

echo [Option 2/4] Windows Hibernation File (hiberfil.sys):
echo Disabling hibernation frees storage equal to your installed RAM size (8 GB - 32+ GB).
choice /c YN /t 8 /d N /m "Disable Hibernation to reclaim this extra disk space? (Y/N)"
if errorlevel 2 (
    echo [-] Hibernation left unchanged.
    echo Hibernation kept active >> "%LOG%"
) else (
    set "DISABLE_HIBER=1"
    echo [+] Disabling Hibernation...
    powercfg -h off >> "%LOG%" 2>&1
    echo Hibernation disabled >> "%LOG%"
)
echo.

echo [Option 3/4] Old Windows Installation (Windows.old):
echo Removing it frees several GB, but you lose the ability to roll back Windows.
choice /c YN /t 8 /d N /m "Delete Windows.old and Windows upgrade leftovers? (Y/N)"
if errorlevel 2 (
    echo [-] Windows.old and upgrade leftovers will be kept.
    echo Windows.old kept >> "%LOG%"
) else (
    set "CLEAN_OLD=1"
    echo [+] Windows.old and upgrade leftovers will be removed.
)
echo.

echo [Option 4/4] Heavy Developer Caches:
echo Includes Gradle, NuGet, pub, pnpm, Cargo and Maven caches. They can be very
echo large, but will be downloaded again the next time you build a project.
choice /c YN /t 8 /d N /m "Also clean heavy developer caches? (Y/N)"
if errorlevel 2 (
    echo [-] Heavy developer caches will be kept.
    echo Heavy developer caches kept >> "%LOG%"
) else (
    set "CLEAN_HEAVY=1"
    echo [+] Heavy developer caches will be cleaned.
)
echo.

echo ======================================================================
echo Starting deep cleaning tasks...
echo ======================================================================
echo.

:: ----------------------------------------------------------------------
:: [1/17] USER TEMP FILES, CRASH DUMPS & INTERNET CACHE
:: ----------------------------------------------------------------------
echo [1/17] Cleaning User Temp Files, Crash Dumps and Internet Cache...
echo [1/17] Cleaning User Temp Files, Crash Dumps and Internet Cache... >> "%LOG%"
call :PurgeDir "%TEMP%"
call :PurgeDir "%LOCALAPPDATA%\Temp"
call :PurgeDir "%LOCALAPPDATA%\CrashDumps"
call :PurgeDir "%LOCALAPPDATA%\Microsoft\Windows\INetCache"
call :PurgeDir "%LOCALAPPDATA%\Microsoft\Windows\INetCookies"
call :PurgeDir "%LOCALAPPDATA%\Microsoft\Terminal Server Client\Cache"
echo.

:: ----------------------------------------------------------------------
:: [2/17] SYSTEM TEMP, LOGS & MEMORY DUMPS
:: ----------------------------------------------------------------------
echo [2/17] Cleaning Windows System Temp, Logs and Memory Dumps...
echo [2/17] Cleaning Windows System Temp, Logs and Memory Dumps... >> "%LOG%"
call :PurgeDir "%SystemRoot%\Temp"
call :PurgeDir "%SystemRoot%\SystemTemp"
call :PurgeDir "%SystemRoot%\Logs"
call :PurgeDir "%SystemRoot%\Panther"
call :PurgeDir "%SystemRoot%\debug"
call :PurgeDir "%SystemRoot%\Minidump"
call :PurgeDir "%SystemRoot%\LiveKernelReports"
call :PurgeDir "%SystemRoot%\System32\LogFiles"
if exist "%SystemRoot%\MEMORY.DMP" del /f /q /a "%SystemRoot%\MEMORY.DMP" >> "%LOG%" 2>&1
echo.

:: ----------------------------------------------------------------------
:: [3/17] WINDOWS UPDATE CACHE & DELIVERY OPTIMIZATION
:: ----------------------------------------------------------------------
echo [3/17] Cleaning Windows Update Download Cache and Delivery Optimization...
echo [3/17] Cleaning Windows Update Download Cache... >> "%LOG%"
net stop wuauserv >> "%LOG%" 2>&1
net stop bits >> "%LOG%" 2>&1
net stop dosvc >> "%LOG%" 2>&1
call :PurgeDir "%SystemRoot%\SoftwareDistribution\Download"
net start bits >> "%LOG%" 2>&1
net start wuauserv >> "%LOG%" 2>&1
net start dosvc >> "%LOG%" 2>&1
powershell -NoProfile -ExecutionPolicy Bypass -Command "Delete-DeliveryOptimizationCache -Force -ErrorAction SilentlyContinue" >> "%LOG%" 2>&1
:: Browser / Windows updater download caches
call :PurgeDir "%LOCALAPPDATA%\Microsoft\EdgeUpdate\Download"
call :PurgeDir "%PROGRAMDATA%\Microsoft\EdgeUpdate\Download"
call :PurgeDir "%LOCALAPPDATA%\Google\Update\Download"
echo.

:: ----------------------------------------------------------------------
:: [4/17] WINDOWS PREFETCH CACHE
:: ----------------------------------------------------------------------
echo [4/17] Cleaning Windows Prefetch Files...
echo [4/17] Cleaning Windows Prefetch Files... >> "%LOG%"
call :PurgeDir "%SystemRoot%\Prefetch"
echo.

:: ----------------------------------------------------------------------
:: [5/17] DIRECTX & GPU SHADER CACHES
:: ----------------------------------------------------------------------
echo [5/17] Cleaning DirectX and GPU Shader Caches (NVIDIA / AMD / Intel)...
echo [5/17] Cleaning GPU Shader Caches... >> "%LOG%"
:: DirectX cache
call :PurgeDir "%LOCALAPPDATA%\D3DSCache"
call :PurgeDir "%LOCALAPPDATA%\Microsoft\DirectX Shader Cache"
:: NVIDIA caches
call :PurgeDir "%LOCALAPPDATA%\NVIDIA\DXCache"
call :PurgeDir "%LOCALAPPDATA%\NVIDIA\GLCache"
call :PurgeDir "%LOCALAPPDATA%\NVIDIA Corporation\NV_Cache"
call :PurgeDir "%PROGRAMDATA%\NVIDIA Corporation\NV_Cache"
:: AMD caches
call :PurgeDir "%LOCALAPPDATA%\AMD\DxCache"
call :PurgeDir "%LOCALAPPDATA%\AMD\GLCache"
call :PurgeDir "%LOCALAPPDATA%\AMD\VkCache"
:: Intel cache
call :PurgeDir "%LOCALAPPDATA%\Intel\ShaderCache"
echo.

:: ----------------------------------------------------------------------
:: [6/17] WEB BROWSER CACHES
:: ----------------------------------------------------------------------
echo [6/17] Cleaning Web Browser Caches (Chrome, Edge, Brave, Firefox, Opera)...
echo [6/17] Cleaning Web Browser Caches... >> "%LOG%"
call :CleanChromium "%LOCALAPPDATA%\Google\Chrome\User Data"
call :CleanChromium "%LOCALAPPDATA%\Microsoft\Edge\User Data"
call :CleanChromium "%LOCALAPPDATA%\BraveSoftware\Brave-Browser\User Data"
call :CleanChromium "%LOCALAPPDATA%\Chromium\User Data"
call :CleanChromium "%LOCALAPPDATA%\Vivaldi\User Data"

:: Firefox caches (newer versions keep cache in LOCALAPPDATA)
call :CleanFirefox "%APPDATA%\Mozilla\Firefox\Profiles"
call :CleanFirefox "%LOCALAPPDATA%\Mozilla\Firefox\Profiles"

:: Opera / Opera GX
call :PurgeDir "%APPDATA%\Opera Software\Opera Stable\Cache"
call :PurgeDir "%APPDATA%\Opera Software\Opera Stable\Code Cache"
call :PurgeDir "%APPDATA%\Opera Software\Opera Stable\GPUCache"
call :PurgeDir "%APPDATA%\Opera Software\Opera Stable\Service Worker\CacheStorage"
call :PurgeDir "%APPDATA%\Opera Software\Opera GX Stable\Cache"
call :PurgeDir "%APPDATA%\Opera Software\Opera GX Stable\Code Cache"
call :PurgeDir "%APPDATA%\Opera Software\Opera GX Stable\GPUCache"
call :PurgeDir "%APPDATA%\Opera Software\Opera GX Stable\Service Worker\CacheStorage"
call :PurgeDir "%LOCALAPPDATA%\Programs\Opera\profile\data\Cache"
echo.

:: ----------------------------------------------------------------------
:: [7/17] WINDOWS ICON & THUMBNAIL CACHES
:: ----------------------------------------------------------------------
echo [7/17] Refreshing and Cleaning Icon and Thumbnail Caches...
echo [7/17] Cleaning Icon and Thumbnail Caches... >> "%LOG%"
ie4uinit.exe -show >> "%LOG%" 2>&1
if exist "%LOCALAPPDATA%\IconCache.db" del /f /q /a "%LOCALAPPDATA%\IconCache.db" >> "%LOG%" 2>&1
if exist "%LOCALAPPDATA%\Microsoft\Windows\Explorer" (
    del /f /q /a "%LOCALAPPDATA%\Microsoft\Windows\Explorer\thumbcache_*.db" >> "%LOG%" 2>&1
    del /f /q /a "%LOCALAPPDATA%\Microsoft\Windows\Explorer\iconcache_*.db" >> "%LOG%" 2>&1
    call :PurgeDir "%LOCALAPPDATA%\Microsoft\Windows\Explorer\ThumbCacheToDelete"
)
echo.

:: ----------------------------------------------------------------------
:: [8/17] DESKTOP APPLICATION CACHES (IDE & APPS)
:: ----------------------------------------------------------------------
echo [8/17] Cleaning Desktop App Caches (VS Code, Cursor, Discord, Slack, Teams)...
echo [8/17] Cleaning Desktop App Caches... >> "%LOG%"
:: VS Code
call :PurgeDir "%APPDATA%\Code\Cache"
call :PurgeDir "%APPDATA%\Code\CachedData"
call :PurgeDir "%APPDATA%\Code\CachedExtensionVSIXs"
call :PurgeDir "%APPDATA%\Code\Code Cache"
call :PurgeDir "%APPDATA%\Code\GPUCache"
:: Cursor
call :PurgeDir "%APPDATA%\Cursor\Cache"
call :PurgeDir "%APPDATA%\Cursor\CachedData"
call :PurgeDir "%APPDATA%\Cursor\CachedExtensionVSIXs"
call :PurgeDir "%APPDATA%\Cursor\Code Cache"
call :PurgeDir "%APPDATA%\Cursor\GPUCache"
:: Discord
call :PurgeDir "%APPDATA%\discord\Cache"
call :PurgeDir "%APPDATA%\discord\Code Cache"
call :PurgeDir "%APPDATA%\discord\GPUCache"
call :PurgeDir "%APPDATA%\discord\Service Worker\CacheStorage"
:: Slack
call :PurgeDir "%APPDATA%\Slack\Cache"
call :PurgeDir "%APPDATA%\Slack\Code Cache"
call :PurgeDir "%APPDATA%\Slack\GPUCache"
call :PurgeDir "%APPDATA%\Slack\Service Worker\CacheStorage"
:: Microsoft Teams (classic)
call :PurgeDir "%APPDATA%\Microsoft\Teams\Cache"
call :PurgeDir "%APPDATA%\Microsoft\Teams\Code Cache"
call :PurgeDir "%APPDATA%\Microsoft\Teams\GPUCache"
call :PurgeDir "%APPDATA%\Microsoft\Teams\Service Worker\CacheStorage"
:: Spotify
call :PurgeDir "%LOCALAPPDATA%\Spotify\Storage"
call :PurgeDir "%LOCALAPPDATA%\Spotify\Data"
call :PurgeDir "%LOCALAPPDATA%\Spotify\Browser"
:: Steam web cache
call :PurgeDir "%LOCALAPPDATA%\Steam\htmlcache"
:: Microsoft Office document cache
call :PurgeDir "%LOCALAPPDATA%\Microsoft\Office\16.0\OfficeFileCache"
:: Adobe Acrobat / Reader cache
call :PurgeDir "%LOCALAPPDATA%\Adobe\Acrobat\DC\Cache"
echo.

:: ----------------------------------------------------------------------
:: [9/17] LEFTOVER APP INSTALLERS & UNINSTALLED APP DATA
:: ----------------------------------------------------------------------
echo [9/17] Cleaning Leftover Data and Caches from Uninstalled Apps...
echo [9/17] Cleaning Uninstalled Apps and Installer leftovers... >> "%LOG%"
:: Squirrel installer temp
call :PurgeDir "%LOCALAPPDATA%\SquirrelTemp"
:: Downloaded installations
call :PurgeDir "%LOCALAPPDATA%\Downloaded Installations"
:: NVIDIA / AMD driver installer leftovers
call :PurgeDir "%LOCALAPPDATA%\NVIDIA Corporation\NetService"
call :PurgeDir "%PROGRAMDATA%\NVIDIA Corporation\Downloader"
call :PurgeDir "%SystemDrive%\AMD"
call :PurgeDir "%SystemDrive%\NVIDIA"
call :PurgeDir "%SystemDrive%\Intel"
:: Orphaned UWP app folders (only folders that do not belong to an installed package)
powershell -NoProfile -ExecutionPolicy Bypass -Command "try { $installed = (Get-AppxPackage -AllUsers -ErrorAction SilentlyContinue).PackageFamilyName; if ($installed) { Get-ChildItem -Path \"$env:LOCALAPPDATA\Packages\" -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -notin $installed -and $_.Name -notlike 'Microsoft.*' -and $_.Name -notlike 'Windows.*' } | ForEach-Object { Remove-Item $_.FullName -Recurse -Force -ErrorAction SilentlyContinue } } } catch {}" >> "%LOG%" 2>&1
echo.

:: ----------------------------------------------------------------------
:: [10/17] WINDOWS STORE (UWP) APP CACHES
:: ----------------------------------------------------------------------
echo [10/17] Cleaning Windows Store (UWP) App Cache Folders...
echo [10/17] Cleaning Windows Store App Caches... >> "%LOG%"
if exist "%LOCALAPPDATA%\Packages" (
    for /d %%d in ("%LOCALAPPDATA%\Packages\*") do (
        call :PurgeDir "%%d\LocalCache"
        call :PurgeDir "%%d\TempState"
        call :PurgeDir "%%d\AC\INetCache"
        call :PurgeDir "%%d\AC\Temp"
    )
)
echo.

:: ----------------------------------------------------------------------
:: [11/17] DEVELOPER & PACKAGE MANAGER CACHES
:: ----------------------------------------------------------------------
echo [11/17] Cleaning Developer Package Caches (pip, npm, yarn, NuGet, Gradle, pub)...
echo [11/17] Cleaning Developer Package Caches... >> "%LOG%"
:: pip
call :PurgeDir "%LOCALAPPDATA%\pip\cache"
where pip >nul 2>&1 && powershell -NoProfile -Command "pip cache purge" >> "%LOG%" 2>&1
:: npm
call :PurgeDir "%LOCALAPPDATA%\npm-cache"
call :PurgeDir "%APPDATA%\npm-cache"
where npm >nul 2>&1 && powershell -NoProfile -Command "npm cache clean --force" >> "%LOG%" 2>&1
:: yarn
call :PurgeDir "%LOCALAPPDATA%\Yarn\Cache"
call :PurgeDir "%LOCALAPPDATA%\Yarn\Berry\cache"
:: generic user cache
call :PurgeDir "%USERPROFILE%\.cache"
:: Android / Flutter tooling temp cache
call :PurgeDir "%LOCALAPPDATA%\Android\Sdk\.temp"
call :PurgeDir "%USERPROFILE%\.android\cache"
:: .NET NuGet HTTP cache (safe, small)
call :PurgeDir "%LOCALAPPDATA%\NuGet\v3-cache"
where dotnet >nul 2>&1 && powershell -NoProfile -Command "dotnet nuget locals all --clear" >> "%LOG%" 2>&1

if "%CLEAN_HEAVY%"=="1" (
    echo     Cleaning heavy developer caches...
    call :PurgeDir "%USERPROFILE%\.gradle\caches"
    call :PurgeDir "%USERPROFILE%\.nuget\packages"
    call :PurgeDir "%LOCALAPPDATA%\Pub\Cache"
    call :PurgeDir "%LOCALAPPDATA%\pnpm\store"
    call :PurgeDir "%USERPROFILE%\.cargo\registry\cache"
    call :PurgeDir "%USERPROFILE%\.m2\repository"
    where go >nul 2>&1 && powershell -NoProfile -Command "go clean -cache" >> "%LOG%" 2>&1
) else (
    echo     Heavy developer caches skipped.
)
echo.

:: ----------------------------------------------------------------------
:: [12/17] WINDOWS ERROR REPORTING & DIAGNOSTICS
:: ----------------------------------------------------------------------
echo [12/17] Cleaning Windows Error Reporting (WER) and Diagnostics...
echo [12/17] Cleaning WER and Diagnostics... >> "%LOG%"
call :PurgeDir "%LOCALAPPDATA%\Microsoft\Windows\WER"
call :PurgeDir "%PROGRAMDATA%\Microsoft\Windows\WER"
call :PurgeDir "%SystemRoot%\Downloaded Program Files"
echo.

:: ----------------------------------------------------------------------
:: [13/17] NETWORK & DNS CACHE FLUSH
:: ----------------------------------------------------------------------
echo [13/17] Flushing Network DNS and ARP Caches...
echo [13/17] Flushing DNS... >> "%LOG%"
ipconfig /flushdns >> "%LOG%" 2>&1
arp -d * >> "%LOG%" 2>&1
echo.

:: ----------------------------------------------------------------------
:: [14/17] WINDOWS.OLD & UPGRADE LEFTOVERS (OPTIONAL)
:: ----------------------------------------------------------------------
if "%CLEAN_OLD%"=="1" (
    echo [14/17] Removing Windows.old and Windows upgrade leftovers...
    echo [14/17] Removing Windows.old and upgrade leftovers... >> "%LOG%"
    if exist "%SystemDrive%\Windows.old" (
        takeown /f "%SystemDrive%\Windows.old" /r /a /d y >nul 2>&1
        icacls "%SystemDrive%\Windows.old" /grant *S-1-5-32-544:F /t /c /q >nul 2>&1
        rd /s /q "%SystemDrive%\Windows.old" >> "%LOG%" 2>&1
    )
    if exist "%SystemDrive%\$Windows.~BT" rd /s /q "%SystemDrive%\$Windows.~BT" >> "%LOG%" 2>&1
    if exist "%SystemDrive%\$Windows.~WS" rd /s /q "%SystemDrive%\$Windows.~WS" >> "%LOG%" 2>&1
    if exist "%SystemDrive%\$SysReset" rd /s /q "%SystemDrive%\$SysReset" >> "%LOG%" 2>&1
    if exist "%SystemDrive%\ESD" rd /s /q "%SystemDrive%\ESD" >> "%LOG%" 2>&1
) else (
    echo [14/17] Skipping Windows.old and upgrade leftovers.
)
echo.

:: ----------------------------------------------------------------------
:: [15/17] WINDOWS COMPONENT STORE (DISM) CLEANUP
:: ----------------------------------------------------------------------
echo [15/17] Running Windows Component Store Cleanup (DISM)...
echo [15/17] Running DISM Component Store Cleanup... >> "%LOG%"
echo        This may take a few minutes. Please wait...
DISM.exe /Online /Cleanup-Image /StartComponentCleanup /NoRestart >> "%LOG%" 2>&1
echo.

:: ----------------------------------------------------------------------
:: [16/17] EMPTY RECYCLE BIN (ALL DRIVES)
:: ----------------------------------------------------------------------
echo [16/17] Emptying Windows Recycle Bin on all drives...
echo [16/17] Emptying Recycle Bin... >> "%LOG%"
powershell -NoProfile -ExecutionPolicy Bypass -Command "Clear-RecycleBin -Force -ErrorAction SilentlyContinue" >> "%LOG%" 2>&1
echo.

:: ----------------------------------------------------------------------
:: [17/17] DRIVE OPTIMIZATION (TRIM / DEFRAG)
:: ----------------------------------------------------------------------
echo [17/17] Optimizing drives to consolidate the freed space...
echo [17/17] Optimizing drives... >> "%LOG%"
choice /c YN /t 10 /d Y /m "Run TRIM/defrag on fixed drives now? (Y/N)"
if errorlevel 2 (
    echo [-] Drive optimization skipped.
    echo Drive optimization skipped >> "%LOG%"
) else (
    echo [+] Optimizing fixed drives. This can take a while...
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Get-Volume | Where-Object { $_.DriveType -eq 'Fixed' -and $_.DriveLetter } | ForEach-Object { try { Optimize-Volume -DriveLetter $_.DriveLetter -Verbose -ErrorAction Stop } catch { Write-Output ('Skipped ' + $_.DriveLetter + ': ' + $_.Exception.Message) } }" >> "%LOG%" 2>&1
)
echo.

:: ----------------------------------------------------------------------
::  MEASURE STORAGE AFTER CLEANUP & BUILD REPORT
:: ----------------------------------------------------------------------
echo ======================================================================
echo Measuring storage on all fixed drives AFTER cleanup...
echo ======================================================================
call :ShowStorage AFTER
set "AFTER_BYTES=%SFREE%"

if not defined BEFORE_BYTES set "BEFORE_BYTES=0"
if not defined AFTER_BYTES set "AFTER_BYTES=0"
set "BEFOREGB=0.00"
set "AFTERGB=0.00"
set "RECOVEREDGB=0.00"

for /f "usebackq tokens=1,2,3 delims=|" %%a in (`powershell -NoProfile -ExecutionPolicy Bypass -Command "$inv=[Globalization.CultureInfo]::InvariantCulture; $b=[double]%BEFORE_BYTES%; $a=[double]%AFTER_BYTES%; $r=$a-$b; if($r -lt 0){$r=0}; '{0}|{1}|{2}' -f (($b/1GB).ToString('N2',$inv)),(($a/1GB).ToString('N2',$inv)),(($r/1GB).ToString('N2',$inv))" 2^>nul`) do (
    set "BEFOREGB=%%a"
    set "AFTERGB=%%b"
    set "RECOVEREDGB=%%c"
)

echo.
echo ======================================================================
echo                     CLEANUP COMPLETED SUCCESSFULLY!
echo ======================================================================
echo   Storage Before  : %BEFOREGB% GB total free
echo   Storage After   : %AFTERGB% GB total free
echo   Space Recovered : %RECOVEREDGB% GB
echo ======================================================================
echo.
echo   Log File Saved To : %LOG%
echo ======================================================================

(
    echo ======================================================================
    echo                     CLEANUP SUMMARY REPORT
    echo ======================================================================
    echo Date / Time     : %date% %time%
    echo Computer        : %COMPUTERNAME%
    echo User            : %USERNAME%
    echo Storage Before  : %BEFOREGB% GB total free
    echo Storage After   : %AFTERGB% GB total free
    echo Total Recovered : %RECOVEREDGB% GB
    echo Detailed Log    : %LOG%
    echo ======================================================================
) > "%REPORT%"

echo.
echo Storage summary saved to: %REPORT%
echo.
echo ----------------------------------------------------------------------
echo Cleaning finished. Press any key to exit this window...
echo ----------------------------------------------------------------------
if exist "%CLEANWORK%" rd /s /q "%CLEANWORK%" >nul 2>&1
pause >nul
exit /b


:: ======================================================================
::  SUBROUTINES
:: ======================================================================

:ShowStorage
:: Usage: call :ShowStorage BEFORE|AFTER
:: Prints Total/Used/Free for every fixed drive, appends the table to the
:: log, and stores total free bytes for this snapshot in SFREE.
set "STAG=%~1"
set "SOUT=%CLEANWORK%\storage_%STAG%.txt"
set "SFREE=0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$inv=[Globalization.CultureInfo]::InvariantCulture; $d=Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | Sort-Object DeviceID; $d | ForEach-Object { '{0}  Total {1,9} GB   Used {2,9} GB   Free {3,9} GB' -f $_.DeviceID,(($_.Size/1GB).ToString('N2',$inv)),((($_.Size-$_.FreeSpace)/1GB).ToString('N2',$inv)),(($_.FreeSpace/1GB).ToString('N2',$inv)) }; 'TOTAL_FREE_BYTES=' + [string]([long](($d | Measure-Object FreeSpace -Sum).Sum))" > "%SOUT%" 2>nul
for /f "tokens=2 delims==" %%a in ('findstr /b "TOTAL_FREE_BYTES=" "%SOUT%" 2^>nul') do set "SFREE=%%a"
findstr /v /b "TOTAL_FREE_BYTES=" "%SOUT%" > "%SOUT%.display" 2>nul
type "%SOUT%.display"
type "%SOUT%.display" >> "%LOG%"
del /f /q "%SOUT%" "%SOUT%.display" >nul 2>&1
exit /b 0

:PurgeDir
:: Usage: call :PurgeDir "C:\path\to\folder"
:: Deletes every file and subfolder inside the folder, keeping the folder.
if not exist "%~1" exit /b 0
echo      - %~1 >> "%LOG%"
del /f /s /q /a "%~1\*.*" >> "%LOG%" 2>&1
for /d %%p in ("%~1\*") do rmdir /s /q "%%p" >> "%LOG%" 2>&1
exit /b 0

:CleanChromium
:: Usage: call :CleanChromium "C:\Users\...\User Data"
:: Cleans the cache folders of every Chromium profile (Default, Profile 1, ...).
if not exist "%~1" exit /b 0
for /d %%p in ("%~1\*") do (
    call :PurgeDir "%%p\Cache"
    call :PurgeDir "%%p\Code Cache"
    call :PurgeDir "%%p\GPUCache"
    call :PurgeDir "%%p\DawnGraphiteCache"
    call :PurgeDir "%%p\DawnWebGPUCache"
    call :PurgeDir "%%p\Service Worker\CacheStorage"
    call :PurgeDir "%%p\Service Worker\ScriptCache"
)
exit /b 0

:CleanFirefox
:: Usage: call :CleanFirefox "C:\Users\...\Profiles"
if not exist "%~1" exit /b 0
for /d %%p in ("%~1\*") do (
    call :PurgeDir "%%p\cache2"
    call :PurgeDir "%%p\startupCache"
    call :PurgeDir "%%p\shader-cache"
    call :PurgeDir "%%p\thumbnails"
)
exit /b 0
