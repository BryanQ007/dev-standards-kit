# Copia de archivos del kit al proyecto. Lo carga scripts\install.ps1; no se corre solo.

$Counts = @{ Updated = 0; Added = 0; ToMerge = 0 }

# Primer nombre de respaldo libre: .bak, .bak.1, .bak.2... Así un respaldo nunca pisa a otro.
function Get-NextBackupPath([string]$OriginalFile) {
  $BackupPath = "$OriginalFile.bak"
  $BackupNumber = 0
  while (Test-Path $BackupPath) { $BackupNumber++; $BackupPath = "$OriginalFile.bak.$BackupNumber" }
  return $BackupPath
}

function Write-KitFile([string]$SourceFile, [string]$DestinationFile, [string]$SimulatedVerb, [string]$DoneVerb) {
  if (-not $Apply) { Write-Output "  + ${SimulatedVerb}: $DestinationFile"; return }
  New-Item -ItemType Directory -Force -Path (Split-Path $DestinationFile -Parent) | Out-Null
  Copy-Item $SourceFile $DestinationFile -Force
  Write-Output "  + ${DoneVerb}: $DestinationFile"
}

# Para los archivos que completa el proyecto: se crean si faltan y después no se tocan, ni con -Force.
function Copy-ProjectFile([string]$RelativeSource, [string]$DestinationFile) {
  if (Test-Path $DestinationFile) { Write-Output "  = lo completa el proyecto, no se toca: $DestinationFile"; return }
  Write-KitFile (Join-Path $KitDir $RelativeSource) $DestinationFile "crearía" "creado"
}

