#!/usr/bin/env sh
# Instala el kit de normas en un proyecto: copia archivos de texto, nada más.
# Seguro por diseño: sin red, sin sudo, no ejecuta lo que copia, simulación por defecto,
# no sobrescribe (salvo --force, que deja un respaldo .bak sin pisar los anteriores).
# Ni con --force se tocan los archivos que completa el proyecto: docs/current_stage.md nunca,
# y docs/standards/stack.md solo si además se pide un perfil con --stack.
#
# Uso:
#   sh scripts/install.sh --target ../mi-proyecto                       # simulación: muestra qué haría
#   sh scripts/install.sh --target ../mi-proyecto --apply               # copia
#   sh scripts/install.sh --target ../mi-proyecto --tools claude,cursor --apply
#   sh scripts/install.sh --target ../mi-proyecto --stack nextjs-fastapi-postgres --apply   # stack.md desde un perfil
#   sh scripts/install.sh --list-stacks                                 # perfiles disponibles
#   sh scripts/install.sh --personal-skills --apply                     # skills en ~/.claude/skills
#   sh scripts/install.sh --target ../proyecto-existente --adopt --apply   # proyecto ya creado: no pisa nada,
#                                                                       # deja docs/adoption_report.md y los pasos
#   sh scripts/install.sh --target ../mi-proyecto --skills std-milestone,std-code-review --apply
#   sh scripts/install.sh --list-skills                                 # skills disponibles
# Menú interactivo: sh install.sh (en la raíz del kit).
# Herramientas: claude, cursor, copilot, windsurf, cline, agents, gemini, none (por defecto: all). Skills: por defecto all.
# Sin --stack, docs/standards/stack.md queda como plantilla para completar (skill std-stack-setup).
set -eu

KIT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TARGET_DIR=""
SELECTED_TOOLS="all"
SELECTED_SKILLS="all"
SELECTED_STACK=""
IS_APPLY=0
IS_FORCE=0
IS_PERSONAL_SKILLS=0
IS_ADOPT=0
AVAILABLE_TOOLS="claude cursor copilot windsurf cline agents gemini"

