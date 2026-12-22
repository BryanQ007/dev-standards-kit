# Manifiesto del proyecto: docs\standards\.kit-manifest. Lo carga scripts\install.ps1; no se corre solo.
# Guarda la versión del kit, lo elegido al instalar y la huella de cada archivo tal como lo trajo el kit.
# Con esa huella, -Update distingue lo que el proyecto modificó de lo que no.
# El formato es el mismo que escribe manifest.sh: un proyecto se puede actualizar desde sh o PowerShell.

$ManifestPath = "docs\standards\.kit-manifest"
$OldEntries = @{}
$NewEntries = @{}
$KnownHashes = @(Get-Content (Join-Path $PSScriptRoot "known_hashes.txt"))  # archivos publicados antes de la 1.4.0

# Huella sin los retornos de carro: git puede cambiar los fines de línea sin que nadie edite el archivo.
function Get-NormalizedHash([string]$FilePath) {
  [byte[]]$ContentBytes = @([System.IO.File]::ReadAllBytes($FilePath) -ne 13)
  $Hasher = [System.Security.Cryptography.SHA256]::Create()
  try { return ([System.BitConverter]::ToString($Hasher.ComputeHash($ContentBytes)) -replace "-", "").ToLower() }
  finally { $Hasher.Dispose() }
}

function Get-InstalledTools {  # proyecto sin manifiesto: qué herramientas del kit tiene instaladas
  $RuleFiles = [ordered]@{
    claude = "CLAUDE.md"; agents = "AGENTS.md"; cursor = ".cursor\rules\std-core.mdc"
    copilot = ".github\copilot-instructions.md"; windsurf = ".windsurf\rules\std-core.md"
    cline = ".clinerules\std-core.md"; gemini = "GEMINI.md"
  }
  $DetectedTools = @($RuleFiles.Keys | Where-Object {
    $RuleFile = Join-Path $TargetDir $RuleFiles[$_]
    (Test-Path $RuleFile) -and (Select-String -Path $RuleFile -Pattern "docs/standards" -SimpleMatch -Quiet)
  })
  if ($DetectedTools.Count -eq 0) { return @("none") }
  return $DetectedTools
}

function Get-InstalledSkills {  # "all" si están todas las del kit (o ninguna); si no, la lista
  $DetectedSkills = @($AvailableSkills | Where-Object { Test-Path (Join-Path $TargetDir "docs\standards\skills\$_\SKILL.md") })
  if ($DetectedSkills.Count -eq 0 -or $DetectedSkills.Count -eq $AvailableSkills.Count) { return @("all") }
  return $DetectedSkills
}

function Read-PreviousInstallation {  # carga $OldEntries y devuelve versión, herramientas, skills, áreas y perfil
  $Installation = @{ Version = ""; Tools = @(); Skills = @(); Areas = @(); Stack = "" }
  $ManifestFile = Join-Path $TargetDir $ManifestPath
  if (Test-Path $ManifestFile) {
    foreach ($ManifestLine in (Get-Content $ManifestFile -Encoding UTF8)) {
      if ($ManifestLine -match '^([0-9a-f]{64})  (.+)$') { $OldEntries[$Matches[2]] = $Matches[1] }
      elseif ($ManifestLine -match '^version=([0-9.]+)$') { $Installation.Version = $Matches[1] }
      elseif ($ManifestLine -match '^tools=([a-z0-9,-]+)$') { $Installation.Tools = @($Matches[1] -split ",") }
      elseif ($ManifestLine -match '^skills=([a-z0-9,-]+)$') { $Installation.Skills = @($Matches[1] -split ",") }
      elseif ($ManifestLine -match '^areas=([a-z0-9,-]+)$') { $Installation.Areas = @($Matches[1] -split ",") }
      elseif ($ManifestLine -match '^stack=([a-z0-9-]+)$') { $Installation.Stack = $Matches[1] }
    }
    if ($Installation.Areas.Count -eq 0) { $Installation.Areas = @("all") }  # manifiesto anterior a la 1.9.0: se instalaban todas
  } elseif (Test-Path (Join-Path $TargetDir "docs\standards\README.md")) {
    $Installation.Version = "anterior a la 1.4.0"
    $Installation.Tools = @(Get-InstalledTools)
    $Installation.Skills = @(Get-InstalledSkills)
    $Installation.Areas = @("all")
  }
  return $Installation
}

function Merge-Choices([string[]]$OldChoices, [string[]]$NewChoices) {  # sin repetir; "all" gana y "none" se descarta
  $MergedChoices = @(@($OldChoices) + @($NewChoices) | Where-Object { $_ -and $_ -ne "none" } | Select-Object -Unique)
  if ($MergedChoices -contains "all") { return @("all") }
  if ($MergedChoices.Count -eq 0) { return @("none") }
  return $MergedChoices
}

function Select-AvailableChoices([string[]]$SavedChoices, [string[]]$AvailableChoices) {  # descarta lo que el kit ya no trae
  $KeptChoices = @()
  foreach ($SavedChoice in $SavedChoices) {
    if (($AvailableChoices + @("all", "none")) -contains $SavedChoice) { $KeptChoices += $SavedChoice }
    else { Write-Warning "el kit ya no trae: $SavedChoice" }
  }
  if ($KeptChoices.Count -eq 0) { return @("none") }
  return $KeptChoices
}

function Copy-PendingEntries {  # entradas que esta corrida no tocó: se conservan; con -Update, ya no están en el kit
  foreach ($OldPath in @($OldEntries.Keys | Sort-Object)) {
    if ($NewEntries.ContainsKey($OldPath)) { continue }
    if (-not $Update) { $NewEntries[$OldPath] = $OldEntries[$OldPath] }
    elseif (Test-Path (Join-Path $TargetDir $OldPath)) { Write-Output "  ! ya no está en el kit: $OldPath (borralo si no lo usás)" }
  }
}

function Write-Manifest([string[]]$ToolNames, [string[]]$SkillNames, [string]$StackName, [string[]]$AreaNames) {
  [string[]]$SortedPaths = @($NewEntries.Keys)
  [System.Array]::Sort($SortedPaths, [System.StringComparer]::Ordinal)
  $ManifestLines = @(
    "# Lo escribe el instalador de dev-standards-kit. No se edita; se commitea con el proyecto."
    "version=$KitVersion"
    "tools=$($ToolNames -join ',')"
    "skills=$($SkillNames -join ',')"
    "areas=$($AreaNames -join ',')"
    "stack=$StackName"
  ) + @($SortedPaths | ForEach-Object { "$($NewEntries[$_])  $_" })
  $Utf8WithoutBom = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllText((Join-Path $TargetDir $ManifestPath), (($ManifestLines -join "`n") + "`n"), $Utf8WithoutBom)
}
