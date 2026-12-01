@echo off
title Fix CEAS password
REM ============================================================
REM  Fix-CEAS-Password.cmd   (double-click on a tablet, or over TeamViewer)
REM  Why: Windows makes local passwords expire after 42 days. Every clone
REM  copied the master's "password last set" date, so they all expire on
REM  the same day. This turns expiry off for good and puts CEAS back to
REM  no password with automatic sign-in.
REM  Safe to run more than once. Use it on the master too, before Prep.
REM ============================================================
net session >nul 2>&1 || ( powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs" & exit /b )
set "FAIL="
set "NOTE="
set "WL=HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon"

echo [1/4] Passwords on this tablet never expire...
net accounts /maxpwage:unlimited >nul || set "FAIL=1"

echo [2/4] CEAS back to no password...
net user CEAS "" >nul || set "FAIL=1"

echo [3/4] CEAS password set to never expire...
REM Extra safety on top of step 1. Step 1 alone already stops the expiry, so a miss here is only a note.
powershell -NoProfile -ExecutionPolicy Bypass -Command "Set-LocalUser -Name CEAS -PasswordNeverExpires $true" || set "NOTE=1"

echo [4/4] Automatic sign-in as CEAS...
REM The name this tablet will have after its next restart (covers a rename that is still pending).
set "PCNAME="
for /f "tokens=2,*" %%A in ('reg query "HKLM\SYSTEM\CurrentControlSet\Control\ComputerName\ComputerName" /v ComputerName 2^>nul ^| find "REG_SZ"') do set "PCNAME=%%B"
if not defined PCNAME set "PCNAME=%COMPUTERNAME%"
reg add "%WL%" /v AutoAdminLogon    /t REG_SZ /d 1          /f >nul || set "FAIL=1"
reg add "%WL%" /v DefaultUserName   /t REG_SZ /d CEAS       /f >nul || set "FAIL=1"
reg add "%WL%" /v DefaultPassword   /t REG_SZ /d ""         /f >nul || set "FAIL=1"
reg add "%WL%" /v DefaultDomainName /t REG_SZ /d "%PCNAME%" /f >nul || set "FAIL=1"

echo.
echo ---- Check ----
net accounts | findstr /i /c:"Maximum password age"
net user CEAS | findstr /i /c:"Password expires"
echo Tablet name: %PCNAME%
REM The proof: Windows itself must now report that the CEAS password never expires.
net user CEAS | findstr /i /c:"Password expires" | findstr /i "Never" >nul || set "FAIL=1"
echo.
echo ==================================================
if defined FAIL ( echo    SOMETHING FAILED - send IT a photo of this window. ) else ( echo    FIXED. Restart the tablet: it should sign in by itself. )
if not defined FAIL if defined NOTE echo    Note for IT: step 3 was skipped. The tablet is still fixed by step 1.
echo ==================================================
pause
