@echo off
setlocal

REM ============================================================
REM MODE D'INSTAL·LACIO
REM ============================================================

set "INSTALL_MODE=usuari"
set "SYNC_ARGS=--no-dev"

if /I "%~1"=="dev" (
    set "INSTALL_MODE=desenvolupador"
    set "SYNC_ARGS="
) else if not "%~1"=="" (
    echo Us: %~nx0 [dev]
    echo.
    echo Sense arguments: instal·lacio per a usuaris.
    echo Amb "dev": instal·lacio per a desenvolupadors.
    pause
    exit /b 2
)

echo Mode d'instal·lacio: %INSTALL_MODE%
echo.

echo ====================================
echo   CONFIGURANT ENTORN POEMAS
echo ====================================
echo.

REM ============================================================
REM CONFIGURAR POWERSHELL 5.1
REM ============================================================

set "PSModulePath=%USERPROFILE%\Documents\WindowsPowerShell\Modules;%ProgramFiles%\WindowsPowerShell\Modules;%SystemRoot%\System32\WindowsPowerShell\v1.0\Modules"

REM ============================================================
REM CONFIGURACIO DEL PROJECTE
REM ============================================================

REM Detectar automaticament la carpeta del projecte
for %%I in ("%~dp0.") do set "PROJECT_DIR=%%~fI"

REM Entorns virtuals centralitzats
set "VENV_HOME=%USERPROFILE%\.virtualenvs"

REM Python provisional per llegir TOML (necessita >= 3.11)
set "BOOTSTRAP_PYTHON=3.11"

REM Ruta de uv
set "UV_INSTALL_DIR=%USERPROFILE%\.local\bin"
set "UV=%UV_INSTALL_DIR%\uv.exe"

REM Treballar sempre des de la carpeta del projecte
pushd "%PROJECT_DIR%" >nul


REM ============================================================
REM 1. COMPROVAR / INSTAL·LAR UV
REM ============================================================

echo Comprovant uv...
echo.

if not exist "%UV%" (
    echo uv no esta instal·lat.
    echo Instal·lant uv...
    echo.

    powershell -NoProfile -ExecutionPolicy Bypass -Command ^
    "$env:UV_INSTALL_DIR='%UV_INSTALL_DIR%'; irm https://astral.sh/uv/install.ps1 | iex"

    if errorlevel 1 (
        echo.
        echo ERROR: No s'ha pogut instal·lar uv.
        pause
        exit /b 1
    )
)

REM Comprovar que podem executar uv
"%UV%" --version >nul 2>&1

if errorlevel 1 (
    echo.
    echo ERROR: No s'ha pogut executar uv.
    echo Ruta buscada:
    echo   %UV%
    pause
    exit /b 1
)

echo uv:
"%UV%" --version
echo.


REM ============================================================
REM 2. COMPROVAR EL PROJECTE
REM ============================================================

if not exist "%CD%\pyproject.toml" (
    echo ERROR: No s'ha trobat pyproject.toml.
    echo.
    echo Este script ha de executar-se des de la carpeta del projecte.
    pause
    exit /b 1
)

if not exist "%CD%\uv.lock" (
    echo ERROR: No s'ha trobat uv.lock.
    echo.
    echo Genera primer el lockfile en el desenvolupament amb:
    echo   uv lock
    echo.
    echo Despres incorpora uv.lock al repositori.
    pause
    exit /b 1
)


REM ============================================================
REM 3. LLEGIR CONFIGURACIO DEL PROJECTE
REM ============================================================

echo Llegint configuracio de pyproject.toml...
echo.

set "CONFIG_OUTPUT=%TEMP%\project-config.tmp"

"%UV%" run --no-project --python 3.11 "%PROJECT_DIR%\read_config.py" "%PROJECT_DIR%\pyproject.toml" > "%CONFIG_OUTPUT%"

if errorlevel 1 (
    echo ERROR: No s'ha pogut llegir pyproject.toml.
    type "%CONFIG_OUTPUT%"
    del "%CONFIG_OUTPUT%"
    pause
    exit /b 1
)

echo Configuracio llegida:
type "%CONFIG_OUTPUT%"
echo.

for /f "usebackq tokens=1,* delims==" %%A in ("%CONFIG_OUTPUT%") do (
    set "%%A=%%B"
)

del "%CONFIG_OUTPUT%"

echo PROJECT_ID: [%PROJECT_ID%]
echo APP_TITLE: [%APP_TITLE%]
echo PYTHON_VERSION: [%PYTHON_VERSION%]

