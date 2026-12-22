<#
Menú interactivo del kit: pregunta qué instalar y llama a scripts\install.ps1 con esas opciones.
Primero muestra la simulación y recién instala si se confirma. No usa red ni privilegios.
Uso: .\install.ps1 (o doble clic en install.cmd) en la raíz del kit, o .\scripts\menu.ps1
#>
$ErrorActionPreference = "Stop"
$KitDir = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$Installer = Join-Path $KitDir "scripts\install.ps1"
$KitVersion = (Get-Content (Join-Path $KitDir "VERSION") -ErrorAction SilentlyContinue | Select-Object -First 1)
$MenuIdes = @("vscode", "cursor", "windsurf", "jetbrains")
$MenuAis = @("claude", "codex", "antigravity", "copilot", "gemini", "cline")
$MenuAreas = @("frontend", "backend", "database", "containers")
$SkillNames = @(Get-ChildItem -Path (Join-Path $KitDir "skills") -Directory | ForEach-Object { $_.Name })
$StackNames = @(Get-ChildItem -Path (Join-Path $KitDir "profiles") -Filter "*.md" -File | ForEach-Object { $_.BaseName })

function Show-Title([string]$Subtitle) {
  Write-Host ""
  Write-Host "=================================================="
  Write-Host "  dev-standards-kit $KitVersion · $Subtitle"
  Write-Host "=================================================="
}

function Read-Answer([string]$Question, [string]$DefaultValue) {
  $Prompt = if ($DefaultValue -ne "") { "$Question [$DefaultValue]" } else { $Question }
  $TypedAnswer = Read-Host $Prompt
  if ([string]::IsNullOrWhiteSpace($TypedAnswer)) { return $DefaultValue }
  return $TypedAnswer.Trim()
}

function Get-SkillSummary([string]$SkillName) {
  $DescriptionLine = Get-Content (Join-Path $KitDir "skills\$SkillName\SKILL.md") | Where-Object { $_ -like "description: *" } | Select-Object -First 1
  $FirstSentence = ($DescriptionLine -replace "^description: ", "") -replace "\. .*$", ""
  if ($FirstSentence.Length -gt 95) { $FirstSentence = $FirstSentence.Substring(0, 95) }
  return $FirstSentence
}

function Show-Skills {
  Show-Title "skills (procedimientos)"
  for ($SkillIndex = 0; $SkillIndex -lt $SkillNames.Count; $SkillIndex++) {
    Write-Host ("  {0,2}. {1,-24} {2}" -f ($SkillIndex + 1), $SkillNames[$SkillIndex], (Get-SkillSummary $SkillNames[$SkillIndex]))
  }
}

function Show-Stacks {
  Show-Title "perfiles de stack"
  for ($StackIndex = 0; $StackIndex -lt $StackNames.Count; $StackIndex++) {
    Write-Host ("  {0}. {1}" -f ($StackIndex + 1), $StackNames[$StackIndex])
  }
}

function Select-FromList([string[]]$Items, [string]$TypedNumbers) {
  $PickedItems = @()
  foreach ($TypedNumber in ($TypedNumbers -split "[ ,]+")) {
    $ParsedNumber = 0
    if ([int]::TryParse($TypedNumber, [ref]$ParsedNumber) -and $ParsedNumber -ge 1 -and $ParsedNumber -le $Items.Count) {
      $PickedItems += $Items[$ParsedNumber - 1]
    }
  }
  return $PickedItems
}

function Read-TargetFolder {
  while ($true) {
    $TypedFolder = Read-Answer "Ruta del proyecto (carpeta existente)" ""
    if ($TypedFolder -ne "" -and (Test-Path $TypedFolder -PathType Container)) { Show-GitLinkWarning $TypedFolder; return $TypedFolder }
    Write-Host "  No existe esa carpeta. Probá de nuevo (o Ctrl+C para salir)."
  }
}

