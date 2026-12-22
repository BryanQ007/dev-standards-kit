<#
Tests de scripts\install.ps1. Uso: .\tests\install_test.ps1 (PowerShell 5.1 o 7)
Trabaja en una carpeta temporal con una copia del kit, que se borra al terminar. Sin red ni dependencias.
Si hay un sh disponible, comprueba además que los dos instaladores escriben el mismo manifiesto.
#>
$ErrorActionPreference = "Stop"
$RepoDir = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$WorkDir = Join-Path ([System.IO.Path]::GetTempPath()) ("kit-tests-" + [guid]::NewGuid())
$Kit = Join-Path $WorkDir "kit"
$Results = @{ Passed = 0; Failed = 0 }

function Test-That([string]$CheckName, [bool]$IsTrue) {
  if ($IsTrue) { $Results.Passed++; Write-Host "ok    $CheckName" } else { $Results.Failed++; Write-Host "FALLA $CheckName" }
}
function Test-Text([string]$FilePath, [string]$ExpectedText) {
  return (Test-Path $FilePath) -and [System.IO.File]::ReadAllText($FilePath).Contains($ExpectedText)
}
function Test-Rejected([hashtable]$Options) {
  try { & "$Kit\scripts\install.ps1" @Options *> $null; return $false } catch { return $true }
}
function Invoke-Install([hashtable]$Options) { return (& "$Kit\scripts\install.ps1" @Options 3>$null | Out-String) }
function Copy-Kit {
  if (Test-Path $Kit) { Remove-Item $Kit -Recurse -Force }
  New-Item -ItemType Directory $Kit | Out-Null
  foreach ($KitItem in "VERSION", "CHANGELOG.md", "rules", "standards", "skills", "profiles", "templates", "scripts") {
    Copy-Item (Join-Path $RepoDir $KitItem) $Kit -Recurse
  }
}
function New-Project([string]$ProjectName) { return (New-Item -ItemType Directory (Join-Path $WorkDir $ProjectName)).FullName }
function Add-Text([string]$FilePath, [string]$NewText) { [System.IO.File]::AppendAllText($FilePath, "$NewText`n") }

