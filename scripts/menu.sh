#!/usr/bin/env sh
# Menú interactivo del kit: pregunta qué instalar y llama a scripts/install.sh con esas opciones.
# Primero muestra la simulación y recién instala si se confirma. No usa red ni privilegios.
# Uso: sh install.sh (en la raíz del kit) o sh scripts/menu.sh
set -eu

KIT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
INSTALLER="$KIT_DIR/scripts/install.sh"
KIT_VERSION=$(tr -d '\r\n' < "$KIT_DIR/VERSION" 2>/dev/null || echo "?")
MENU_IDES="vscode cursor windsurf jetbrains"
MENU_AIS="claude codex antigravity copilot gemini cline"
MENU_AREAS="frontend backend database containers"

print_title() {
  echo ""
  echo "=================================================="
  echo "  dev-standards-kit $KIT_VERSION · $1"
  echo "=================================================="
}

ask() {  # ask "pregunta" "valor por defecto" -> deja la respuesta en ANSWER
  printf '%s' "$1"
  [ -n "$2" ] && printf ' [%s]' "$2"
  printf ': '
  IFS= read -r ANSWER || ANSWER=""
  [ -z "$ANSWER" ] && ANSWER="$2"
  return 0
}

list_skills() {
  for skill_dir in "$KIT_DIR"/skills/*/; do basename -- "$skill_dir"; done
}

read_skill_summary() {  # primera oración de la descripción del SKILL.md
  sed -n 's/^description: //p' "$KIT_DIR/skills/$1/SKILL.md" | sed 's/\. .*//' | cut -c1-95
}

show_skills() {
  print_title "skills (procedimientos)"
  skill_number=0
  for skill_name in $(list_skills); do
    skill_number=$((skill_number + 1))
    printf '  %2d. %-24s %s\n' "$skill_number" "$skill_name" "$(read_skill_summary "$skill_name")"
  done
}

