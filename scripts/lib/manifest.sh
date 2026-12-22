# Manifiesto del proyecto: docs/standards/.kit-manifest. Lo carga scripts/install.sh; no se corre solo.
# Guarda la versión del kit, lo elegido al instalar y la huella de cada archivo tal como lo trajo el kit.
# Con esa huella, --update distingue lo que el proyecto modificó de lo que no.
# El formato es el mismo que escribe manifest.ps1: un proyecto se puede actualizar desde sh o PowerShell.

MANIFEST_PATH="docs/standards/.kit-manifest"
NEWLINE='
'
OLD_ENTRIES="$NEWLINE"
NEW_ENTRIES="$NEWLINE"

# Huella sin los retornos de carro: git puede cambiar los fines de línea sin que nadie edite el archivo.
hash_file() {
  if command -v sha256sum >/dev/null 2>&1; then file_hash=$(tr -d '\r' < "$1" | sha256sum)
  else file_hash=$(tr -d '\r' < "$1" | shasum -a 256); fi
  echo "${file_hash%% *}"
}

# ¿Es un archivo del kit anterior a la 1.4.0, cuando no había manifiesto?
is_known_hash() { grep -q "^$1" "$KIT_DIR/scripts/lib/known_hashes.txt"; }

find_entry_hash() {  # $1 = lista de entradas, $2 = ruta relativa; deja la huella (o vacío) en FOUND_HASH
  FOUND_HASH=""
  case "$1" in
    *"  $2$NEWLINE"*) entries_before=${1%%"  $2$NEWLINE"*}; FOUND_HASH=${entries_before##*"$NEWLINE"} ;;
  esac
}

record_entry() { NEW_ENTRIES="$NEW_ENTRIES$1  $2$NEWLINE"; }

read_manifest_value() {  # solo letras minúsculas, números, comas y guiones: el resto se descarta
  sed -n "s/^$1=//p" "$TARGET_DIR/$MANIFEST_PATH" | head -n 1 | tr -cd 'a-z0-9,-'
}

detect_tools() {  # proyecto sin manifiesto: qué herramientas del kit tiene instaladas
  detected_tools=""
  for rule_pair in claude:CLAUDE.md agents:AGENTS.md cursor:.cursor/rules/std-core.mdc \
    copilot:.github/copilot-instructions.md windsurf:.windsurf/rules/std-core.md \
    cline:.clinerules/std-core.md gemini:GEMINI.md; do
    if grep -q "docs/standards" "$TARGET_DIR/${rule_pair#*:}" 2>/dev/null; then
      detected_tools="${detected_tools:+$detected_tools,}${rule_pair%%:*}"
    fi
  done
  echo "${detected_tools:-none}"
}

detect_skills() {  # "all" si están todas las del kit (o ninguna); si no, la lista
  detected_skills=""; is_any_missing=0
  for skill_dir in "$KIT_DIR"/skills/*/; do
    skill_name=$(basename -- "$skill_dir")
    if [ -f "$TARGET_DIR/docs/standards/skills/$skill_name/SKILL.md" ]; then
      detected_skills="${detected_skills:+$detected_skills,}$skill_name"
    else is_any_missing=1; fi
  done
  if [ "$is_any_missing" -eq 0 ] || [ -z "$detected_skills" ]; then echo "all"; else echo "$detected_skills"; fi
}

load_previous_installation() {  # deja OLD_VERSION, OLD_TOOLS, OLD_SKILLS, OLD_STACK, OLD_AREAS y OLD_ENTRIES
  OLD_VERSION=""; OLD_TOOLS=""; OLD_SKILLS=""; OLD_STACK=""; OLD_AREAS=""
  if [ -f "$TARGET_DIR/$MANIFEST_PATH" ]; then
    OLD_VERSION=$(sed -n 's/^version=//p' "$TARGET_DIR/$MANIFEST_PATH" | head -n 1 | tr -cd '0-9.')
    OLD_TOOLS=$(read_manifest_value tools)
    OLD_SKILLS=$(read_manifest_value skills)
    OLD_STACK=$(read_manifest_value stack)
    OLD_AREAS=$(read_manifest_value areas)
    OLD_AREAS=${OLD_AREAS:-all}  # manifiesto anterior a la 1.9.0: se instalaban todas
    OLD_ENTRIES="$NEWLINE$(tr -d '\r' < "$TARGET_DIR/$MANIFEST_PATH" | grep -E '^[0-9a-f]{64}  ' || true)$NEWLINE"
  elif [ -f "$TARGET_DIR/docs/standards/README.md" ]; then
    OLD_VERSION="anterior a la 1.4.0"
    OLD_TOOLS=$(detect_tools)
    OLD_SKILLS=$(detect_skills)
    OLD_AREAS=all
  fi
}

merge_choices() {  # une dos listas separadas por comas, sin repetir; "all" gana y "none" se descarta
  merged_choices=""
  for choice in $(echo "$1,$2" | tr ',' ' '); do
    case "$choice" in all) echo "all"; return 0 ;; none) continue ;; esac
    case ",$merged_choices," in *",$choice,"*) ;; *) merged_choices="${merged_choices:+$merged_choices,}$choice" ;; esac
  done
  echo "${merged_choices:-none}"
}

keep_available_choices() {  # $1 = lista guardada, $2 = disponibles separadas por espacio; descarta lo que el kit ya no trae
  available_choices=""
  for choice in $(echo "$1" | tr ',' ' '); do
    case " $2 all none " in
      *" $choice "*) available_choices="${available_choices:+$available_choices,}$choice" ;;
      *) echo "  ! el kit ya no trae: $choice" >&2 ;;
    esac
  done
  echo "${available_choices:-none}"
}

carry_over_entries() {  # entradas que esta corrida no tocó: se conservan; con --update, ya no están en el kit
  for old_path in $(printf '%s' "$OLD_ENTRIES" | sed -n 's/^[0-9a-f]*  //p'); do
    find_entry_hash "$NEW_ENTRIES" "$old_path"
    [ -n "$FOUND_HASH" ] && continue
    if [ "$IS_UPDATE" -eq 1 ]; then
      [ -e "$TARGET_DIR/$old_path" ] && echo "  ! ya no está en el kit: $old_path (borralo si no lo usás)"
      continue
    fi
    find_entry_hash "$OLD_ENTRIES" "$old_path"
    record_entry "$FOUND_HASH" "$old_path"
  done
  return 0
}

write_manifest() {  # $1 = herramientas, $2 = skills, $3 = perfil de stack, $4 = áreas
  {
    echo "# Lo escribe el instalador de dev-standards-kit. No se edita; se commitea con el proyecto."
    echo "version=$KIT_VERSION"
    echo "tools=$1"
    echo "skills=$2"
    echo "areas=$4"
    echo "stack=$3"
    printf '%s' "$NEW_ENTRIES" | grep . | LC_ALL=C sort -k 2
  } > "$TARGET_DIR/$MANIFEST_PATH"
}