try {
  New-Item -ItemType Directory $WorkDir | Out-Null
  Copy-Kit
  $Project = New-Project "proyecto simulado"
  Invoke-Install @{ Target = $Project; Tools = "claude" } | Out-Null
  Test-That "la simulación no escribe nada" (@(Get-ChildItem $Project -Force).Count -eq 0)

  $Project = New-Project "proyecto nuevo"; $Norms = "$Project\docs\standards"; $Manifest = "$Norms\.kit-manifest"
  Invoke-Install @{ Target = $Project; Tools = "claude"; Apply = $true } | Out-Null
  Test-That "instala en una ruta con espacios" (Test-Path "$Norms\naming.md")
  Test-That "copia las skills de Claude Code" (Test-Path "$Project\.claude\skills\std-milestone\SKILL.md")
  $SkillBridge = [System.IO.File]::ReadAllText("$Project\.claude\skills\std-milestone\SKILL.md")
  $SkillDescription = ([System.IO.File]::ReadAllLines("$RepoDir\skills\std-milestone\SKILL.md") | Where-Object { $_ -like "description:*" })
  Test-That "la skill de Claude Code es un puente a docs/standards/skills" ($SkillBridge.Contains("docs/standards/skills/std-milestone/SKILL.md"))
  Test-That "el puente lleva la misma descripción que la skill" ($SkillBridge.Contains($SkillDescription))
  Test-That "el puente no copia el procedimiento" (-not $SkillBridge.Contains("## Al cerrar"))
  Test-That "no instala herramientas que no se pidieron" (-not (Test-Path "$Project\.cursor"))
  foreach ($Document in "context", "business_rules", "plan", "changelog", "current_stage", "runbook", "decisions\README", "decisions\0000-plantilla") {
    Test-That "crea docs\$Document.md" (Test-Path "$Project\docs\$Document.md")
  }
  $ManifestBefore = [System.IO.File]::ReadAllText($Manifest)
  Invoke-Install @{ Target = $Project; Tools = "claude"; Apply = $true } | Out-Null
  Test-That "repetir la instalación no cambia el manifiesto" ([System.IO.File]::ReadAllText($Manifest) -ceq $ManifestBefore)
  Invoke-Install @{ Target = $Project; Tools = "cursor"; Apply = $true } | Out-Null
  Test-That "sumar una herramienta conserva la anterior" (Test-Text $Manifest "tools=claude,cursor")
  Test-That "sumar una herramienta conserva sus archivos en el manifiesto" (Test-Text $Manifest "  CLAUDE.md")

  $Project = New-Project "invalidas"
  Test-That "rechaza una herramienta que no existe" (Test-Rejected @{ Target = $Project; Tools = "claud"; Apply = $true })
  Test-That "rechaza -Tools vacío" (Test-Rejected @{ Target = $Project; Tools = ""; Apply = $true })
  Test-That "rechaza -Update con -Tools" (Test-Rejected @{ Target = $Project; Update = $true; Tools = "claude"; Apply = $true })
  Test-That "rechaza -Update sin el kit instalado" (Test-Rejected @{ Target = $Project; Update = $true; Apply = $true })
  Test-That "los rechazos no escriben nada" (@(Get-ChildItem $Project -Force).Count -eq 0)

  $Project = New-Project "forzado"; $Norms = "$Project\docs\standards"
  $ForceOptions = @{ Target = $Project; Tools = "none"; Force = $true; Apply = $true }
  Invoke-Install @{ Target = $Project; Tools = "none"; Apply = $true } | Out-Null
  Add-Text "$Norms\stack.md" "STACK PROPIO"; Add-Text "$Project\docs\plan.md" "PLAN PROPIO"
  Add-Text "$Norms\naming.md" "CAMBIO 1"; Invoke-Install $ForceOptions | Out-Null
  Add-Text "$Norms\naming.md" "CAMBIO 2"; Invoke-Install $ForceOptions | Out-Null
  Test-That "-Force conserva stack.md" (Test-Text "$Norms\stack.md" "STACK PROPIO")
  Test-That "-Force conserva plan.md" (Test-Text "$Project\docs\plan.md" "PLAN PROPIO")
  Test-That "-Force deja respaldo" (Test-Text "$Norms\naming.md.bak" "CAMBIO 1")
  Test-That "un respaldo no pisa a otro" (Test-Text "$Norms\naming.md.bak.1" "CAMBIO 2")

  $Project = New-Project "actualizado"; $Norms = "$Project\docs\standards"; $Manifest = "$Norms\.kit-manifest"
  Invoke-Install @{ Target = $Project; Tools = "claude,agents"; Apply = $true } | Out-Null
  Add-Text "$Norms\stack.md" "STACK PROPIO"
  Add-Text "$Norms\naming.md" "CAMBIO PROPIO"    # cambia también en el kit
  Add-Text "$Norms\testing.md" "CAMBIO PROPIO"   # no cambia en el kit
  Remove-Item "$Norms\responsive.md"             # lo quitó el proyecto
  $BackendText = [System.IO.File]::ReadAllText("$Norms\backend.md") -replace "`r", ""
  [System.IO.File]::WriteAllText("$Norms\backend.md", ($BackendText -replace "`n", "`r`n"))
  [System.IO.File]::WriteAllText("$Kit\VERSION", "9.9.9`n")
  foreach ($Norm in "naming", "flows", "backend", "stack") { Add-Text "$Kit\standards\$Norm.md" "NOVEDAD DEL KIT" }
  Add-Text "$Kit\standards\norma_nueva.md" "norma nueva"
  Remove-Item "$Kit\standards\design-system.md"
  $ManifestBefore = [System.IO.File]::ReadAllText($Manifest)
  Invoke-Install @{ Target = $Project; Update = $true } | Out-Null
  Test-That "-Update en simulación no escribe" ([System.IO.File]::ReadAllText($Manifest) -ceq $ManifestBefore)
  Test-That "-Update en simulación no toca archivos" (-not (Test-Text "$Norms\flows.md" "NOVEDAD DEL KIT"))
  $Output = Invoke-Install @{ Target = $Project; Update = $true; Apply = $true }
  Test-That "-Update avisa que cambió la plantilla de stack.md" $Output.Contains("standards\stack.md cambió en el kit")
  Test-That "-Update avisa lo que ya no está en el kit" $Output.Contains("ya no está en el kit: docs/standards/design-system.md")
  Test-That "-Update no borra lo que ya no está en el kit" (Test-Path "$Norms\design-system.md")
  Test-That "-Update resume lo que hizo" $Output.Contains("2 actualizados · 1 nuevos · 1 para combinar")
  Test-That "-Update actualiza lo que no se modificó" (Test-Text "$Norms\flows.md" "NOVEDAD DEL KIT")
  Test-That "un cambio de fin de línea no cuenta como modificación" (Test-Text "$Norms\backend.md" "NOVEDAD DEL KIT")
  Test-That "-Update agrega las normas nuevas" (Test-Path "$Norms\norma_nueva.md")
  Test-That "-Update conserva stack.md" (Test-Text "$Norms\stack.md" "STACK PROPIO")
  Test-That "-Update conserva lo modificado" (Test-Text "$Norms\naming.md" "CAMBIO PROPIO")
  Test-That "-Update deja la versión del kit en .new" (Test-Text "$Norms\naming.md.new" "NOVEDAD DEL KIT")
  Test-That "sin .new si el kit no cambió el archivo" (-not (Test-Path "$Norms\testing.md.new"))
  Test-That "-Update no repone lo que quitó el proyecto" (-not (Test-Path "$Norms\responsive.md"))
  Test-That "-Update no suma herramientas" (-not (Test-Path "$Project\.cursor"))
  Test-That "-Update registra la versión" (Test-Text $Manifest "version=9.9.9")
  Remove-Item "$Norms\naming.md.new"; Invoke-Install @{ Target = $Project; Update = $true; Apply = $true } | Out-Null
  Test-That "un conflicto ya resuelto no se repite" (-not (Test-Path "$Norms\naming.md.new"))

  Copy-Kit
  $Project = New-Project "anterior"; $Norms = "$Project\docs\standards"; $Manifest = "$Norms\.kit-manifest"
  Invoke-Install @{ Target = $Project; Tools = "claude,copilot"; Skills = "std-milestone"; Apply = $true } | Out-Null
  Remove-Item $Manifest
  [System.IO.File]::WriteAllText("$Norms\naming.md", "norma vieja`n")
  Add-Text "$Kit\scripts\lib\known_hashes.txt" (Get-FileHash "$Norms\naming.md").Hash.ToLower()
  Add-Text "$Norms\testing.md" "CAMBIO PROPIO"
  Invoke-Install @{ Target = $Project; Update = $true; Apply = $true } | Out-Null
  Test-That "sin manifiesto: detecta las herramientas" (Test-Text $Manifest "tools=claude,copilot")
  Test-That "sin manifiesto: detecta las skills" (Test-Text $Manifest "skills=std-milestone")
  Test-That "sin manifiesto: actualiza un archivo publicado" (-not (Test-Text "$Norms\naming.md" "norma vieja"))
  Test-That "sin manifiesto: lo modificado no se toca" (Test-Text "$Norms\testing.md" "CAMBIO PROPIO")
  Test-That "sin manifiesto: deja el .new de lo modificado" (Test-Path "$Norms\testing.md.new")

  $Project = New-Project "existente"
  [System.IO.File]::WriteAllText("$Project\CLAUDE.md", "CLAUDE PROPIO`n")
  Invoke-Install @{ Target = $Project; Tools = "claude"; Adopt = $true; Apply = $true } | Out-Null
  Test-That "-Adopt deja el informe" (Test-Path "$Project\docs\adoption_report.md")
  Test-That "-Adopt no pisa lo existente" (Test-Text "$Project\CLAUDE.md" "CLAUDE PROPIO")

  $Project = New-Project "controles"; $Workflow = "$Project\.github\workflows\checks.yml"
  Invoke-Install @{ Target = $Project; Tools = "claude"; Stack = "nextjs-fastapi-postgres"; Apply = $true } | Out-Null
  Test-That "sin -Ci no copia los controles" (-not (Test-Path "$Project\.githooks"))
  Invoke-Install @{ Target = $Project; Tools = "none"; Ci = $true; Apply = $true } | Out-Null
  Test-That "-Ci copia el pre-commit" (Test-Path "$Project\.githooks\pre-commit")
  Test-That "-Ci usa la plantilla del perfil ya instalado" (Test-Text $Workflow "working-directory: backend")
  Add-Text $Workflow "# PROPIO"; Add-Text "$Project\.githooks\exceptions.txt" "# PROPIO"
  Add-Text "$Kit\templates\githooks\check_files.sh" "# NOVEDAD DEL KIT"
  Invoke-Install @{ Target = $Project; Update = $true; Apply = $true } | Out-Null
  Test-That "-Update actualiza los scripts de los controles" (Test-Text "$Project\.githooks\check_files.sh" "NOVEDAD DEL KIT")
  Invoke-Install @{ Target = $Project; Tools = "none"; Ci = $true; Force = $true; Apply = $true } | Out-Null
  Test-That "ni -Force toca checks.yml" (Test-Text $Workflow "# PROPIO")
  Test-That "ni -Force toca las excepciones" (Test-Text "$Project\.githooks\exceptions.txt" "# PROPIO")
  Test-That "rechaza -Update con -Ci" (Test-Rejected @{ Target = $Project; Update = $true; Ci = $true })

  Copy-Kit
  $Project = New-Project "areas"; $Norms = "$Project\docs\standards"; $Manifest = "$Norms\.kit-manifest"
  Invoke-Install @{ Target = $Project; Tools = "claude,cursor,copilot"; Areas = "backend,database"; Apply = $true } | Out-Null
  Test-That "-Areas instala la norma del área elegida" (Test-Path "$Norms\backend.md")
  Test-That "-Areas instala siempre lo común" (Test-Path "$Norms\security.md")
  Test-That "-Areas no instala normas de otras áreas" (-not (Test-Path "$Norms\frontend.md"))
  Test-That "-Areas no instala la norma de contenedores si no se eligió" (-not (Test-Path "$Norms\containers.md"))
  Test-That "-Areas no instala skills de otras áreas" (-not (Test-Path "$Norms\skills\std-frontend-component"))
  Test-That "-Areas no deja puentes de skills de otras áreas" (-not (Test-Path "$Project\.claude\skills\std-responsive"))
  Test-That "-Areas filtra las reglas de Cursor" (-not (Test-Path "$Project\.cursor\rules\std-frontend.mdc"))
  Test-That "-Areas filtra las instrucciones de Copilot" (-not (Test-Path "$Project\.github\instructions\frontend.instructions.md"))
  Test-That "el manifiesto guarda las áreas" (Test-Text $Manifest "areas=backend,database")
  Set-Content "$Kit\VERSION" "9.9.9"; Set-Content "$Kit\standards\norma_nueva.md" "norma nueva"
  Invoke-Install @{ Target = $Project; Update = $true; Apply = $true } | Out-Null
  Test-That "-Update respeta las áreas" (-not (Test-Path "$Norms\frontend.md"))
  Test-That "-Update agrega lo común nuevo" (Test-Path "$Norms\norma_nueva.md")
  Test-That "-Update conserva las áreas en el manifiesto" (Test-Text $Manifest "areas=backend,database")
  Invoke-Install @{ Target = $Project; Tools = "none"; Areas = "frontend"; Apply = $true } | Out-Null
  Test-That "sumar un área instala sus normas" (Test-Path "$Norms\frontend.md")
  Test-That "sumar un área conserva las anteriores" (Test-Text $Manifest "areas=backend,database,frontend")
  Test-That "rechaza un área que no existe" (Test-Rejected @{ Target = $Project; Areas = "mobile"; Apply = $true })
  Test-That "rechaza -Update con -Areas" (Test-Rejected @{ Target = $Project; Update = $true; Areas = "backend" })

  Copy-Kit
  $Project = New-Project "plantillas nuevas"; $Norms = "$Project\docs\standards"; $Manifest = "$Norms\.kit-manifest"
  Invoke-Install @{ Target = $Project; Tools = "none"; Apply = $true } | Out-Null
  Test-That "crea las reglas propias del proyecto" (Test-Path "$Norms\project-rules.md")
  Add-Text "$Norms\project-rules.md" "REGLA PROPIA"
  Invoke-Install @{ Target = $Project; Tools = "none"; Force = $true; Apply = $true } | Out-Null
  Test-That "ni -Force toca las reglas propias" (Test-Text "$Norms\project-rules.md" "REGLA PROPIA")
  $OldManifest = [System.IO.File]::ReadAllText($Manifest) -replace '(?m)^version=.*$', 'version=1.7.0'
  [System.IO.File]::WriteAllText($Manifest, $OldManifest)
  Remove-Item "$Project\docs\decisions" -Recurse; Remove-Item "$Project\docs\runbook.md"
  $UpdateOutput = Invoke-Install @{ Target = $Project; Update = $true; Apply = $true }
  Test-That "-Update crea las plantillas que entraron después de la versión instalada" (Test-Path "$Project\docs\decisions\README.md")
  Test-That "-Update no repone una plantilla anterior que se borró" (-not (Test-Path "$Project\docs\runbook.md"))
  Test-That "-Update muestra lo que pide cada versión nueva" ($UpdateOutput.Contains("Lo que pide cada versión nueva"))
  Test-That "-Update no repite las notas de la versión instalada" (-not $UpdateOutput.Contains("· 1.7.0:"))

  if (Get-Command sh -ErrorAction SilentlyContinue) {
    $ShellProject = New-Project "con-sh"; $PowerShellProject = New-Project "con-ps"
    $ManifestName = "docs\standards\.kit-manifest"
    & sh "$Kit/scripts/install.sh".Replace("\", "/") --target $ShellProject.Replace("\", "/") --stack nextjs-fastapi-postgres --ci --apply | Out-Null
    Invoke-Install @{ Target = $PowerShellProject; Stack = "nextjs-fastapi-postgres"; Ci = $true; Apply = $true } | Out-Null
    Test-That "sh y PowerShell escriben el mismo manifiesto" ([System.IO.File]::ReadAllText("$ShellProject\$ManifestName") -ceq [System.IO.File]::ReadAllText("$PowerShellProject\$ManifestName"))
  } else { Write-Host "--    sin sh en este equipo: no se compara el manifiesto" }
} finally {
  Remove-Item $WorkDir -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host ""
Write-Host "$($Results.Passed) bien, $($Results.Failed) con fallas"
if ($Results.Failed -gt 0) { exit 1 }
