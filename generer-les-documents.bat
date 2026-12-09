@echo off
rem Lance scripts/generer-les-documents.sh avec Git Bash.
chcp 65001 >nul
cd /d "%~dp0"
set "GITBASH=%ProgramFiles%\Git\bin\bash.exe"
if not exist "%GITBASH%" for /f "delims=" %%g in ('where git 2^>nul') do set "GITBASH=%%~dpg..\bin\bash.exe"
if not exist "%GITBASH%" (
  echo Git Bash est introuvable. Installez Git pour Windows : https://git-scm.com
  pause
  exit /b 1
)
"%GITBASH%" scripts/generer-les-documents.sh
set CODE=%errorlevel%
pause
exit /b %CODE%