show_stacks() {
  print_title "perfiles de stack"
  stack_number=0
  for profile_file in "$KIT_DIR"/profiles/*.md; do
    stack_number=$((stack_number + 1))
    printf '  %d. %s\n' "$stack_number" "$(basename -- "$profile_file" .md)"
  done
}

pick_from_list() {  # pick_from_list "a b c" "1 3" -> "a,c" (o vacío si nada válido)
  picked=""
  for wanted in $2; do
    position=0
    for item in $1; do
      position=$((position + 1))
      [ "$position" = "$wanted" ] && picked="${picked:+$picked,}$item"
    done
  done
  echo "$picked"
}

ask_target() {
  while :; do
    ask "Ruta del proyecto (carpeta existente)" ""
    if [ -n "$ANSWER" ] && [ -d "$ANSWER" ]; then TARGET_DIR="$ANSWER"; warn_git_link; return 0; fi
    echo "  No existe esa carpeta. Probá de nuevo (o Ctrl+C para salir)."
  done
}

warn_git_link() {  # solo avisa: el instalador nunca copia .git, pero el kit no tiene que subirse con el proyecto
  target_path=$(CDPATH= cd -- "$TARGET_DIR" && pwd)
  case "$KIT_DIR/" in
    "$target_path/"*)
      if ! git -C "$target_path" check-ignore -q "$KIT_DIR" 2>/dev/null; then
        echo "  ⚠ El kit está DENTRO del proyecto y git no lo ignora: se subiría con el proyecto."
        echo "    Agregá su carpeta al .gitignore del proyecto, o mové el kit afuera (README, 'Dónde poner el kit')."
      fi ;;
  esac
  if [ -d "$KIT_DIR/.git" ]; then
    echo "  ⓘ El kit tiene su propio .git (conectado a su repositorio). Lo instalado son copias sin vínculo;"
    echo "    si no vas a modificar el kit, podés desconectarlo borrando $KIT_DIR/.git."
  fi
}

ask_stack() {
  show_stacks
  echo "  0. Plantilla en blanco (completar stack.md después)"
  ask "Elegí el stack" "0"
  STACK_OPTION=""
  [ "$ANSWER" = "0" ] && return 0
  stack_names=$(for profile_file in "$KIT_DIR"/profiles/*.md; do basename -- "$profile_file" .md; done | tr '\n' ' ')
  chosen_stack=$(pick_from_list "$stack_names" "$ANSWER")
  if [ -n "$chosen_stack" ]; then STACK_OPTION="--stack $chosen_stack"; else echo "  Opción no válida: plantilla en blanco."; fi
}

ask_skills() {
  show_skills
  ask "Números de las skills, separados por espacio (o 'todas')" "todas"
  SELECTED_SKILLS="all"
  [ "$ANSWER" = "todas" ] && return 0
  SELECTED_SKILLS=$(pick_from_list "$(list_skills | tr '\n' ' ')" "$ANSWER")
  if [ -z "$SELECTED_SKILLS" ]; then echo "  Ninguna válida: se instalan todas."; SELECTED_SKILLS="all"; fi
}

ask_areas() {  # qué tiene el proyecto: define qué normas, skills y reglas se instalan
  print_title "qué tiene el proyecto"
  echo "  1. frontend     pantallas: normas de frontend, responsive, diseño y accesibilidad"
  echo "  2. backend      API, reglas de negocio e integraciones"
  echo "  3. database     base de datos, migraciones y seeders"
  echo "  4. containers   Docker: Dockerfile y compose"
  echo "  Lo común (arquitectura, seguridad, tests, hitos, operación, rendimiento) se instala siempre."
  ask "Números de las áreas, separados por espacio (Enter = todas, 'ninguna' = solo lo común)" ""
  SELECTED_AREAS="all"
  [ -z "$ANSWER" ] && return 0
  if [ "$ANSWER" = "ninguna" ]; then SELECTED_AREAS="none"; return 0; fi
  SELECTED_AREAS=$(pick_from_list "$MENU_AREAS" "$(echo "$ANSWER" | tr ',' ' ')")
  if [ -z "$SELECTED_AREAS" ]; then echo "  Ninguna válida: se instalan todas."; SELECTED_AREAS="all"; fi
}

ide_tool_keys() {  # editor elegido -> carpeta de reglas que necesita (VS Code y JetBrains no tienen carpeta propia)
  case "$1" in
    cursor) echo "cursor" ;;
    windsurf) echo "windsurf" ;;
  esac
}

ai_tool_keys() {  # asistente elegido -> archivos que necesita (codex y antigravity leen AGENTS.md; gemini también lo necesita)
  case "$1" in
    claude) echo "claude" ;;
    codex|antigravity) echo "agents" ;;
    copilot) echo "copilot" ;;
    cline) echo "cline" ;;
    gemini) echo "agents gemini" ;;
  esac
}

add_tool_keys() {  # $1 = claves separadas por espacio; las agrega a SELECTED_TOOLS sin repetir
  for tool_key in $1; do
    case ",$SELECTED_TOOLS," in *",$tool_key,"*) ;; *) SELECTED_TOOLS="${SELECTED_TOOLS:+$SELECTED_TOOLS,}$tool_key" ;; esac
  done
}

show_choices() {  # $1 = opciones separadas por espacio; las muestra numeradas
  choice_number=0
  for choice_label in $1; do
    choice_number=$((choice_number + 1)); printf '  %d. %s\n' "$choice_number" "$choice_label"
  done
}

ask_tools() {
  SELECTED_TOOLS=""
  print_title "editor o IDE"
  show_choices "$MENU_IDES"
  echo "  VS Code y JetBrains no necesitan carpeta propia: usan las reglas del asistente que elijas."
  ask "Números de los editores que usás, separados por espacio (Enter = ninguno)" ""
  for picked in $(pick_from_list "$MENU_IDES" "$(echo "$ANSWER" | tr ',' ' ')" | tr ',' ' '); do
    add_tool_keys "$(ide_tool_keys "$picked")"
  done
  print_title "asistente de IA"
  show_choices "$MENU_AIS"
  echo "  codex y antigravity leen AGENTS.md: se instala una sola vez."
  echo "  Las normas y los procedimientos se instalan siempre, uses la herramienta que uses."
  while :; do
    ask "Números de los asistentes que vas a usar, separados por espacio ('ninguna' para no instalar reglas de IA)" ""
    if [ "$ANSWER" = "ninguna" ]; then break; fi
    if [ -z "$ANSWER" ]; then echo "  Elegí al menos uno, o 'ninguna'."; continue; fi
    picked_ais=$(pick_from_list "$MENU_AIS" "$(echo "$ANSWER" | tr ',' ' ')")
    if [ -n "$picked_ais" ]; then
      for picked in $(echo "$picked_ais" | tr ',' ' '); do
        add_tool_keys "$(ai_tool_keys "$picked")"
      done
      break
    fi
    echo "  Ninguna opción válida. Probá de nuevo."
  done
  if [ -z "$SELECTED_TOOLS" ]; then SELECTED_TOOLS="none"; fi
  return 0
}

ask_ci() {
  ask "¿Agregar los controles automáticos: pre-commit y GitHub Actions? (s/N)" "N"
  case "$ANSWER" in s|S|si|SI|sí|Sí) CI_OPTION="--ci" ;; *) CI_OPTION="" ;; esac
}

run_installation() {  # $1 = opciones extra (p. ej. --adopt)
  print_title "resumen"
  echo "  Proyecto:     $TARGET_DIR"
  echo "  Stack:        ${STACK_OPTION:-plantilla en blanco}"
  echo "  Áreas:        $SELECTED_AREAS"
  echo "  Skills:       $SELECTED_SKILLS"
  echo "  Herramientas: $SELECTED_TOOLS"
  echo "  Controles:    ${CI_OPTION:-sin controles automáticos}"
  [ -n "$1" ] && echo "  Modo:         adopción (no pisa nada)"
  echo ""
  echo "SIMULACIÓN: esto es lo que se copiaría."
  # shellcheck disable=SC2086
  sh "$INSTALLER" --target "$TARGET_DIR" --skills "$SELECTED_SKILLS" --tools "$SELECTED_TOOLS" --areas "$SELECTED_AREAS" $STACK_OPTION $CI_OPTION $1
  echo ""
  ask "¿Instalar ahora? (s/N)" "N"
  case "$ANSWER" in
    s|S|si|SI|sí|Sí)
      # shellcheck disable=SC2086
      sh "$INSTALLER" --target "$TARGET_DIR" --skills "$SELECTED_SKILLS" --tools "$SELECTED_TOOLS" --areas "$SELECTED_AREAS" $STACK_OPTION $CI_OPTION $1 --apply
      echo ""
      echo "Siguiente paso: revisá lo copiado con 'git diff' en el proyecto y seguí el README del kit (Tutoriales 1 a 4)." ;;
    *) echo "No se instaló nada." ;;
  esac
}

run_update() {
  if command -v git >/dev/null 2>&1 && [ -n "$(git -C "$TARGET_DIR" status --porcelain 2>/dev/null)" ]; then
    echo "  ⚠ El proyecto tiene cambios sin commitear. Conviene commitearlos antes, para ver con claridad qué cambia el kit."
    ask "¿Seguir igual? (s/N)" "N"
    case "$ANSWER" in s|S|si|SI|sí|Sí) ;; *) echo "No se actualizó nada."; return 0 ;; esac
  fi
  echo ""
  echo "SIMULACIÓN: esto es lo que se actualizaría."
  sh "$INSTALLER" --target "$TARGET_DIR" --update || return 0
  echo ""
  ask "¿Actualizar ahora? (s/N)" "N"
  case "$ANSWER" in
    s|S|si|SI|sí|Sí)
      sh "$INSTALLER" --target "$TARGET_DIR" --update --apply || return 0 ;;
    *) echo "No se actualizó nada." ;;
  esac
}

while :; do
  print_title "instalador"
  echo "  1. Instalar todas las skills y las reglas de las herramientas que elijas"
  echo "  2. Instalar eligiendo skills y herramientas"
  echo "  3. Adoptar el estándar en un proyecto ya creado (no pisa nada, deja el informe)"
  echo "  4. Actualizar un proyecto que ya tiene el kit (conserva lo que modificaste)"
  echo "  5. Ver qué hace cada skill"
  echo "  6. Ver los perfiles de stack"
  echo "  0. Salir"
  ask "Opción" "1"
  SELECTED_SKILLS="all"; SELECTED_TOOLS="all"; SELECTED_AREAS="all"; STACK_OPTION=""
  case "$ANSWER" in
    1) ask_target; ask_stack; ask_areas; ask_tools; ask_ci; run_installation "" ;;
    2) ask_target; ask_stack; ask_areas; ask_skills; ask_tools; ask_ci; run_installation "" ;;
    3) ask_target; ask_stack; ask_areas; ask_tools; ask_ci; run_installation "--adopt" ;;
    4) ask_target; run_update ;;
    5) show_skills ;;
    6) show_stacks ;;
    0|q|salir) echo "Listo."; exit 0 ;;
    *) echo "  Opción no válida." ;;
  esac
done
