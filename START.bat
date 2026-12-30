@echo off
cd /d "%~dp0"
title Gyro Freecam

rem cek update. Folder git punya developer dilewati, biar kerjaan nggak ketimpa
if exist ".git" goto start
if "%~1"=="updated" goto start
set "RAWURL=https://raw.githubusercontent.com/AiRiellz/cdidphonecamera/main"
set "ZIPURL=https://github.com/AiRiellz/cdidphonecamera/archive/refs/heads/main.zip"
set "CURL=%SystemRoot%\System32\curl.exe"
set "TAR=%SystemRoot%\System32\tar.exe"
set "UP=%TEMP%\cdidphonecamera_update"
set "SRC=%UP%\cdidphonecamera-main"
if not exist "%CURL%" goto start
if not exist "%TAR%" goto start
if exist "%UP%" rd /s /q "%UP%"
md "%UP%" || goto start

set "OLDVER=0.0"
set "NEWVER="
if exist VERSION set /p OLDVER=<VERSION
"%CURL%" -fsL --max-time 5 -o "%UP%\VERSION" "%RAWURL%/VERSION" 2>nul || goto start
findstr /r /x "[0-9][0-9]*\.[0-9][0-9]*" "%UP%\VERSION" >nul || goto start
set /p NEWVER=<"%UP%\VERSION"
if "%NEWVER%"=="%OLDVER%" goto start
rem exit code 1 = versi online lebih baru
powershell -NoProfile -Command "if ([version]$env:NEWVER -gt [version]$env:OLDVER) { exit 1 }; exit 0"
if not errorlevel 1 goto start

echo Ada update: v%OLDVER% ke v%NEWVER%
choice /c YN /m "Install sekarang?"
if errorlevel 2 goto start

echo Lagi download update...
"%CURL%" -fL --connect-timeout 10 --max-time 300 -o "%UP%\main.zip" "%ZIPURL%" || goto updatefailed
"%TAR%" -xf "%UP%\main.zip" -C "%UP%" || goto updatefailed
for %%f in (START.bat gyro.py page.html VERSION) do if not exist "%SRC%\%%f" goto updatefailed

rem VERSION disalin terakhir, jadi update yang putus di tengah bakal diulang.
rem Blok ini harus tetap satu kurung: START.bat ketimpa selagi jalan.
move /y "%SRC%\VERSION" "%UP%\VERSION" >nul || goto updatefailed
(
  xcopy "%SRC%" . /e /h /y /q >nul && copy /y "%UP%\VERSION" VERSION >nul || (
    echo Update gagal disalin. Tutup program lain yang pakai folder ini, terus coba lagi.
    pause
  )
  "%~f0" updated
)

:updatefailed
echo Update gagal di-download, lanjut pakai versi sekarang.
pause

:start
if defined UP if exist "%UP%" rd /s /q "%UP%"

for %%f in (gyro.py page.html) do if not exist "%%f" (
  echo File %%f belum ada di folder ini.
  goto end
)

rem cari Python
set "PY="
set "LOCALPY=%LocalAppData%\Programs\Python\Python313\python.exe"
py -3 --version >nul 2>nul && set "PY=py -3"
if not defined PY (python --version >nul 2>nul && set "PY=python")
if not defined PY if exist "%LOCALPY%" set PY="%LOCALPY%"
if defined PY goto packages

echo Python belum ada, lagi di-install...
winget install -e --id Python.Python.3.13 --accept-package-agreements --accept-source-agreements
if exist "%LOCALPY%" set PY="%LOCALPY%"
if not defined PY (
  echo Python gagal di-install. Pasang dari python.org, terus jalanin START.bat lagi.
  goto end
)

:packages
echo Nyiapin library, pertama kali bisa beberapa menit...
if exist requirements.txt %PY% -m pip install -r requirements.txt || goto failed
%PY% -m pip install aiohttp cryptography mss pillow numpy qrcode || goto failed
cls
%PY% gyro.py
goto end

:failed
echo Install library gagal. Cek internet, terus screenshot jendela ini.

:end
pause
