#!/usr/bin/env sh
# Tests de scripts/install.sh. Uso: sh tests/install_test.sh
# Trabaja en una carpeta temporal con una copia del kit, que se borra al terminar. Sin red ni dependencias.
set -u

REPO_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
WORK_DIR=$(mktemp -d)
trap 'rm -rf "$WORK_DIR"' EXIT
KIT="$WORK_DIR/kit"
PASSED=0
FAILED=0

check() {  # check "descripción" comando…
  check_name="$1"; shift
  if "$@" >/dev/null 2>&1; then PASSED=$((PASSED + 1)); echo "ok    $check_name"
  else FAILED=$((FAILED + 1)); echo "FALLA $check_name"; fi
}
not() { ! "$@"; }
has_text() { grep -qF -- "$2" "$1"; }
output_has() { has_text "$WORK_DIR/output" "$1"; }
is_empty_dir() { [ -z "$(ls -A "$1")" ]; }
run_install() { sh "$KIT/scripts/install.sh" "$@" > "$WORK_DIR/output" 2>&1; }
copy_kit() {  # copia limpia del kit, para simular versiones nuevas sin tocar el repo
  rm -rf "$KIT"; mkdir "$KIT"
  for kit_item in VERSION CHANGELOG.md rules standards skills profiles templates scripts; do cp -R "$REPO_DIR/$kit_item" "$KIT/"; done
}
new_project() { PROJECT="$WORK_DIR/$1"; mkdir "$PROJECT"; NORMS="$PROJECT/docs/standards"; MANIFEST="$NORMS/.kit-manifest"; }

copy_kit
new_project "proyecto simulado"
run_install --target "$PROJECT" --tools claude
check "la simulación no escribe nada" is_empty_dir "$PROJECT"

new_project "proyecto nuevo"
check "instala en una ruta con espacios" run_install --target "$PROJECT" --tools claude --apply
check "copia las normas" test -f "$NORMS/naming.md"
check "copia las skills de Claude Code" test -f "$PROJECT/.claude/skills/std-milestone/SKILL.md"
check "la skill de Claude Code es un puente a docs/standards/skills" has_text "$PROJECT/.claude/skills/std-milestone/SKILL.md" "docs/standards/skills/std-milestone/SKILL.md"
check "el puente lleva la misma descripción que la skill" test "$(grep '^description:' "$PROJECT/.claude/skills/std-milestone/SKILL.md")" = "$(grep '^description:' "$REPO_DIR/skills/std-milestone/SKILL.md")"
check "el puente no copia el procedimiento" not has_text "$PROJECT/.claude/skills/std-milestone/SKILL.md" "## Al cerrar"
check "no instala herramientas que no se pidieron" not test -e "$PROJECT/.cursor"
for document in context business_rules plan changelog current_stage runbook decisions/README decisions/0000-plantilla; do
  check "crea docs/$document.md" test -f "$PROJECT/docs/$document.md"
done
check "el manifiesto guarda las herramientas" has_text "$MANIFEST" "tools=claude"
cp "$MANIFEST" "$WORK_DIR/manifest_before"
run_install --target "$PROJECT" --tools claude --apply
check "repetir la instalación no cambia el manifiesto" cmp "$MANIFEST" "$WORK_DIR/manifest_before"
run_install --target "$PROJECT" --tools cursor --apply
check "sumar una herramienta conserva la anterior" has_text "$MANIFEST" "tools=claude,cursor"
check "sumar una herramienta conserva sus archivos en el manifiesto" has_text "$MANIFEST" "  CLAUDE.md"

new_project invalidas
check "rechaza una herramienta que no existe" not run_install --target "$PROJECT" --tools claud --apply
check "rechaza --tools vacío" not run_install --target "$PROJECT" --tools "" --apply
check "rechaza una opción sin valor" not run_install --target
check "rechaza --update con --tools" not run_install --target "$PROJECT" --update --tools claude --apply
check "rechaza --update sin el kit instalado" not run_install --target "$PROJECT" --update --apply
check "los rechazos no escriben nada" is_empty_dir "$PROJECT"

