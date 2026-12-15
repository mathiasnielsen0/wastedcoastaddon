@echo off
setlocal
title Wasted Coast Forever (WC4ever) installer

set "SRC=%~dp0WastedCoast"
if not exist "%SRC%\WastedCoast.toc" (
    echo Kunne ikke finde mappen WastedCoast ved siden af install.bat.
    echo Pak hele zip-filen ud foer du koerer installeren.
    echo.
    pause
    exit /b 1
)

echo ==============================================
echo   Wasted Coast Forever (WC4ever) - installer
echo ==============================================
echo.

rem --- Find World of Warcraft ---
set "WOW="
if exist "C:\Program Files (x86)\World of Warcraft\" set "WOW=C:\Program Files (x86)\World of Warcraft"
if not defined WOW if exist "C:\Program Files\World of Warcraft\" set "WOW=C:\Program Files\World of Warcraft"
if not defined WOW if exist "D:\World of Warcraft\" set "WOW=D:\World of Warcraft"
if not defined WOW if exist "C:\Games\World of Warcraft\" set "WOW=C:\Games\World of Warcraft"
if defined WOW goto found

echo Kunne ikke finde World of Warcraft automatisk.
echo Skriv stien til WoW-mappen, eller traek mappen hertil.
echo (Eksempel: D:\Games\World of Warcraft)
echo.
set /p "WOW=Sti: "
set "WOW=%WOW:"=%"
if "%WOW%"=="" goto fail

:found
echo Fandt WoW her: %WOW%
echo.
rem Addonet er kun til WoW Forever (_forever_, eller _classic_beta_ fra betaen)
set "FLAVOR=_forever_"
if not exist "%WOW%\_forever_\" if exist "%WOW%\_classic_beta_\" set "FLAVOR=_classic_beta_"

set "DEST=%WOW%\%FLAVOR%\Interface\AddOns"
if not exist "%WOW%\%FLAVOR%\" goto noflavor
if not exist "%DEST%" mkdir "%DEST%"

if exist "%DEST%\VennerneForever" (
    echo.
    echo BEMAERK: Den gamle demo-version "VennerneForever" ligger stadig i AddOns.
    echo Slet mappen manuelt, saa de to ikke koerer ved siden af hinanden.
)

echo.
echo Kopierer til: %DEST%\WastedCoast
xcopy "%SRC%" "%DEST%\WastedCoast\" /E /I /Y /Q >nul
if errorlevel 1 goto fail

echo.
echo Faerdig! Wasted Coast Forever er installeret.
echo.
echo Naeste skridt:
echo   1. Start WoW (eller skriv /reload hvis spillet allerede koerer)
echo   2. Tjek at Wasted Coast Forever er sat til paa addon-listen ved karaktervalg
echo   3. Skriv /wc4ever i spillet
echo.
pause
exit /b 0

:noflavor
echo.
echo Mappen "%WOW%\%FLAVOR%" findes ikke.
echo Er WoW Forever installeret? Tjek stien.
echo.
pause
exit /b 1

:fail
echo.
echo Installationen mislykkedes. Proev at kopiere mappen WastedCoast
echo manuelt til Interface\AddOns - se README.md.
echo.
pause
exit /b 1
