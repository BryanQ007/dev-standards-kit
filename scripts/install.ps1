<#
Instala el kit de normas en un proyecto: copia archivos de texto, nada más.
Seguro por diseño: sin red, sin privilegios, no ejecuta lo que copia, simulación por defecto,
no sobrescribe, salvo con -Update (solo lo que el proyecto no modificó) o -Force (deja un respaldo .bak).
Lo que completa el proyecto no se toca ni con -Force: la base de docs\ (plan, changelog, estado actual...) nunca,
y docs\standards\stack.md solo si además se pide un perfil con -Stack.

Uso (PowerShell 5.1 o 7):
  .\scripts\install.ps1 -Target ..\mi-proyecto                          # simulación
  .\scripts\install.ps1 -Target ..\mi-proyecto -Apply                   # copia
  .\scripts\install.ps1 -Target ..\mi-proyecto -Tools claude,cursor -Apply
  .\scripts\install.ps1 -Target ..\mi-proyecto -Stack nextjs-fastapi-postgres -Apply   # stack.md desde un perfil
  .\scripts\install.ps1 -ListStacks                                     # perfiles disponibles
  .\scripts\install.ps1 -PersonalSkills -Apply                          # skills en ~\.claude\skills
  .\scripts\install.ps1 -Target ..\proyecto-existente -Adopt -Apply    # proyecto ya creado: no pisa nada,
                                                                        # deja docs\adoption_report.md y los pasos
  .\scripts\install.ps1 -Target ..\mi-proyecto -Skills std-milestone,std-code-review -Apply
  .\scripts\install.ps1 -ListSkills                                     # skills disponibles
  .\scripts\install.ps1 -Target ..\mi-proyecto -Tools none -Ci -Apply    # pre-commit y GitHub Actions (no los activa)
  .\scripts\install.ps1 -Target ..\mi-proyecto -Update -Apply           # trae la versión nueva del kit: actualiza lo que
                                                                        # el proyecto no modificó y deja lo demás en .new
  .\scripts\install.ps1 -Target ..\mi-proyecto -Areas backend,database -Apply   # solo las normas de esas áreas
Menú interactivo: .\install.ps1 (o doble clic en install.cmd) en la raíz del kit.
Herramientas: claude, cursor, copilot, windsurf, cline, agents, gemini, none (por defecto: all). Skills: por defecto all.
Áreas: frontend, backend, database, containers, none (por defecto: all). Lo común se instala siempre.
Sin -Stack, docs\standards\stack.md queda como plantilla para completar (skill std-stack-setup).
Si la política de ejecución lo bloquea: powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1 ...
#>
param(
  [string]$Target = "",
  [string[]]$Tools = @("all"),
  [string[]]$Skills = @("all"),
  [string[]]$Areas = @("all"),
  [string]$Stack = "",
  [switch]$ListStacks,
  [switch]$ListSkills,
  [switch]$Apply,
  [switch]$Force,
  [switch]$PersonalSkills,
  [switch]$Adopt,
  [switch]$Update,
  [switch]$Ci
)
$ErrorActionPreference = "Stop"
$KitDir = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$KitVersion = (Get-Content (Join-Path $KitDir "VERSION") | Select-Object -First 1).Trim()
$SelectedTools = @($Tools | ForEach-Object { $_ -split "," } | ForEach-Object { $_.Trim().ToLower() } | Where-Object { $_ -ne "" })
$AvailableTools = @("claude", "cursor", "copilot", "windsurf", "cline", "agents", "gemini")
$SelectedAreas = @($Areas | ForEach-Object { $_ -split "," } | ForEach-Object { $_.Trim().ToLower() } | Where-Object { $_ -ne "" })
$AvailableAreas = @("frontend", "backend", "database", "containers")
$AvailableStacks = @(Get-ChildItem -Path (Join-Path $KitDir "profiles") -Filter "*.md" -File | ForEach-Object { $_.BaseName })

$SelectedSkills = @($Skills | ForEach-Object { $_ -split "," } | ForEach-Object { $_.Trim().ToLower() })
$AvailableSkills = @(Get-ChildItem -Path (Join-Path $KitDir "skills") -Directory | ForEach-Object { $_.Name })