function Copy-KitFile([string]$RelativeSource, [string]$DestinationFile) {  # ruta en el kit, o absoluta si es un archivo generado
  $SourceFile = $RelativeSource
  if (-not [System.IO.Path]::IsPathRooted($RelativeSource)) { $SourceFile = Join-Path $KitDir $RelativeSource }
  if (-not (Test-Path $SourceFile -PathType Leaf)) { Write-Warning "falta en el kit: $RelativeSource"; return }
  $SourceHash = Get-NormalizedHash $SourceFile
  $RelativePath = $DestinationFile
  if ($TargetDir) { $RelativePath = $DestinationFile.Substring($TargetDir.TrimEnd("\", "/").Length + 1) -replace "\\", "/" }
  $InstalledHash = $OldEntries[$RelativePath]

  if (-not (Test-Path $DestinationFile)) {
    if ($Update -and $InstalledHash) {
      Write-Output "  = lo quitó el proyecto, no se repone: $DestinationFile"
      $NewEntries[$RelativePath] = $InstalledHash; return
    }
    $Counts.Added++
    Write-KitFile $SourceFile $DestinationFile "copiaría" "copiado"
    $NewEntries[$RelativePath] = $SourceHash; return
  }

  $DestinationHash = Get-NormalizedHash $DestinationFile
  if ($DestinationHash -eq $SourceHash) {
    Write-Output "  = sin cambios: $DestinationFile"
    $NewEntries[$RelativePath] = $SourceHash; return
  }
  # Sin huella guardada (instalación anterior a la 1.4.0): vale la de una versión publicada.
  if (-not $InstalledHash -and $KnownHashes -contains $DestinationHash) { $InstalledHash = $DestinationHash }

  if ($Update) {
    $NewEntries[$RelativePath] = $SourceHash
    if ($DestinationHash -eq $InstalledHash) {
      $Counts.Updated++
      Write-KitFile $SourceFile $DestinationFile "actualizaría" "actualizado"
    } elseif ($InstalledHash -eq $SourceHash) {
      Write-Output "  = lo modificó el proyecto y el kit no lo cambió: $DestinationFile"
    } else {
      $Counts.ToMerge++
      $MergeList.Add("$RelativePath.new")
      Write-Output "  ! lo modificó el proyecto, no se toca: $DestinationFile"
      Write-KitFile $SourceFile "$DestinationFile.new" "dejaría la versión del kit al lado" "versión del kit, para combinar"
    }
  } elseif ($Force) {
    if ($Apply) {
      $BackupFile = Get-NextBackupPath $DestinationFile
      Copy-Item $DestinationFile $BackupFile
      Write-Output "  ~ respaldo: $BackupFile"
    }
    Write-KitFile $SourceFile $DestinationFile "reemplazaría (con respaldo)" "copiado"
    $NewEntries[$RelativePath] = $SourceHash
  } else {
    Write-Output "  = ya existe, no se toca: $DestinationFile (combinalo a mano; si es de una versión anterior del kit, usá -Update)"
    $NewEntries[$RelativePath] = if ($InstalledHash) { $InstalledHash } else { $SourceHash }
  }
}

function Copy-KitFolder([string]$RelativeFolder, [string]$DestinationFolder) {
  Get-ChildItem -Path (Join-Path $KitDir $RelativeFolder) -File | ForEach-Object {
    if (-not (Test-KitPathSelected "$RelativeFolder/$($_.Name)")) { return }
    Copy-KitFile (Join-Path $RelativeFolder $_.Name) (Join-Path $DestinationFolder $_.Name)
  }
}

function Copy-StackInto([string]$StandardsFolder) {  # stack.md lo completa el proyecto: solo se reemplaza con -Stack y -Force
  $StackFile = Join-Path $StandardsFolder "stack.md"
  $StackSource = if ($Stack -ne "") { "profiles\$Stack.md" } else { "standards\stack.md" }
  if ($Stack -ne "" -and -not $Update) { Copy-KitFile $StackSource $StackFile; return }
  $StackHash = Get-NormalizedHash (Join-Path $KitDir $StackSource)
  $InstalledStackHash = $OldEntries["docs/standards/stack.md"]
  Copy-ProjectFile $StackSource $StackFile
  if ($InstalledStackHash -and -not $Update) { $StackHash = $InstalledStackHash }
  if ($InstalledStackHash -and $InstalledStackHash -ne $StackHash) {
    Write-Output "  ! $StackSource cambió en el kit: compará y sumá a mano lo nuevo a tu stack.md"
  }
  $NewEntries["docs/standards/stack.md"] = $StackHash
}

function Copy-StandardsInto([string]$StandardsFolder) {
  Get-ChildItem -Path (Join-Path $KitDir "standards") -File | ForEach-Object {
    if (-not (Test-KitPathSelected "standards/$($_.Name)")) { return }
    if ($_.Name -eq "stack.md") { Copy-StackInto $StandardsFolder }
    else { Copy-KitFile (Join-Path "standards" $_.Name) (Join-Path $StandardsFolder $_.Name) }
  }
}

function Copy-SkillsInto([string]$SkillsFolder) {
  Get-ChildItem -Path (Join-Path $KitDir "skills") -Directory | ForEach-Object {
    if (-not (($SelectedSkills -contains "all") -or ($SelectedSkills -contains $_.Name))) { return }
    if (-not (Test-KitPathSelected "skills/$($_.Name)")) { return }
    Copy-KitFile "skills\$($_.Name)\SKILL.md" (Join-Path $SkillsFolder "$($_.Name)\SKILL.md")
  }
}

# Claude Code busca las skills en .claude\skills\. Ahí va solo un puente (encabezado + una línea) a la copia
# real de docs\standards\skills\: una sola fuente, sin dos versiones que se separen.
function Get-SkillBridgeText([string]$SkillName) {  # mismo texto que write_skill_bridge de files.sh
  $SkillLines = [System.IO.File]::ReadAllLines((Join-Path $KitDir "skills\$SkillName\SKILL.md"), [System.Text.Encoding]::UTF8)
  $HeaderEnd = 1
  while ($SkillLines[$HeaderEnd] -ne "---") { $HeaderEnd++ }
  $BridgeLines = @($SkillLines[0..$HeaderEnd]) + @("",
    ('Puente de Claude Code: el procedimiento completo está en `docs/standards/skills/{0}/SKILL.md`. Leelo y seguilo entero antes de empezar.' -f $SkillName),
    "No se edita acá: lo genera el instalador del kit a partir de esa skill.")
  return ($BridgeLines -join "`n") + "`n"
}

function Copy-SkillBridgesInto([string]$SkillsFolder) {
  $BridgeDir = Join-Path ([System.IO.Path]::GetTempPath()) ("kit-bridges-" + [guid]::NewGuid())
  try {
    Get-ChildItem -Path (Join-Path $KitDir "skills") -Directory | ForEach-Object {
      if (-not (($SelectedSkills -contains "all") -or ($SelectedSkills -contains $_.Name))) { return }
      if (-not (Test-KitPathSelected "skills/$($_.Name)")) { return }
      $BridgeFile = Join-Path $BridgeDir "$($_.Name)\SKILL.md"
      New-Item -ItemType Directory -Force -Path (Split-Path $BridgeFile -Parent) | Out-Null
      [System.IO.File]::WriteAllText($BridgeFile, (Get-SkillBridgeText $_.Name), (New-Object System.Text.UTF8Encoding($false)))
      Copy-KitFile $BridgeFile (Join-Path $SkillsFolder "$($_.Name)\SKILL.md")
    }
  } finally { Remove-Item -Recurse -Force $BridgeDir -ErrorAction SilentlyContinue }
}

function Copy-ProjectDocs {  # base de la documentación: se crea si falta; -Update crea solo las plantillas nuevas (since.txt)
  $TemplatesDir = Join-Path $KitDir "templates\docs"
  Get-ChildItem -Path $TemplatesDir -Filter "*.md" -File -Recurse | ForEach-Object {
    $TemplateName = $_.FullName.Substring($TemplatesDir.Length + 1)  # con subcarpeta, p. ej. decisions\README.md
    $ProjectDocument = Join-Path $TargetDir "docs\$TemplateName"
    if (-not $Update) { Copy-ProjectFile "templates\docs\$TemplateName" $ProjectDocument }
    elseif (-not (Test-Path $ProjectDocument)) {
      if (Test-TemplateNewSinceInstall $TemplateName) { Copy-ProjectFile "templates\docs\$TemplateName" $ProjectDocument }
      else { Write-Output "  · falta docs\${TemplateName}: hay una plantilla en templates\docs\ del kit" }
    }
  }
}

function Copy-AutomaticChecks {  # pre-commit y GitHub Actions: se copian, no se activan. -Update solo toca los scripts
  Write-Output "Controles automáticos -> .githooks\ y .github\workflows\checks.yml"
  foreach ($HookFile in ".gitattributes", "pre-commit", "check_files.sh") {
    Copy-KitFile "templates\githooks\$HookFile" (Join-Path $TargetDir ".githooks\$HookFile")
  }
  if ($Update) { return }
  Copy-ProjectFile "templates\githooks\exceptions.txt" (Join-Path $TargetDir ".githooks\exceptions.txt")
  $StackName = if ($Stack -ne "") { $Stack } else { $Previous.Stack }
  $CiTemplate = "templates\ci\$StackName.yml"
  if (-not (Test-Path (Join-Path $KitDir $CiTemplate))) { $CiTemplate = "templates\ci\generic.yml" }
  Copy-ProjectFile $CiTemplate (Join-Path $TargetDir ".github\workflows\checks.yml")
  Write-Output @"
Para activar los controles, en el proyecto:
  1. Probalos (en Git Bash):    sh .githooks/check_files.sh
     Lo heredado que no se corrige ahora se anota, con su motivo, en .githooks\exceptions.txt.
  2. Hacé ejecutable el hook:   git add --chmod=+x .githooks/pre-commit
  3. Activalo (cada persona, una vez por clon):   git config core.hooksPath .githooks
  4. Ajustá .github\workflows\checks.yml a tus carpetas y comandos: corre al subirlo a GitHub.
"@
}
