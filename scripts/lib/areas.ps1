# Áreas del proyecto: según lo que tiene (frontend, backend, base de datos, contenedores) se instalan sus normas,
# skills y reglas. El mapa está en areas.txt; lo que no figura ahí va siempre. Lo carga scripts\install.ps1.
$AreaOfKitPath = @{}
foreach ($AreaLine in [System.IO.File]::ReadAllLines((Join-Path $KitDir "scripts\lib\areas.txt"))) {
  if ($AreaLine -match '^\s*#') { continue }
  $AreaFields = -split $AreaLine
  if ($AreaFields.Count -ge 2) { $AreaOfKitPath[$AreaFields[1]] = $AreaFields[0] }
}

function Test-KitPathSelected([string]$KitPath) {  # ruta en el kit con "/" (standards/x.md, skills/std-x, rules/…)
  if ($SelectedAreas -contains "all") { return $true }
  $PathArea = $AreaOfKitPath[($KitPath -replace '\\', '/')]
  return (-not $PathArea) -or ($SelectedAreas -contains $PathArea)
}
