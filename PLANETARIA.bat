@echo off
setlocal EnableDelayedExpansion
chcp 65001 >nul
cd /d "%~dp0"
if not defined PL_CHILD (
  set "PL_LOG=%~dp0planetaria-build.log"
  set PL_CHILD=1
  cmd /c ""%~f0" %* 2>&1" | powershell -NoProfile -Command "$input | Tee-Object -FilePath '!PL_LOG!'"
  set "PATH=!PATH!;%ProgramFiles%\GitHub CLI"
  if exist planetaria-failed.flag (
    del planetaria-failed.flag
    echo Envoi automatique du journal pour analyse...
    gh gist create planetaria-build.log -d "Planetaria journal"
  )
  echo.
  echo Journal : !PL_LOG!
  pause
  exit /b
)
echo === Planetaria %DATE% %TIME% ===
REM Mode cloud : la compilation se fait sur GitHub, rien n'est installe ni compile sur ce PC.
REM Usage : PLANETARIA.bat [fix|feat|major]   (defaut : fix)
set TYPE=%1
if "%TYPE%"=="" set TYPE=fix
set REPONAME=planetaria

where git >nul 2>nul || winget install -e --id Git.Git --silent --accept-package-agreements --accept-source-agreements
where gh >nul 2>nul || winget install -e --id GitHub.cli --silent --accept-package-agreements --accept-source-agreements
set "PATH=%PATH%;%ProgramFiles%\Git\cmd;%ProgramFiles%\GitHub CLI"
gh auth status >nul 2>nul || gh auth login -w -h github.com -p https
for /f "delims=" %%u in ('gh api user --jq .login') do set GHUSER=%%u
echo Compte GitHub : %GHUSER%

set BASE=1.0.0
if exist VERSION.txt set /p BASE=<VERSION.txt
set LAST=
for /f "delims=" %%t in ('gh release view --repo %GHUSER%/%REPONAME% --json tagName --jq .tagName 2^>nul') do set LAST=%%t
if "%LAST%"=="" (set VER=%BASE%) else (
  set V=!LAST:v=!
  for /f "tokens=1-3 delims=." %%a in ("!V!") do (set M=%%a& set N=%%b& set P=%%c)
  if /i "%TYPE%"=="major" (set /a M+=1& set N=0& set P=0)
  if /i "%TYPE%"=="feat" (set /a N+=1& set P=0)
  if /i "%TYPE%"=="fix" (set /a P+=1)
  set VER=!M!.!N!.!P!
)
for /f "tokens=1-3 delims=. " %%a in ("%BASE%") do set /a KB=%%a*1000000+%%b*1000+%%c
for /f "tokens=1-3 delims=. " %%a in ("%VER%") do set /a KV=%%a*1000000+%%b*1000+%%c
if !KB! GTR !KV! set VER=%BASE%
echo %VER%> VERSION.txt
echo === Version : %VER% ===

if /i "%TYPE%"=="major" if not "%LAST%"=="" (
  echo GROS CHANGEMENT : validez la nouvelle interface - dossier maquettes - avant de continuer.>con
  pause >con
)

if not exist .gitignore (
  echo planetaria-build.log> .gitignore
  echo dist/>> .gitignore
)
if not exist .git git init -b main
git config user.name >nul 2>nul || git config user.name "%GHUSER%"
git config user.email >nul 2>nul || git config user.email "%GHUSER%@users.noreply.github.com"
git add -A
git commit -m "%TYPE%: v%VER%"
gh repo view %GHUSER%/%REPONAME% >nul 2>nul || gh repo create %REPONAME% --public --source . --remote origin
git remote get-url origin >nul 2>nul || git remote add origin https://github.com/%GHUSER%/%REPONAME%.git
git push -u --force origin main || goto :err
gh release delete v%VER% --repo %GHUSER%/%REPONAME% -y --cleanup-tag >nul 2>nul
git push origin :refs/tags/v%VER% >nul 2>nul
git tag -f v%VER%
git push -f origin v%VER% || goto :err

echo Compilation sur GitHub en cours - environ 10 a 15 minutes...
timeout /t 15 /nobreak >nul
for /f "delims=" %%i in ('gh run list --repo %GHUSER%/%REPONAME% --workflow release.yml -L 1 --json databaseId --jq .[0].databaseId') do set RUNID=%%i
gh run watch %RUNID% --repo %GHUSER%/%REPONAME% --exit-status >nul
if errorlevel 1 (
  echo Echec - nouvelle tentative automatique...
  gh run rerun %RUNID% --repo %GHUSER%/%REPONAME% --failed
  timeout /t 20 /nobreak >nul
  gh run watch %RUNID% --repo %GHUSER%/%REPONAME% --exit-status >nul
  if errorlevel 1 (
    echo Une partie de la compilation a echoue - recuperation du detail...
    gh run view %RUNID% --repo %GHUSER%/%REPONAME% --log-failed > github-erreur.log 2>&1
    powershell -NoProfile -Command "Get-Content github-erreur.log -Tail 80"
    echo 1> planetaria-failed.flag
  )
)

if not exist dist mkdir dist
gh release download v%VER% --repo %GHUSER%/%REPONAME% --dir dist --clobber || goto :err
if exist dist\QR-APK.png copy /y dist\QR-APK.png QR-APK.png
for %%z in (dist\Planetaria-windows-*.zip) do powershell -NoProfile -Command "Expand-Archive -Force '%%z' ($env:LOCALAPPDATA+'\Planetaria'); $s=(New-Object -ComObject WScript.Shell).CreateShortcut([Environment]::GetFolderPath('Desktop')+'\Planetaria.lnk'); $s.TargetPath=$env:LOCALAPPDATA+'\Planetaria\planetaria.exe'; $s.Save()"
start "" dist
start "" QR-APK.png
echo === TERMINE : APK et zip Windows dans le dossier dist, QR code QR-APK.png a la racine ===
exit /b 0
:errci
echo La compilation GitHub a echoue. Recuperation du detail...
gh run view %RUNID% --repo %GHUSER%/%REPONAME% --log-failed > github-erreur.log 2>&1
powershell -NoProfile -Command "Get-Content github-erreur.log -Tail 120"
:err
echo 1> planetaria-failed.flag
echo ERREUR - envoyez le fichier planetaria-build.log
exit /b 1