if ($ListStacks) { $AvailableStacks; exit 0 }
if ($ListSkills) { $AvailableSkills; exit 0 }
foreach ($SkillName in $SelectedSkills) {
  if ($SkillName -eq "all") { continue }
  if ($SkillName -notmatch '^[a-z0-9-]+$') { Write-Error "Nombre de skill inválido: $SkillName" }
  if ($AvailableSkills -notcontains $SkillName) { Write-Error "No existe la skill '$SkillName' (ver -ListSkills)." }
}
$ToolsHint = "Disponibles: $($AvailableTools -join ', '), all, none"
if ($SelectedTools.Count -eq 0) { Write-Error "-Tools está vacío. $ToolsHint" }
foreach ($ToolName in $SelectedTools) {
  if (($AvailableTools + @("all", "none")) -notcontains $ToolName) { Write-Error "No existe la herramienta '$ToolName'. $ToolsHint" }
}
$AreasHint = "Disponibles: $($AvailableAreas -join ', '), all, none"
if ($SelectedAreas.Count -eq 0) { Write-Error "-Areas está vacío. $AreasHint" }
foreach ($AreaName in $SelectedAreas) {
  if (($AvailableAreas + @("all", "none")) -notcontains $AreaName) { Write-Error "No existe el área '$AreaName'. $AreasHint" }
}
if ($Adopt -and $Force) { Write-Error "-Adopt no se combina con -Force: en un proyecto existente no se pisa nada." }
if ($Update) {
  $IncompatibleOptions = @("Tools", "Skills", "Stack", "Areas", "Ci", "Force", "Adopt", "PersonalSkills") | Where-Object { $PSBoundParameters.ContainsKey($_) }
  if ($IncompatibleOptions) {
    Write-Error "-Update usa lo que el proyecto ya tiene instalado: no se combina con -$($IncompatibleOptions -join ', -'). Para sumar una herramienta o una skill, instalala sin -Update."
  }
}
if ($Stack -ne "") {
  if ($Stack -notmatch '^[a-z0-9-]+$') { Write-Error "Nombre de perfil inválido: $Stack" }
  if ($AvailableStacks -notcontains $Stack) {
    Write-Error "No existe el perfil '$Stack'. Disponibles: $($AvailableStacks -join ', ')"
  }
}

function Test-ToolSelected([string]$ToolName) {
  return ($SelectedTools -contains "all") -or ($SelectedTools -contains $ToolName)
}

. (Join-Path $PSScriptRoot "lib\manifest.ps1")
. (Join-Path $PSScriptRoot "lib\files.ps1")
. (Join-Path $PSScriptRoot "lib\areas.ps1")
. (Join-Path $PSScriptRoot "lib\updates.ps1")

if (-not $Apply) { Write-Output "SIMULACIÓN (no se copia nada). Agregá -Apply para instalar." }

if ($PersonalSkills) {
  $PersonalSkillsFolder = Join-Path $HOME ".claude\skills"
  Write-Output "Skills personales de Claude Code -> $PersonalSkillsFolder"
  Copy-SkillsInto $PersonalSkillsFolder
  if ($Target -eq "") { exit 0 }
  $NewEntries.Clear()  # las personales no son del proyecto: no van a su manifiesto
}

if ($Target -eq "" -or -not (Test-Path $Target -PathType Container)) {
  Write-Error "Indicá un proyecto existente con -Target <carpeta>."
}
$TargetDir = (Resolve-Path $Target).Path
if ($TargetDir -eq $KitDir) { Write-Error "El destino no puede ser el propio kit." }
Write-Output "Proyecto: $TargetDir"

$Previous = Read-PreviousInstallation
if ($Update) {
  if ($Previous.Version -eq "") { Write-Error "Este proyecto no tiene el kit instalado: instalalo sin -Update." }
  $SelectedTools = @(Select-AvailableChoices $Previous.Tools $AvailableTools)
  $SelectedSkills = @(Select-AvailableChoices $Previous.Skills $AvailableSkills)
  $SelectedAreas = @(Select-AvailableChoices $Previous.Areas $AvailableAreas)
  if ($AvailableStacks -contains $Previous.Stack) { $Stack = $Previous.Stack }
  Write-Output "Versión del kit: $($Previous.Version) -> $KitVersion · herramientas: $($SelectedTools -join ',') · skills: $($SelectedSkills -join ',') · áreas: $($SelectedAreas -join ',')"
}