function Show-GitLinkWarning([string]$TargetFolder) {
  # Solo avisa: el instalador nunca copia .git, pero el kit no tiene que subirse con el proyecto.
  $TargetPath = (Resolve-Path $TargetFolder).Path.TrimEnd('\') + '\'
  if (($KitDir.TrimEnd('\') + '\').StartsWith($TargetPath, [System.StringComparison]::OrdinalIgnoreCase)) {
    & git -C $TargetPath check-ignore -q $KitDir 2>$null
    if ($LASTEXITCODE -ne 0) {
      Write-Host "  ⚠ El kit está DENTRO del proyecto y git no lo ignora: se subiría con el proyecto."
      Write-Host "    Agregá su carpeta al .gitignore del proyecto, o mové el kit afuera (README, 'Dónde poner el kit')."
    }
  }
  if (Test-Path (Join-Path $KitDir ".git")) {
    Write-Host "  ⓘ El kit tiene su propio .git (conectado a su repositorio). Lo instalado son copias sin vínculo;"
    Write-Host "    si no vas a modificar el kit, podés desconectarlo borrando $KitDir\.git."
  }
}

function Read-StackChoice {
  Show-Stacks
  Write-Host "  0. Plantilla en blanco (completar stack.md después)"
  $TypedStack = Read-Answer "Elegí el stack" "0"
  if ($TypedStack -eq "0") { return "" }
  $PickedStacks = @(Select-FromList $StackNames $TypedStack)
  if ($PickedStacks.Count -eq 0) { Write-Host "  Opción no válida: plantilla en blanco."; return "" }
  return $PickedStacks[0]
}

function Read-SkillsChoice {
  Show-Skills
  $TypedSkills = Read-Answer "Números de las skills, separados por espacio (o 'todas')" "todas"
  if ($TypedSkills -eq "todas") { return @("all") }
  $PickedSkills = @(Select-FromList $SkillNames $TypedSkills)
  if ($PickedSkills.Count -eq 0) { Write-Host "  Ninguna válida: se instalan todas."; return @("all") }
  return $PickedSkills
}

function Read-AreasChoice {  # qué tiene el proyecto: define qué normas, skills y reglas se instalan
  Show-Title "qué tiene el proyecto"
  Write-Host "  1. frontend     pantallas: normas de frontend, responsive, diseño y accesibilidad"
  Write-Host "  2. backend      API, reglas de negocio e integraciones"
  Write-Host "  3. database     base de datos, migraciones y seeders"
  Write-Host "  4. containers   Docker: Dockerfile y compose"
  Write-Host "  Lo común (arquitectura, seguridad, tests, hitos, operación, rendimiento) se instala siempre."
  $TypedAreas = Read-Answer "Números de las áreas, separados por espacio (Enter = todas, 'ninguna' = solo lo común)" ""
  if ($TypedAreas -eq "") { return @("all") }
  if ($TypedAreas -eq "ninguna") { return @("none") }
  $PickedAreas = @(Select-FromList $MenuAreas $TypedAreas)
  if ($PickedAreas.Count -eq 0) { Write-Host "  Ninguna válida: se instalan todas."; return @("all") }
  return $PickedAreas
}

function Test-UncommittedChanges([string]$TargetFolder) {
  if (-not (Get-Command git -ErrorAction SilentlyContinue)) { return $false }
  $PreviousPreference = $ErrorActionPreference; $ErrorActionPreference = "Continue"
  try { $GitStatus = & git -C $TargetFolder status --porcelain 2>$null } catch { $GitStatus = $null }
  finally { $ErrorActionPreference = $PreviousPreference }
  return [bool]$GitStatus
}

function Show-Choices([string[]]$Items) {
  for ($ChoiceIndex = 0; $ChoiceIndex -lt $Items.Count; $ChoiceIndex++) { Write-Host ("  {0}. {1}" -f ($ChoiceIndex + 1), $Items[$ChoiceIndex]) }
}

function Get-IdeToolKeys([string]$Ide) {
  # VS Code y JetBrains no tienen carpeta propia
  switch ($Ide) {
    "cursor" { return @("cursor") }
    "windsurf" { return @("windsurf") }
    default { return @() }
  }
}

function Get-AiToolKeys([string]$Ai) {
  # codex y antigravity leen AGENTS.md; gemini también lo necesita
  switch ($Ai) {
    "claude" { return @("claude") }
    "codex" { return @("agents") }
    "antigravity" { return @("agents") }
    "copilot" { return @("copilot") }
    "cline" { return @("cline") }
    "gemini" { return @("agents", "gemini") }
    default { return @() }
  }
}

function Read-ToolsChoice {
  $ToolKeys = @()
  Show-Title "editor o IDE"
  Show-Choices $MenuIdes
  Write-Host "  VS Code y JetBrains no necesitan carpeta propia: usan las reglas del asistente que elijas."
  $TypedIdes = Read-Answer "Números de los editores que usás, separados por espacio (Enter = ninguno)" ""
  foreach ($Ide in @(Select-FromList $MenuIdes $TypedIdes)) {
    foreach ($Key in @(Get-IdeToolKeys $Ide)) { if ($ToolKeys -notcontains $Key) { $ToolKeys += $Key } }
  }
  Show-Title "asistente de IA"
  Show-Choices $MenuAis
  Write-Host "  codex y antigravity leen AGENTS.md: se instala una sola vez."
  Write-Host "  Las normas y los procedimientos se instalan siempre, uses la herramienta que uses."
  while ($true) {
    $TypedAis = Read-Answer "Números de los asistentes que vas a usar, separados por espacio ('ninguna' para no instalar reglas de IA)" ""
    if ($TypedAis -eq "ninguna") { break }
    if ($TypedAis -eq "") { Write-Host "  Elegí al menos uno, o 'ninguna'."; continue }
    $PickedAis = @(Select-FromList $MenuAis $TypedAis)
    if ($PickedAis.Count -gt 0) {
      foreach ($Ai in $PickedAis) {
        foreach ($Key in @(Get-AiToolKeys $Ai)) { if ($ToolKeys -notcontains $Key) { $ToolKeys += $Key } }
      }
      break
    }
    Write-Host "  Ninguna opción válida. Probá de nuevo."
  }
  if ($ToolKeys.Count -eq 0) { return @("none") }
  return $ToolKeys
}

function Invoke-Installation([string]$TargetFolder, [string]$StackName, [string[]]$Skills, [string[]]$Tools, [bool]$IsAdopt, [string[]]$Areas) {
  $WantsChecks = (Read-Answer "¿Agregar los controles automáticos: pre-commit y GitHub Actions? (s/N)" "N") -match '^(s|si|sí)$'
  Show-Title "resumen"
  Write-Host "  Proyecto:     $TargetFolder"
  Write-Host ("  Stack:        " + $(if ($StackName -ne "") { $StackName } else { "plantilla en blanco" }))
  Write-Host ("  Áreas:        " + ($Areas -join ","))
  Write-Host ("  Skills:       " + ($Skills -join ","))
  Write-Host ("  Herramientas: " + ($Tools -join ","))
  Write-Host ("  Controles:    " + $(if ($WantsChecks) { "pre-commit y GitHub Actions" } else { "sin controles automáticos" }))
  if ($IsAdopt) { Write-Host "  Modo:         adopción (no pisa nada)" }
  $InstallerArguments = @{ Target = $TargetFolder; Skills = $Skills; Tools = $Tools; Areas = $Areas }
  if ($StackName -ne "") { $InstallerArguments.Stack = $StackName }
  if ($IsAdopt) { $InstallerArguments.Adopt = $true }
  if ($WantsChecks) { $InstallerArguments.Ci = $true }
  Write-Host ""
  Write-Host "SIMULACIÓN: esto es lo que se copiaría."
  & $Installer @InstallerArguments
  Write-Host ""
  $Confirmation = Read-Answer "¿Instalar ahora? (s/N)" "N"
  if ($Confirmation -match '^(s|si|sí)$') {
    & $Installer @InstallerArguments -Apply
    Write-Host ""
    Write-Host "Siguiente paso: revisá lo copiado con 'git diff' en el proyecto y seguí el README del kit (Tutoriales 1 a 4)."
  } else {
    Write-Host "No se instaló nada."
  }
}

function Invoke-Update([string]$TargetFolder) {
  if (Test-UncommittedChanges $TargetFolder) {
    Write-Host "  ⚠ El proyecto tiene cambios sin commitear. Conviene commitearlos antes, para ver con claridad qué cambia el kit."
    if ((Read-Answer "¿Seguir igual? (s/N)" "N") -notmatch '^(s|si|sí)$') { Write-Host "No se actualizó nada."; return }
  }
  Write-Host ""
  Write-Host "SIMULACIÓN: esto es lo que se actualizaría."
  try {
    & $Installer -Target $TargetFolder -Update
    Write-Host ""
    $Confirmation = Read-Answer "¿Actualizar ahora? (s/N)" "N"
    if ($Confirmation -notmatch '^(s|si|sí)$') { Write-Host "No se actualizó nada."; return }
    & $Installer -Target $TargetFolder -Update -Apply
  } catch { Write-Host "  $($_.Exception.Message)" }
}

while ($true) {
  Show-Title "instalador"
  Write-Host "  1. Instalar todas las skills y las reglas de las herramientas que elijas"
  Write-Host "  2. Instalar eligiendo skills y herramientas"
  Write-Host "  3. Adoptar el estándar en un proyecto ya creado (no pisa nada, deja el informe)"
  Write-Host "  4. Actualizar un proyecto que ya tiene el kit (conserva lo que modificaste)"
  Write-Host "  5. Ver qué hace cada skill"
  Write-Host "  6. Ver los perfiles de stack"
  Write-Host "  0. Salir"
  switch (Read-Answer "Opción" "1") {
    "1" { $Folder = Read-TargetFolder; $StackName = Read-StackChoice; $Areas = Read-AreasChoice; $Tools = Read-ToolsChoice; Invoke-Installation $Folder $StackName @("all") $Tools $false $Areas }
    "2" {
      $Folder = Read-TargetFolder; $StackName = Read-StackChoice; $Areas = Read-AreasChoice; $Skills = Read-SkillsChoice; $Tools = Read-ToolsChoice
      Invoke-Installation $Folder $StackName $Skills $Tools $false $Areas
    }
    "3" { $Folder = Read-TargetFolder; $StackName = Read-StackChoice; $Areas = Read-AreasChoice; $Tools = Read-ToolsChoice; Invoke-Installation $Folder $StackName @("all") $Tools $true $Areas }
    "4" { $Folder = Read-TargetFolder; Invoke-Update $Folder }
    "5" { Show-Skills }
    "6" { Show-Stacks }
    { $_ -in @("0", "q", "salir") } { Write-Host "Listo."; exit 0 }
    default { Write-Host "  Opción no válida." }
  }
}