while [ $# -gt 0 ]; do
  case "$1" in
    --target) TARGET_DIR="$2"; shift 2 ;;
    --tools) SELECTED_TOOLS="$2"; shift 2 ;;
    --skills) SELECTED_SKILLS="$2"; shift 2 ;;
    --list-skills)
      for skill_dir in "$KIT_DIR"/skills/*/; do basename -- "$skill_dir"; done
      exit 0 ;;
    --stack) SELECTED_STACK="$2"; shift 2 ;;
    --list-stacks)
      for profile_file in "$KIT_DIR"/profiles/*.md; do basename -- "$profile_file" .md; done
      exit 0 ;;
    --apply) IS_APPLY=1; shift ;;
    --force) IS_FORCE=1; shift ;;
    --personal-skills) IS_PERSONAL_SKILLS=1; shift ;;
    --adopt) IS_ADOPT=1; shift ;;
    -h|--help) sed -n '2,21p' "$0"; exit 0 ;;
    *) echo "Opción desconocida: $1" >&2; exit 2 ;;
  esac
done

if [ "$IS_ADOPT" -eq 1 ] && [ "$IS_FORCE" -eq 1 ]; then
  echo "--adopt no se combina con --force: en un proyecto existente no se pisa nada." >&2; exit 2
fi

if [ -n "$SELECTED_STACK" ]; then
  case "$SELECTED_STACK" in
    *[!a-z0-9-]*) echo "Nombre de perfil inválido: $SELECTED_STACK" >&2; exit 2 ;;
  esac
  if [ ! -f "$KIT_DIR/profiles/$SELECTED_STACK.md" ]; then
    echo "No existe el perfil '$SELECTED_STACK'. Disponibles:" >&2
    for profile_file in "$KIT_DIR"/profiles/*.md; do basename -- "$profile_file" .md >&2; done
    exit 2
  fi
fi

if [ "$SELECTED_SKILLS" != "all" ]; then
  for skill_name in $(echo "$SELECTED_SKILLS" | tr ',' ' '); do
    case "$skill_name" in *[!a-z0-9-]*) echo "Nombre de skill inválido: $skill_name" >&2; exit 2 ;; esac
    [ -f "$KIT_DIR/skills/$skill_name/SKILL.md" ] || { echo "No existe la skill '$skill_name' (ver --list-skills)." >&2; exit 2; }
  done
fi

requested_tools=$(echo "$SELECTED_TOOLS" | tr ',' ' ')
if [ -z "$(echo "$requested_tools" | tr -d ' ')" ]; then
  echo "--tools está vacío. Disponibles: $AVAILABLE_TOOLS, all, none" >&2; exit 2
fi
for tool_name in $requested_tools; do
  case " $AVAILABLE_TOOLS all none " in
    *" $tool_name "*) ;;
    *) echo "No existe la herramienta '$tool_name'. Disponibles: $AVAILABLE_TOOLS, all, none" >&2; exit 2 ;;
  esac
done

is_skill_selected() {
  [ "$SELECTED_SKILLS" = "all" ] && return 0
  case ",$SELECTED_SKILLS," in *",$1,"*) return 0 ;; *) return 1 ;; esac
}

is_tool_selected() {
  case ",$SELECTED_TOOLS," in *",all,"*|*",$1,"*) return 0 ;; *) return 1 ;; esac
}

# Primer nombre de respaldo libre: .bak, .bak.1, .bak.2… Así un respaldo nunca pisa a otro.
next_backup_path() {
  backup_path="$1.bak"
  backup_number=0
  while [ -e "$backup_path" ]; do
    backup_number=$((backup_number + 1)); backup_path="$1.bak.$backup_number"
  done
  echo "$backup_path"
}

# Para los archivos que completa el proyecto: se crean si faltan y después no se tocan, ni con --force.
copy_project_file() {
  if [ -e "$2" ]; then echo "  = lo completa el proyecto, no se toca: $2"; return 0; fi
  copy_kit_file "$1" "$2"
}

copy_kit_file() {
  source_file="$KIT_DIR/$1"
  destination_file="$2"
  if [ ! -f "$source_file" ]; then echo "  ! falta en el kit: $1" >&2; return 1; fi
  if [ -e "$destination_file" ] && [ "$IS_FORCE" -eq 0 ]; then
    if [ "$IS_ADOPT" -eq 1 ]; then
      echo "  = ya existe, no se toca: $destination_file (combinalo a mano)"
    else
      echo "  = ya existe, no se toca: $destination_file (combinalo a mano o usá --force)"
    fi
    return 0
  fi
  if [ -e "$destination_file" ] && cmp -s "$source_file" "$destination_file"; then
    echo "  = sin cambios: $destination_file"; return 0
  fi
  if [ "$IS_APPLY" -eq 0 ]; then echo "  + copiaría: $1 -> $destination_file"; return 0; fi
  mkdir -p "$(dirname -- "$destination_file")"
  if [ -e "$destination_file" ]; then
    backup_file=$(next_backup_path "$destination_file")
    cp -p "$destination_file" "$backup_file"
    echo "  ~ respaldo: $backup_file"
  fi
  cp "$source_file" "$destination_file"
  echo "  + copiado: $destination_file"
}

copy_kit_folder() {
  for kit_file in "$KIT_DIR/$1"/*; do
    [ -f "$kit_file" ] || continue
    copy_kit_file "$1/$(basename -- "$kit_file")" "$2/$(basename -- "$kit_file")"
  done
}

copy_standards_into() {
  for kit_file in "$KIT_DIR"/standards/*; do
    [ -f "$kit_file" ] || continue
    standard_name=$(basename -- "$kit_file")
    if [ "$standard_name" = "stack.md" ] && [ -n "$SELECTED_STACK" ]; then
      copy_kit_file "profiles/$SELECTED_STACK.md" "$1/stack.md"
    elif [ "$standard_name" = "stack.md" ]; then
      copy_project_file "standards/stack.md" "$1/stack.md"
    else
      copy_kit_file "standards/$standard_name" "$1/$standard_name"
    fi
  done
}

copy_skills_into() {
  for skill_dir in "$KIT_DIR"/skills/*/; do
    skill_name=$(basename -- "$skill_dir")
    is_skill_selected "$skill_name" || continue
    copy_kit_file "skills/$skill_name/SKILL.md" "$1/$skill_name/SKILL.md"
  done
}

[ "$IS_APPLY" -eq 0 ] && echo "SIMULACIÓN (no se copia nada). Agregá --apply para instalar."

if [ "$IS_PERSONAL_SKILLS" -eq 1 ]; then
  echo "Skills personales de Claude Code -> $HOME/.claude/skills"
  copy_skills_into "$HOME/.claude/skills"
  [ -z "$TARGET_DIR" ] && exit 0
