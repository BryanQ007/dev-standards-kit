#!/usr/bin/env sh
# Instala el kit de normas en un proyecto: copia archivos de texto, nada más.
# Seguro por diseño: sin red, sin sudo, no ejecuta lo que copia, simulación por defecto,
# no sobrescribe, salvo con --update (solo lo que el proyecto no modificó) o --force (deja un respaldo .bak).
# Lo que completa el proyecto no se toca ni con --force: la base de docs/ (plan, changelog, estado actual…) nunca,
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
#   sh scripts/install.sh --target ../mi-proyecto --tools none --ci --apply   # pre-commit y GitHub Actions (no los activa)
#   sh scripts/install.sh --target ../mi-proyecto --update --apply       # trae la versión nueva del kit: actualiza lo que
#                                                                       # el proyecto no modificó y deja lo demás en .new
#   sh scripts/install.sh --target ../mi-proyecto --areas backend,database --apply   # solo las normas de esas áreas
# Menú interactivo: sh install.sh (en la raíz del kit).
# Herramientas: claude, cursor, copilot, windsurf, cline, agents, gemini, none (por defecto: all). Skills: por defecto all.
# Áreas: frontend, backend, database, containers, none (por defecto: all). Lo común se instala siempre.
# Sin --stack, docs/standards/stack.md queda como plantilla para completar (skill std-stack-setup).
set -eu

KIT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TARGET_DIR=""
SELECTED_TOOLS="all"
SELECTED_SKILLS="all"
SELECTED_AREAS="all"
SELECTED_STACK=""
IS_APPLY=0
IS_FORCE=0
IS_PERSONAL_SKILLS=0
IS_ADOPT=0
IS_UPDATE=0
IS_CI=0
IS_CHOICE_GIVEN=0
KIT_VERSION=$(tr -d '\r\n' < "$KIT_DIR/VERSION")
AVAILABLE_TOOLS="claude cursor copilot windsurf cline agents gemini"
AVAILABLE_AREAS="frontend backend database containers"

while [ $# -gt 0 ]; do
  case "$1" in
    --target|--tools|--skills|--stack|--areas) [ $# -ge 2 ] || { echo "Falta el valor de $1." >&2; exit 2; } ;;
  esac
  case "$1" in --tools|--skills|--stack|--areas|--ci) IS_CHOICE_GIVEN=1 ;; esac
  case "$1" in
    --target) TARGET_DIR="$2"; shift 2 ;;
    --tools) SELECTED_TOOLS="$2"; shift 2 ;;
    --skills) SELECTED_SKILLS="$2"; shift 2 ;;
    --areas) SELECTED_AREAS="$2"; shift 2 ;;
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
    --update) IS_UPDATE=1; shift ;;
    --ci) IS_CI=1; shift ;;
    -h|--help) sed -n '2,26p' "$0"; exit 0 ;;
    *) echo "Opción desconocida: $1" >&2; exit 2 ;;
  esac
done

if [ "$IS_ADOPT" -eq 1 ] && [ "$IS_FORCE" -eq 1 ]; then
  echo "--adopt no se combina con --force: en un proyecto existente no se pisa nada." >&2; exit 2
fi

if [ "$IS_UPDATE" -eq 1 ] && [ $((IS_ADOPT + IS_FORCE + IS_PERSONAL_SKILLS + IS_CHOICE_GIVEN)) -gt 0 ]; then
  echo "--update usa lo que el proyecto ya tiene instalado: no se combina con --tools, --skills, --stack, --areas, --ci, --force, --adopt ni --personal-skills." >&2
  echo "Para sumar una herramienta o una skill, instalala sin --update." >&2; exit 2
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

if [ -z "$(echo "$SELECTED_AREAS" | tr -d ' ,')" ]; then
  echo "--areas está vacío. Disponibles: $AVAILABLE_AREAS, all, none" >&2; exit 2
fi
for area_name in $(echo "$SELECTED_AREAS" | tr ',' ' '); do
  case " $AVAILABLE_AREAS all none " in
    *" $area_name "*) ;;
    *) echo "No existe el área '$area_name'. Disponibles: $AVAILABLE_AREAS, all, none" >&2; exit 2 ;;
  esac
done

is_skill_selected() {
  [ "$SELECTED_SKILLS" = "all" ] && return 0
  case ",$SELECTED_SKILLS," in *",$1,"*) return 0 ;; *) return 1 ;; esac
}

is_tool_selected() {
  case ",$SELECTED_TOOLS," in *",all,"*|*",$1,"*) return 0 ;; *) return 1 ;; esac
}

. "$KIT_DIR/scripts/lib/manifest.sh"
. "$KIT_DIR/scripts/lib/files.sh"
. "$KIT_DIR/scripts/lib/areas.sh"
. "$KIT_DIR/scripts/lib/updates.sh"

[ "$IS_APPLY" -eq 0 ] && echo "SIMULACIÓN (no se copia nada). Agregá --apply para instalar."