$IsStackKept = ($Stack -eq "" -or $Update) -and (Test-Path (Join-Path $TargetDir "docs\standards\stack.md"))
$StackLabel = if ($IsStackKept) { "el que ya tiene el proyecto" } elseif ($Stack -ne "") { $Stack } else { "plantilla para completar" }
Write-Output "Normas -> docs\standards\ (stack: $StackLabel)"
Copy-StandardsInto (Join-Path $TargetDir "docs\standards")
# Procedimientos neutrales: cualquier asistente (o persona) los lee desde ahí, use la herramienta que use.
Write-Output "Procedimientos (skills) -> docs\standards\skills\"
Copy-SkillsInto (Join-Path $TargetDir "docs\standards\skills")
Write-Output "Base de la documentación del proyecto -> docs\"
Copy-ProjectDocs

if (Test-ToolSelected "claude") {
  Write-Output "Claude Code"
  Copy-KitFile "rules\claude\CLAUDE.md" (Join-Path $TargetDir "CLAUDE.md")
  # Sin copia en el proyecto si las skills son personales; -Update respeta cómo estaba instalado.
  $HasProjectSkills = Test-Path (Join-Path $TargetDir ".claude\skills\std-*")
  if (-not $PersonalSkills -and (-not $Update -or $HasProjectSkills)) { Copy-SkillBridgesInto (Join-Path $TargetDir ".claude\skills") }
}
if (Test-ToolSelected "agents") {
  Write-Output "AGENTS.md (Codex, Cursor, Jules, Zed, Aider...)"
  Copy-KitFile "rules\agents\AGENTS.md" (Join-Path $TargetDir "AGENTS.md")
}
if (Test-ToolSelected "cursor") { Write-Output "Cursor"; Copy-KitFolder "rules\cursor\rules" (Join-Path $TargetDir ".cursor\rules") }
if (Test-ToolSelected "copilot") {
  Write-Output "GitHub Copilot"
  Copy-KitFile "rules\copilot\copilot-instructions.md" (Join-Path $TargetDir ".github\copilot-instructions.md")
  Copy-KitFolder "rules\copilot\instructions" (Join-Path $TargetDir ".github\instructions")
}
if (Test-ToolSelected "windsurf") { Write-Output "Windsurf"; Copy-KitFolder "rules\windsurf\rules" (Join-Path $TargetDir ".windsurf\rules") }
if (Test-ToolSelected "cline") { Write-Output "Cline"; Copy-KitFolder "rules\cline" (Join-Path $TargetDir ".clinerules") }
if (Test-ToolSelected "gemini") {
  Write-Output "Gemini CLI"
  Copy-KitFile "rules\gemini\GEMINI.md" (Join-Path $TargetDir "GEMINI.md")
  if (-not (Test-ToolSelected "agents")) { Write-Warning "GEMINI.md apunta a AGENTS.md: instalá también 'agents'." }
}

if ($Ci -or ($Update -and $OldEntries[".githooks/check_files.sh"])) { Copy-AutomaticChecks }

if ($Adopt) {
  Write-Output "Adopción en un proyecto existente"
  Copy-ProjectFile "templates\adoption_report.md" (Join-Path $TargetDir "docs\adoption_report.md")
  Write-Output @"
Próximos pasos (proyecto existente):
  1. Combiná a mano los archivos marcados "ya existe, no se toca".
  2. Completá docs\standards\stack.md con lo que usa el proyecto (procedimiento std-stack-setup).
  3. Corré la auditoría de solo lectura: docs\standards\skills\std-project-adoption\SKILL.md
     (o pedile a tu asistente "auditá el proyecto con std-project-adoption"). Llena docs\adoption_report.md.
  4. Corregí primero lo urgente del informe; después aprobá el plan de adaptación que se agrega a docs\plan.md.
  5. Ejecutá el plan de a un hito por vez (std-milestone y std-commit-handoff).
"@
}

Copy-PendingEntries
if ($Apply) {
  if (-not $Update) {
    $SelectedTools = @(Merge-Choices $Previous.Tools $SelectedTools)
    $SelectedSkills = @(Merge-Choices $Previous.Skills $SelectedSkills)
    $SelectedAreas = @(Merge-Choices $Previous.Areas $SelectedAreas)
    if ($Stack -eq "") { $ManifestStack = $Previous.Stack } else { $ManifestStack = $Stack }
  } else { $ManifestStack = $Stack }
  Write-Manifest $SelectedTools $SelectedSkills $ManifestStack $SelectedAreas
}

if ($Update) { Write-UpdateSummary }
if ($Stack -eq "" -and -not $IsStackKept) { Write-Output "Pendiente: completá docs\standards\stack.md (a mano o con la skill std-stack-setup)." }
Write-Output "Listo. Revisá los archivos copiados y commitealos en el proyecto si corresponde."