fi

if [ -z "$TARGET_DIR" ] || [ ! -d "$TARGET_DIR" ]; then
  echo "Indicá un proyecto existente con --target <carpeta>." >&2; exit 2
fi
TARGET_DIR=$(CDPATH= cd -- "$TARGET_DIR" && pwd)
if [ "$TARGET_DIR" = "$KIT_DIR" ]; then echo "El destino no puede ser el propio kit." >&2; exit 2; fi
echo "Proyecto: $TARGET_DIR"

STACK_LABEL="${SELECTED_STACK:-plantilla para completar}"
IS_STACK_PENDING=1
[ -n "$SELECTED_STACK" ] && IS_STACK_PENDING=0
if [ -z "$SELECTED_STACK" ] && [ -e "$TARGET_DIR/docs/standards/stack.md" ]; then
  STACK_LABEL="el que ya tiene el proyecto"
  IS_STACK_PENDING=0
fi
echo "Normas -> docs/standards/ (stack: $STACK_LABEL)"
copy_standards_into "$TARGET_DIR/docs/standards"
# Procedimientos neutrales: cualquier asistente (o persona) los lee desde ahí, use la herramienta que use.
echo "Procedimientos (skills) -> docs/standards/skills/"
copy_skills_into "$TARGET_DIR/docs/standards/skills"
echo "Estado actual del proyecto -> docs/current_stage.md"
copy_project_file "templates/current_stage.md" "$TARGET_DIR/docs/current_stage.md"

if is_tool_selected claude; then
  echo "Claude Code"
  copy_kit_file "rules/claude/CLAUDE.md" "$TARGET_DIR/CLAUDE.md"
  [ "$IS_PERSONAL_SKILLS" -eq 1 ] || copy_skills_into "$TARGET_DIR/.claude/skills"
fi
if is_tool_selected agents; then
  echo "AGENTS.md (Codex, Cursor, Jules, Zed, Aider…)"
  copy_kit_file "rules/agents/AGENTS.md" "$TARGET_DIR/AGENTS.md"
fi
if is_tool_selected cursor; then
  echo "Cursor"; copy_kit_folder "rules/cursor/rules" "$TARGET_DIR/.cursor/rules"
fi
if is_tool_selected copilot; then
  echo "GitHub Copilot"
  copy_kit_file "rules/copilot/copilot-instructions.md" "$TARGET_DIR/.github/copilot-instructions.md"
  copy_kit_folder "rules/copilot/instructions" "$TARGET_DIR/.github/instructions"
fi
if is_tool_selected windsurf; then
  echo "Windsurf"; copy_kit_folder "rules/windsurf/rules" "$TARGET_DIR/.windsurf/rules"
fi
if is_tool_selected cline; then
  echo "Cline"; copy_kit_folder "rules/cline" "$TARGET_DIR/.clinerules"
fi
if is_tool_selected gemini; then
  echo "Gemini CLI"
  copy_kit_file "rules/gemini/GEMINI.md" "$TARGET_DIR/GEMINI.md"
  is_tool_selected agents || echo "  ! GEMINI.md apunta a AGENTS.md: instalá también 'agents'."
fi

if [ "$IS_ADOPT" -eq 1 ]; then
  echo "Adopción en un proyecto existente"
  copy_kit_file "templates/adoption_report.md" "$TARGET_DIR/docs/adoption_report.md"
  cat <<'ADOPT_STEPS'
Próximos pasos (proyecto existente):
  1. Combiná a mano los archivos marcados "ya existe, no se toca".
  2. Completá docs/standards/stack.md con lo que usa el proyecto (procedimiento std-stack-setup).
  3. Corré la auditoría de solo lectura: docs/standards/skills/std-project-adoption/SKILL.md
     (o pedile a tu asistente "auditá el proyecto con std-project-adoption"). Llena docs/adoption_report.md.
  4. Corregí primero lo urgente del informe; después aprobá el plan de adaptación que se agrega a docs/plan.md.
  5. Ejecutá el plan de a un hito por vez (std-milestone y std-commit-handoff).
ADOPT_STEPS
fi

[ "$IS_STACK_PENDING" -eq 1 ] && echo "Pendiente: completá docs/standards/stack.md (a mano o con la skill std-stack-setup)."
echo "Listo. Revisá los archivos copiados y commitealos en el proyecto si corresponde."
