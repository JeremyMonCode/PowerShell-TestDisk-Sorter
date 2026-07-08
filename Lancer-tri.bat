@echo off
REM Lance le script de tri PowerShell en contournant la politique d'execution
REM et en debloquant le fichier automatiquement.

setlocal
set SCRIPT_DIR=%~dp0
set SCRIPT_PATH=%SCRIPT_DIR%Tri-RecupTestDisk.ps1

if not exist "%SCRIPT_PATH%" (
    echo Erreur : impossible de trouver Tri-RecupTestDisk.ps1 dans ce dossier.
    echo Assure-toi que ce .bat est bien a cote du script .ps1
    pause
    exit /b 1
)

echo Lancement du tri...
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "Unblock-File -Path '%SCRIPT_PATH%'; & '%SCRIPT_PATH%'"

echo.
echo Termine. Appuie sur une touche pour fermer cette fenetre.
pause >nul
