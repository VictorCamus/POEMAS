@echo off
setlocal

REM ============================================================
REM CONFIGURACIO
REM ============================================================

REM Detectar carpeta del projecte
for %%I in ("%~dp0.") do set "PROJECT_DIR=%%~fI"

REM Entorns virtuals
set "VENV_HOME=%USERPROFILE%\.virtualenvs"

REM Ruta de uv
set "UV=%USERPROFILE%\.local\bin\uv.exe"

REM Python provisional per llegir TOML
set "BOOTSTRAP_PYTHON=3.11"


REM ============================================================
REM 1. COMPROVAR UV
REM ============================================================

if not exist "%UV%" (
    echo ERROR: No s'ha trobat uv.
    pause
    exit /b 1
)


REM ============================================================
REM 2. LLEGIR IDENTIFICADOR DEL PROJECTE
REM ============================================================

set "CONFIG_OUTPUT=%TEMP%\project-config-%RANDOM%-%RANDOM%.tmp"

"%UV%" run --no-project --python %BOOTSTRAP_PYTHON% "%PROJECT_DIR%\read_config.py" "%PROJECT_DIR%\pyproject.toml" > "%CONFIG_OUTPUT%"

if errorlevel 1 (
    del "%CONFIG_OUTPUT%" >nul 2>&1
    echo ERROR: No s'ha pogut llegir pyproject.toml.
    pause
    exit /b 1
)

for /f "usebackq tokens=1,* delims==" %%A in ("%CONFIG_OUTPUT%") do (
    set "%%A=%%B"
)

del "%CONFIG_OUTPUT%" >nul 2>&1

if not defined PROJECT_ID (
    echo ERROR: No s'ha definit PROJECT_ID.
    pause
    exit /b 1
)


REM ============================================================
REM 3. COMPROVAR ENTORN VIRTUAL
REM ============================================================

set "PYTHON=%VENV_HOME%\%PROJECT_ID%\Scripts\python.exe"

if not exist "%PYTHON%" (
    echo ERROR: No s'ha trobat l'entorn virtual.
    echo.
    echo Executa primer setup.cmd.
    pause
    exit /b 1
)


REM ============================================================
REM 4. EXECUTAR APLICACIO
REM ============================================================

pushd "%PROJECT_DIR%" >nul

"%PYTHON%" "%PROJECT_DIR%\main.py" %*

set "EXIT_CODE=%ERRORLEVEL%"

popd

if not "%EXIT_CODE%"=="0" pause

exit /b %EXIT_CODE%