param(
    [string]$ProjectName,
    [string]$ProjectDir,
    [string]$VenvPath,
    [string]$PythonExe
)

$ErrorActionPreference = "Stop"

try {
    # Ruta del workspace
    $vscodeDir = Join-Path $ProjectDir ".vscode"
    $workspacePath = Join-Path $vscodeDir "$ProjectName.code-workspace"

    if (-not (Test-Path $vscodeDir)) {
        New-Item -ItemType Directory -Path $vscodeDir -Force | Out-Null
    }

    # Llig el workspace existent o en crea un de nou
    if (Test-Path $workspacePath) {
        $workspace = Get-Content $workspacePath -Raw | ConvertFrom-Json
    } else {
        $workspace = [PSCustomObject]@{}
    }

    if ($null -eq $workspace) {
        $workspace = [PSCustomObject]@{}
    }

    # Configuració de les carpetes
    $workspace | Add-Member -MemberType NoteProperty `
        -Name "folders" `
        -Value @([PSCustomObject]@{ path = ".." }) -Force

    # Configuració general
    if ($null -eq $workspace.settings) {
        $workspace | Add-Member -MemberType NoteProperty `
            -Name "settings" `
            -Value ([PSCustomObject]@{}) -Force
    }

    $settings = $workspace.settings

    # Entorn virtual de uv
    $terminal = $settings."terminal.integrated.env.windows"

    if ($null -eq $terminal) {
        $terminal = [PSCustomObject]@{}
    }

    $terminal | Add-Member -MemberType NoteProperty `
        -Name "UV_PROJECT_ENVIRONMENT" `
        -Value $VenvPath -Force

    $settings | Add-Member -MemberType NoteProperty `
        -Name "terminal.integrated.env.windows" `
        -Value $terminal -Force

    # Python
    $settings | Add-Member -MemberType NoteProperty `
        -Name "python.defaultInterpreterPath" `
        -Value $PythonExe -Force

    $settings | Add-Member -MemberType NoteProperty `
        -Name "python.createEnvironment.contentButton" `
        -Value "show" -Force

    # Ruff
    $settings | Add-Member -MemberType NoteProperty `
        -Name "ruff.importStrategy" `
        -Value "fromEnvironment" -Force

    # MyPy
    $settings | Add-Member -MemberType NoteProperty `
        -Name "mypy-type-checker.interpreter" `
        -Value @($PythonExe) -Force

    $settings | Add-Member -MemberType NoteProperty `
        -Name "mypy-type-checker.importStrategy" `
        -Value "fromEnvironment" -Force

    $settings | Add-Member -MemberType NoteProperty `
        -Name "mypy-type-checker.reportingScope" `
        -Value "file" -Force

    # ty
    $settings | Add-Member -MemberType NoteProperty `
        -Name "ty.importStrategy" `
        -Value "fromEnvironment" -Force

    $settings | Add-Member -MemberType NoteProperty `
        -Name "ty.interpreter" `
        -Value $PythonExe -Force

    $settings | Add-Member -MemberType NoteProperty `
        -Name "ty.configuration" `
        -Value ([PSCustomObject]@{
            rules = [PSCustomObject]@{
                "unresolved-reference" = "error"
            }
        }) -Force

    # Guarda el workspace
    $workspace |
        ConvertTo-Json -Depth 20 |
        Set-Content -LiteralPath $workspacePath -Encoding UTF8

    Write-Host "Workspace creat correctament:"
    Write-Host "  $workspacePath"
}
catch {
    Write-Error "No s'ha pogut configurar VS Codium: $_"
    exit 1
}