new_project forzado
run_install --target "$PROJECT" --tools none --apply
echo "STACK PROPIO" >> "$NORMS/stack.md"; echo "PLAN PROPIO" >> "$PROJECT/docs/plan.md"
echo "CAMBIO 1" >> "$NORMS/naming.md"; run_install --target "$PROJECT" --tools none --force --apply
echo "CAMBIO 2" >> "$NORMS/naming.md"; run_install --target "$PROJECT" --tools none --force --apply
check "--force conserva stack.md" has_text "$NORMS/stack.md" "STACK PROPIO"
check "--force conserva plan.md" has_text "$PROJECT/docs/plan.md" "PLAN PROPIO"
check "--force deja respaldo" has_text "$NORMS/naming.md.bak" "CAMBIO 1"
check "un respaldo no pisa a otro" has_text "$NORMS/naming.md.bak.1" "CAMBIO 2"

new_project actualizado
run_install --target "$PROJECT" --tools claude,agents --apply
echo "STACK PROPIO" >> "$NORMS/stack.md"
echo "CAMBIO PROPIO" >> "$NORMS/naming.md"     # cambia también en el kit
echo "CAMBIO PROPIO" >> "$NORMS/testing.md"    # no cambia en el kit
rm "$NORMS/responsive.md"                       # lo quitó el proyecto
awk '{ printf "%s\r\n", $0 }' "$NORMS/backend.md" > "$WORK_DIR/crlf" && cp "$WORK_DIR/crlf" "$NORMS/backend.md"
echo "9.9.9" > "$KIT/VERSION"
for norm in naming flows backend stack; do echo "NOVEDAD DEL KIT" >> "$KIT/standards/$norm.md"; done
echo "norma nueva" > "$KIT/standards/norma_nueva.md"
rm "$KIT/standards/design-system.md"
cp "$MANIFEST" "$WORK_DIR/manifest_before"
run_install --target "$PROJECT" --update
check "--update en simulación no escribe" cmp "$MANIFEST" "$WORK_DIR/manifest_before"
check "--update en simulación no toca archivos" not has_text "$NORMS/flows.md" "NOVEDAD DEL KIT"
check "--update termina bien" run_install --target "$PROJECT" --update --apply
check "--update avisa que cambió la plantilla de stack.md" output_has "standards/stack.md cambió en el kit"
check "--update avisa lo que ya no está en el kit" output_has "ya no está en el kit: docs/standards/design-system.md"
check "--update no borra lo que ya no está en el kit" test -f "$NORMS/design-system.md"
check "--update resume lo que hizo" output_has "2 actualizados · 1 nuevos · 1 para combinar"
check "--update actualiza lo que no se modificó" has_text "$NORMS/flows.md" "NOVEDAD DEL KIT"
check "un cambio de fin de línea no cuenta como modificación" has_text "$NORMS/backend.md" "NOVEDAD DEL KIT"
check "--update agrega las normas nuevas" test -f "$NORMS/norma_nueva.md"
check "--update conserva stack.md" has_text "$NORMS/stack.md" "STACK PROPIO"
check "--update conserva lo modificado" has_text "$NORMS/naming.md" "CAMBIO PROPIO"
check "--update no mezcla lo modificado" not has_text "$NORMS/naming.md" "NOVEDAD DEL KIT"
check "--update deja la versión del kit en .new" has_text "$NORMS/naming.md.new" "NOVEDAD DEL KIT"
check "sin .new si el kit no cambió el archivo" not test -e "$NORMS/testing.md.new"
check "--update no repone lo que quitó el proyecto" not test -e "$NORMS/responsive.md"
check "--update no suma herramientas" not test -e "$PROJECT/.cursor"
check "--update registra la versión" has_text "$MANIFEST" "version=9.9.9"
rm "$NORMS/naming.md.new"; run_install --target "$PROJECT" --update --apply
check "un conflicto ya resuelto no se repite" not test -e "$NORMS/naming.md.new"

