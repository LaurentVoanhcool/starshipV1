@echo off
setlocal
title STARSHIP - comite multi-agents et film cinematique
cd /d "%~dp0"

echo.
echo  ============================================
echo   STARSHIP - comite multi-agents en direct
echo   installation et lancement (Windows 10/11)
echo   Tout s'installe DANS CE DOSSIER : %~dp0
echo  ============================================
echo.

where curl >nul 2>nul
if errorlevel 1 (
  echo [X] curl.exe introuvable : fourni avec Windows 10 1803+. Mets a jour Windows ou installe curl.
  pause & exit /b 1
)
where tar >nul 2>nul
if errorlevel 1 (
  echo [X] tar.exe introuvable : fourni avec Windows 10 1803+.
  pause & exit /b 1
)
where python >nul 2>nul
if errorlevel 1 (
  echo [X] Python introuvable. Installe Python 3.10+ depuis https://www.python.org/downloads/
  echo     et coche "Add python.exe to PATH" pendant l'installation.
  pause & exit /b 1
)

REM ---- Installation DIRECTEMENT dans le dossier du .BAT ----
REM Le code (server\, web\), l'environnement (.venv\), tes images (media\)
REM et tes cles (cles.json) vivent tous ici, a cote du .bat.
echo [*] Dossier d'installation : %CD%

echo [*] Telechargement de la derniere version depuis GitHub...
curl -L -sS -o starship.zip https://github.com/LaurentVoanhcool/starshipV1/archive/refs/heads/main.zip
if errorlevel 1 goto :horsligne

echo [*] Extraction...
if exist "starshipV1-main" rmdir /s /q "starshipV1-main"
tar -xf starship.zip 2>nul
if not exist "starshipV1-main\server\main.py" (
  echo [!] Archive incomplete : nouvel essai de telechargement...
  curl -L -sS -o starship.zip https://github.com/LaurentVoanhcool/starshipV1/archive/refs/heads/main.zip
  if exist "starshipV1-main" rmdir /s /q "starshipV1-main"
  tar -xf starship.zip 2>nul
)
if not exist "starshipV1-main\server\main.py" goto :horsligne

REM ---- Mise a jour du code SANS toucher a .venv, media et cles.json ----
echo [*] Mise a jour du code (ton venv, tes images et tes cles sont conserves)...
xcopy /e /i /y "starshipV1-main\server" "server" >nul
xcopy /e /i /y "starshipV1-main\web" "web" >nul
copy /y "starshipV1-main\requirements.txt" "requirements.txt" >nul
if exist "starshipV1-main\cles.exemple.json" copy /y "starshipV1-main\cles.exemple.json" "cles.exemple.json" >nul
if exist "starshipV1-main\README.md" copy /y "starshipV1-main\README.md" "README.md" >nul
rmdir /s /q "starshipV1-main"
del /q starship.zip >nul 2>nul
goto :venv

:horsligne
if exist "server\main.py" (
  echo [!] Pas d'Internet ou archive indisponible : relance avec la version deja installee.
  goto :venv
)
echo [X] Telechargement impossible et aucune installation existante : verifie ta connexion.
pause & exit /b 1

:venv
if not exist "server\main.py" (
  echo [X] server\main.py absent de ce dossier : relance avec Internet.
  pause & exit /b 1
)
echo [*] Environnement Python isole (.venv dans ce dossier)...
if not exist ".venv" python -m venv .venv
".venv\Scripts\python.exe" -m pip install --upgrade pip --quiet
echo [*] Verification des dependances (FastAPI, uvicorn, httpx)...
".venv\Scripts\python.exe" -m pip install -r requirements.txt --quiet
if errorlevel 1 (
  ".venv\Scripts\python.exe" -c "import fastapi, uvicorn, httpx" >nul 2>nul
  if errorlevel 1 (
    echo [X] Echec de l'installation des dependances.
    pause & exit /b 1
  )
  echo [!] Dependances deja presentes : on continue hors ligne.
)

REM ---- ffmpeg : necessaire pour l'export MP4 du film. Installe une fois
REM dans %LOCALAPPDATA%\STARSHIP\ffmpeg, reutilise aux lancements suivants.
:ffmpeg
set "FFBIN=%LOCALAPPDATA%\STARSHIP\ffmpeg\bin"
if exist "%FFBIN%\ffmpeg.exe" goto :ffmpeg_ok
where ffmpeg >nul 2>nul
if not errorlevel 1 goto :ffmpeg_ok
echo [*] ffmpeg absent : telechargement du build officiel (export MP4 du film)...
curl -L -sS -o ffmpeg.zip https://www.gyan.dev/ffmpeg/builds/ffmpeg-release-essentials.zip
if errorlevel 1 goto :ffmpeg_winget
if exist "%LOCALAPPDATA%\STARSHIP\ffmpeg" rmdir /s /q "%LOCALAPPDATA%\STARSHIP\ffmpeg"
powershell -NoProfile -Command "Expand-Archive -Force 'ffmpeg.zip' '%LOCALAPPDATA%\STARSHIP\ffmpeg-dl'" >nul 2>nul
if errorlevel 1 goto :ffmpeg_winget
for /d %%D in ("%LOCALAPPDATA%\STARSHIP\ffmpeg-dl\ffmpeg-*") do (
  robocopy "%%D\bin" "%FFBIN%" /e /nfl /ndl /njh /njs >nul
)
rmdir /s /q "%LOCALAPPDATA%\STARSHIP\ffmpeg-dl" >nul 2>nul
del /q ffmpeg.zip >nul 2>nul
if exist "%FFBIN%\ffmpeg.exe" goto :ffmpeg_ok

:ffmpeg_winget
del /q ffmpeg.zip >nul 2>nul
where winget >nul 2>nul
if errorlevel 1 (
  echo [!] ffmpeg non installe : le film marchera a l'ecran, l'export MP4 sera refuse.
  goto :lancement
)
echo [*] ffmpeg via winget (peut prendre une minute)...
winget install --id Gyan.FFmpeg -e --accept-source-agreements --accept-package-agreements >nul 2>nul
if not exist "%FFBIN%\ffmpeg.exe" (
  echo [!] ffmpeg non installe : le film marchera a l'ecran, l'export MP4 sera refuse.
  goto :lancement
)

:ffmpeg_ok
if exist "%FFBIN%\ffmpeg.exe" set "PATH=%FFBIN%;%PATH%"
echo [*] ffmpeg pret : l'export MP4 du film est disponible.

:lancement
REM ---- Cles API : colle-les directement dans le HUD (champ "Cles API",
REM bouton ARMER LA FLOTTE) - armement a chaud + sauvegarde auto dans
REM PROFILE\STARTRECK\cles.json. Ou remplis cles.json ici.

echo.
echo  ============================================
echo   STARSHIP pret : http://127.0.0.1:7891
echo   Installation : %CD%
echo   Ferme cette fenetre pour arreter.
echo  ============================================
echo.
start "" cmd /c "timeout /t 3 >nul & start http://127.0.0.1:7891"
".venv\Scripts\python.exe" -m uvicorn server.main:app --host 127.0.0.1 --port 7891
pause
