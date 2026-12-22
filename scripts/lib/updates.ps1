# Actualización (-Update): plantillas nuevas de docs\, notas del CHANGELOG y resumen final. Lo carga scripts\install.ps1.
$MergeList = New-Object System.Collections.Generic.List[string]  # archivos que quedaron con su .new en esta corrida

function Test-VersionNumber([string]$VersionText) { return $VersionText -match '^\d+\.\d+\.\d+$' }

function Test-TemplateNewSinceInstall([string]$TemplateName) {  # ¿entró después de la versión instalada?
  if (-not (Test-VersionNumber $Previous.Version)) { return $false }
  $WantedName = $TemplateName -replace '\\', '/'
  foreach ($SinceLine in [System.IO.File]::ReadAllLines((Join-Path $KitDir "templates\docs\since.txt"))) {
    if ($SinceLine -match '^\s*#') { continue }
    $SinceFields = -split $SinceLine
    if ($SinceFields.Count -ge 2 -and $SinceFields[0] -eq $WantedName) { return ([version]$SinceFields[1] -gt [version]$Previous.Version) }
  }
  return $false
}

function Write-UpdateNotes {  # "Para actualizar un proyecto" de cada versión del CHANGELOG posterior a la instalada
  $ChangelogFile = Join-Path $KitDir "CHANGELOG.md"
  if (-not (Test-VersionNumber $Previous.Version) -or -not (Test-Path $ChangelogFile)) { return }
  $UpdateNotes = @(); $ChangelogVersion = ""
  foreach ($ChangelogLine in [System.IO.File]::ReadAllLines($ChangelogFile)) {
    if ($ChangelogLine -match '^## (\d+\.\d+\.\d+)') { $ChangelogVersion = $Matches[1]; continue }
    if ($ChangelogVersion -eq "" -or [version]$ChangelogVersion -le [version]$Previous.Version) { continue }
    if ($ChangelogLine -match '^\*\*Para actualizar un proyecto:\*\* *(.*)$') { $UpdateNotes += "  · ${ChangelogVersion}: $($Matches[1])" }
  }
  if ($UpdateNotes.Count -eq 0) { return }
  Write-Output "Lo que pide cada versión nueva (CHANGELOG del kit):"
  $UpdateNotes | ForEach-Object { Write-Output $_ }
}

function Write-UpdateSummary {
  Write-Output "Resumen: $($Counts.Updated) actualizados · $($Counts.Added) nuevos · $($Counts.ToMerge) para combinar a mano."
  if ($MergeList.Count -gt 0) {
    Write-Output "Para combinar a mano: pasá a tu archivo lo que te sirva de cada .new y después borrá el .new."
    $MergeList | ForEach-Object { Write-Output "  · $_" }
  }
  Write-UpdateNotes
  Write-Output "Siguiente paso: revisá con 'git diff' en el proyecto y commiteá, incluido docs/standards/.kit-manifest."
}