copy_kit
new_project anterior
run_install --target "$PROJECT" --tools claude,copilot --skills std-milestone --apply
rm "$MANIFEST"
# Archivo "de una versión publicada": su huella figura en known_hashes.txt.
echo "norma vieja" > "$NORMS/naming.md"
(. "$KIT/scripts/lib/manifest.sh"; hash_file "$NORMS/naming.md") >> "$KIT/scripts/lib/known_hashes.txt"
echo "CAMBIO PROPIO" >> "$NORMS/testing.md"
run_install --target "$PROJECT" --update --apply
check "sin manifiesto: detecta las herramientas" has_text "$MANIFEST" "tools=claude,copilot"
check "sin manifiesto: detecta las skills" has_text "$MANIFEST" "skills=std-milestone"
check "sin manifiesto: actualiza un archivo publicado" not has_text "$NORMS/naming.md" "norma vieja"
check "sin manifiesto: lo modificado no se toca" has_text "$NORMS/testing.md" "CAMBIO PROPIO"
check "sin manifiesto: deja el .new de lo modificado" test -f "$NORMS/testing.md.new"

new_project existente
echo "CLAUDE PROPIO" > "$PROJECT/CLAUDE.md"
run_install --target "$PROJECT" --tools claude --adopt --apply
check "--adopt deja el informe" test -f "$PROJECT/docs/adoption_report.md"
check "--adopt no pisa lo existente" has_text "$PROJECT/CLAUDE.md" "CLAUDE PROPIO"

new_project personales
HOME="$WORK_DIR/home" run_install --target "$PROJECT" --tools claude --personal-skills --apply
check "las skills personales van a la carpeta personal" test -f "$WORK_DIR/home/.claude/skills/std-milestone/SKILL.md"
check "las skills personales no van al manifiesto" not has_text "$MANIFEST" ".claude/skills"
run_install --target "$PROJECT" --update --apply
check "--update no copia al proyecto las skills personales" not test -e "$PROJECT/.claude/skills"

new_project controles
run_install --target "$PROJECT" --tools claude --stack nextjs-fastapi-postgres --apply
check "sin --ci no copia los controles" not test -e "$PROJECT/.githooks"
run_install --target "$PROJECT" --tools none --ci --apply
check "--ci copia el pre-commit" test -f "$PROJECT/.githooks/pre-commit"
check "--ci usa la plantilla del perfil ya instalado" has_text "$PROJECT/.github/workflows/checks.yml" "working-directory: backend"
check "--ci conserva las herramientas" has_text "$MANIFEST" "tools=claude"
echo "# PROPIO" >> "$PROJECT/.github/workflows/checks.yml"; echo "# PROPIO" >> "$PROJECT/.githooks/exceptions.txt"
echo "# NOVEDAD DEL KIT" >> "$KIT/templates/githooks/check_files.sh"
run_install --target "$PROJECT" --update --apply
check "--update actualiza los scripts de los controles" has_text "$PROJECT/.githooks/check_files.sh" "NOVEDAD DEL KIT"
run_install --target "$PROJECT" --tools none --ci --force --apply
check "ni --force toca checks.yml" has_text "$PROJECT/.github/workflows/checks.yml" "# PROPIO"
check "ni --force toca las excepciones" has_text "$PROJECT/.githooks/exceptions.txt" "# PROPIO"
check "rechaza --update con --ci" not run_install --target "$PROJECT" --update --ci
new_project "controles sin perfil"
run_install --target "$PROJECT" --tools none --ci --apply
check "--ci sin perfil usa la plantilla genérica" has_text "$PROJECT/.github/workflows/checks.yml" "cualquier stack"
run_install --target "$PROJECT" --update --apply
check "--update no pisa ni duplica los controles" not test -e "$PROJECT/.githooks/check_files.sh.new"
copy_kit