if not defined PROJECT_ID (
    echo ERROR: No s'ha definit PROJECT_ID.
    pause
    exit /b 1
)

if not defined APP_TITLE (
    echo ERROR: No s'ha definit APP_TITLE.
    pause
    exit /b 1
)

if not defined PYTHON_VERSION (
    echo ERROR: No s'ha definit PYTHON_VERSION.
    pause
    exit /b 1
)

REM Configuracio derivada
set "APP_NAME=%APP_TITLE%"
set "VENV_PATH=%VENV_HOME%\%PROJECT_ID%"

REM Configurar uv per a esta execucio
set "UV_PROJECT_ENVIRONMENT=%VENV_PATH%"

echo.
echo Projecte: %PROJECT_ID%
echo Aplicacio: %APP_TITLE%
echo Python: %PYTHON_VERSION%
echo Entorn: %VENV_PATH%
echo.

REM ============================================================
REM 4. INSTAL·LAR PYTHON
REM ============================================================

echo Instal·lant / comprovant Python %PYTHON_VERSION%...
echo.

"%UV%" python install %PYTHON_VERSION%

if errorlevel 1 (
    echo ERROR: No s'ha pogut instal·lar Python.
    pause
    exit /b 1
)

echo.


REM ============================================================
REM 5. CREAR / SINCRONITZAR L'ENTORN VIRTUAL
REM ============================================================

if not exist "%VENV_HOME%" (
    mkdir "%VENV_HOME%"
    if errorlevel 1 (
        echo.
        echo ERROR: No s'ha pogut crear la carpeta d'entorns virtuals.
        pause
        exit /b 1
    )
)

echo Entorn virtual:
echo   %VENV_PATH%
echo.

echo Sincronitzant dependències del mode %INSTALL_MODE%...
echo.

"%UV%" sync --locked %SYNC_ARGS% --python %PYTHON_VERSION%

if errorlevel 1 (
    echo.
    echo ERROR: No s'han pogut sincronitzar les dependències.
    echo Comprova que pyproject.toml i uv.lock estiguen actualitzats.
    pause
    exit /b 1
)


REM ============================================================
REM 6. CREAR DRECERA DE L'ESCRIPTORI
REM ============================================================

echo Creant drecera...

for /f "usebackq delims=" %%i in (`
    powershell -NoProfile -Command ^
    "[Environment]::GetFolderPath('Desktop')"
`) do (
    set "DESKTOP=%%i"
)

set "PYTHON_EXE=%VENV_PATH%\Scripts\python.exe"
set "PYTHONW_EXE=%VENV_PATH%\Scripts\pythonw.exe"

set "TARGET=%PROJECT_DIR%\main.py"
set "SHORTCUT=%DESKTOP%\%APP_NAME%.lnk"
set "ICON=%PROJECT_DIR%\icon.ico"

powershell -NoProfile -Command ^
"$s = New-Object -ComObject WScript.Shell; ^
 $l = $s.CreateShortcut('%SHORTCUT%'); ^
 $l.TargetPath = '%PYTHONW_EXE%'
 $l.Arguments = '"%TARGET%"'
 $l.WorkingDirectory = '%PROJECT_DIR%'
 $l.IconLocation = $env:ICON
 $l.Save()"

if errorlevel 1 (
    echo.
    echo AVIS: No s'ha pogut crear la drecera.
) else (
    echo Drecera creada correctament.
)



REM ============================================================
REM 7. CONFIGURAR VS CODIUM (NOMÉS DESENVOLUPADORS)
REM ============================================================

if /I "%INSTALL_MODE%"=="desenvolupador" (

    echo Configurant VS Codium...
    echo.

    powershell -NoProfile -ExecutionPolicy Bypass ^
        -File "%PROJECT_DIR%\setup-vscode.ps1" ^
        -ProjectName "%PROJECT_ID%" ^
        -ProjectDir "%PROJECT_DIR%" ^
        -VenvPath "%VENV_PATH%" ^
        -PythonExe "%PYTHON_EXE%"

    if errorlevel 1 (
        echo.
        echo AVIS: No s'ha pogut configurar VS Codium.
    )

) else (
    echo Ometent configuracio de VS Codium.
)

echo.
echo ====================================
echo   ENTORN CREAT CORRECTAMENT
echo ====================================
echo.
echo Projecte:
echo   %CD%
echo.
echo Entorn virtual:
echo   %VENV_PATH%
echo.
echo Python:
echo   %PYTHON%
echo.
echo ====================================
echo.

pause