if [ "$IS_PERSONAL_SKILLS" -eq 1 ]; then
  echo "Skills personales de Claude Code -> $HOME/.claude/skills"
  copy_skills_into "$HOME/.claude/skills"
  [ -z "$TARGET_DIR" ] && exit 0
  NEW_ENTRIES="$NEWLINE"  # las personales no son del proyecto: no van a su manifiesto
fi

if [ -z "$TARGET_DIR" ] || [ ! -d "$TARGET_DIR" ]; then
  echo "Indicá un proyecto existente con --target <carpeta>." >&2; exit 2
fi
TARGET_DIR=$(CDPATH= cd -- "$TARGET_DIR" && pwd)
if [ "$TARGET_DIR" = "$KIT_DIR" ]; then echo "El destino no puede ser el propio kit." >&2; exit 2; fi
echo "Proyecto: $TARGET_DIR"

load_previous_installation
if [ "$IS_UPDATE" -eq 1 ]; then
  if [ -z "$OLD_VERSION" ]; then
    echo "Este proyecto no tiene el kit instalado: instalalo sin --update." >&2; exit 2
  fi
  available_skills=$(for skill_dir in "$KIT_DIR"/skills/*/; do basename -- "$skill_dir"; done | tr '\n' ' ')
  SELECTED_TOOLS=$(keep_available_choices "$OLD_TOOLS" "$AVAILABLE_TOOLS")
  SELECTED_SKILLS=$(keep_available_choices "$OLD_SKILLS" "$available_skills")
  SELECTED_AREAS=$(keep_available_choices "$OLD_AREAS" "$AVAILABLE_AREAS")
  if [ -f "$KIT_DIR/profiles/$OLD_STACK.md" ]; then SELECTED_STACK="$OLD_STACK"; fi
  echo "Versión del kit: $OLD_VERSION -> $KIT_VERSION · herramientas: $SELECTED_TOOLS · skills: $SELECTED_SKILLS · áreas: $SELECTED_AREAS"
fi

STACK_LABEL="${SELECTED_STACK:-plantilla para completar}"
IS_STACK_PENDING=1
[ -n "$SELECTED_STACK" ] && IS_STACK_PENDING=0
if { [ -z "$SELECTED_STACK" ] || [ "$IS_UPDATE" -eq 1 ]; } && [ -e "$TARGET_DIR/docs/standards/stack.md" ]; then
  STACK_LABEL="el que ya tiene el proyecto"
  IS_STACK_PENDING=0
fi
echo "Normas -> docs/standards/ (stack: $STACK_LABEL)"
copy_standards_into "$TARGET_DIR/docs/standards"
# Procedimientos neutrales: cualquier asistente (o persona) los lee desde ahí, use la herramienta que use.
echo "Procedimientos (skills) -> docs/standards/skills/"
copy_skills_into "$TARGET_DIR/docs/standards/skills"
echo "Base de la documentación del proyecto -> docs/"
copy_project_docs

if is_tool_selected claude; then
  echo "Claude Code"
  copy_kit_file "rules/claude/CLAUDE.md" "$TARGET_DIR/CLAUDE.md"
  # Sin copia en el proyecto si las skills son personales; --update respeta cómo estaba instalado.
  if [ "$IS_UPDATE" -eq 1 ] && ! ls -d "$TARGET_DIR"/.claude/skills/std-* >/dev/null 2>&1; then :
  elif [ "$IS_PERSONAL_SKILLS" -eq 0 ]; then copy_skill_bridges_into "$TARGET_DIR/.claude/skills"; fi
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

find_entry_hash "$OLD_ENTRIES" ".githooks/check_files.sh"
if [ "$IS_CI" -eq 1 ] || { [ "$IS_UPDATE" -eq 1 ] && [ -n "$FOUND_HASH" ]; }; then copy_automatic_checks; fi

if [ "$IS_ADOPT" -eq 1 ]; then
  echo "Adopción en un proyecto existente"
  copy_project_file "templates/adoption_report.md" "$TARGET_DIR/docs/adoption_report.md"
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

carry_over_entries
if [ "$IS_APPLY" -eq 1 ]; then
  if [ "$IS_UPDATE" -eq 0 ]; then
    SELECTED_TOOLS=$(merge_choices "$OLD_TOOLS" "$SELECTED_TOOLS")
    SELECTED_SKILLS=$(merge_choices "$OLD_SKILLS" "$SELECTED_SKILLS")
    SELECTED_AREAS=$(merge_choices "$OLD_AREAS" "$SELECTED_AREAS")
    SELECTED_STACK=${SELECTED_STACK:-$OLD_STACK}
  fi
  write_manifest "$SELECTED_TOOLS" "$SELECTED_SKILLS" "$SELECTED_STACK" "$SELECTED_AREAS"
fi

[ "$IS_UPDATE" -eq 1 ] && print_update_summary
[ "$IS_STACK_PENDING" -eq 1 ] && echo "Pendiente: completá docs/standards/stack.md (a mano o con la skill std-stack-setup)."
echo "Listo. Revisá los archivos copiados y commitealos en el proyecto si corresponde."