new_project areas
run_install --target "$PROJECT" --tools claude,cursor,copilot --areas backend,database --apply
check "--areas instala la norma del área elegida" test -f "$NORMS/backend.md"
check "--areas instala siempre lo común" test -f "$NORMS/security.md"
check "--areas no instala normas de otras áreas" not test -e "$NORMS/frontend.md"
check "--areas no instala la norma de contenedores si no se eligió" not test -e "$NORMS/containers.md"
check "--areas no instala skills de otras áreas" not test -e "$NORMS/skills/std-frontend-component"
check "--areas no deja puentes de skills de otras áreas" not test -e "$PROJECT/.claude/skills/std-responsive"
check "--areas filtra las reglas de Cursor" not test -e "$PROJECT/.cursor/rules/std-frontend.mdc"
check "--areas filtra las instrucciones de Copilot" not test -e "$PROJECT/.github/instructions/frontend.instructions.md"
check "el manifiesto guarda las áreas" has_text "$MANIFEST" "areas=backend,database"
echo "9.9.9" > "$KIT/VERSION"; echo "norma nueva" > "$KIT/standards/norma_nueva.md"
run_install --target "$PROJECT" --update --apply
check "--update respeta las áreas" not test -e "$NORMS/frontend.md"
check "--update agrega lo común nuevo" test -f "$NORMS/norma_nueva.md"
check "--update conserva las áreas en el manifiesto" has_text "$MANIFEST" "areas=backend,database"
run_install --target "$PROJECT" --tools none --areas frontend --apply
check "sumar un área instala sus normas" test -f "$NORMS/frontend.md"
check "sumar un área conserva las anteriores" has_text "$MANIFEST" "areas=backend,database,frontend"
check "rechaza un área que no existe" not run_install --target "$PROJECT" --areas mobile --apply
check "rechaza --update con --areas" not run_install --target "$PROJECT" --update --areas backend

copy_kit
new_project "plantillas nuevas"
run_install --target "$PROJECT" --tools none --apply
check "crea las reglas propias del proyecto" test -f "$NORMS/project-rules.md"
echo "REGLA PROPIA" >> "$NORMS/project-rules.md"
run_install --target "$PROJECT" --tools none --force --apply
check "ni --force toca las reglas propias" has_text "$NORMS/project-rules.md" "REGLA PROPIA"
sed 's/^version=.*/version=1.7.0/' "$MANIFEST" > "$WORK_DIR/manifest_old" && cp "$WORK_DIR/manifest_old" "$MANIFEST"
rm -r "$PROJECT/docs/decisions" "$PROJECT/docs/runbook.md"
run_install --target "$PROJECT" --update --apply
check "--update crea las plantillas que entraron después de la versión instalada" test -f "$PROJECT/docs/decisions/README.md"
check "--update no repone una plantilla anterior que se borró" not test -e "$PROJECT/docs/runbook.md"
check "--update muestra lo que pide cada versión nueva" output_has "Lo que pide cada versión nueva"
check "--update no repite las notas de la versión instalada" not output_has "· 1.7.0:"

new_project menu
printf '1\n%s\n0\n\n\n1\ns\ns\n4\n%s\ns\n0\n' "$PROJECT" "$PROJECT" | sh "$KIT/scripts/menu.sh" > "$WORK_DIR/output" 2>&1
check "el menú instala" test -f "$PROJECT/CLAUDE.md"
check "el menú agrega los controles" test -f "$PROJECT/.githooks/pre-commit"
check "el menú actualiza" output_has "Resumen: 0 actualizados"

echo ""
echo "$PASSED bien, $FAILED con fallas"
[ "$FAILED" -eq 0 ]
