# Copia de archivos del kit al proyecto. Lo carga scripts/install.sh; no se corre solo.

COUNT_UPDATED=0
COUNT_ADDED=0
COUNT_TO_MERGE=0

# Primer nombre de respaldo libre: .bak, .bak.1, .bak.2… Así un respaldo nunca pisa a otro.
next_backup_path() {
  backup_path="$1.bak"
  backup_number=0
  while [ -e "$backup_path" ]; do
    backup_number=$((backup_number + 1)); backup_path="$1.bak.$backup_number"
  done
  echo "$backup_path"
}

write_file() {  # $1 = origen, $2 = destino, $3 = verbo en la simulación, $4 = verbo al hacerlo
  if [ "$IS_APPLY" -eq 0 ]; then echo "  + $3: $2"; return 0; fi
  mkdir -p "$(dirname -- "$2")"
  cp "$1" "$2"
  echo "  + $4: $2"
}

# Para los archivos que completa el proyecto: se crean si faltan y después no se tocan, ni con --force.
copy_project_file() {
  if [ -e "$2" ]; then echo "  = lo completa el proyecto, no se toca: $2"; return 0; fi
  write_file "$KIT_DIR/$1" "$2" "crearía" "creado"
}

copy_kit_file() {  # $1 = ruta en el kit, $2 = destino
  source_file="$KIT_DIR/$1"
  destination_file="$2"
  relative_path=${destination_file#"$TARGET_DIR/"}
  if [ ! -f "$source_file" ]; then echo "  ! falta en el kit: $1" >&2; return 1; fi
  source_hash=$(hash_file "$source_file")
  find_entry_hash "$OLD_ENTRIES" "$relative_path"
  installed_hash="$FOUND_HASH"

  if [ ! -e "$destination_file" ]; then
    if [ "$IS_UPDATE" -eq 1 ] && [ -n "$installed_hash" ]; then
      echo "  = lo quitó el proyecto, no se repone: $destination_file"
      record_entry "$installed_hash" "$relative_path"; return 0
    fi
    COUNT_ADDED=$((COUNT_ADDED + 1))
    write_file "$source_file" "$destination_file" "copiaría" "copiado"
    record_entry "$source_hash" "$relative_path"; return 0
  fi

  destination_hash=$(hash_file "$destination_file")
  if [ "$destination_hash" = "$source_hash" ]; then
    echo "  = sin cambios: $destination_file"
    record_entry "$source_hash" "$relative_path"; return 0
  fi
  # Sin huella guardada (instalación anterior a la 1.4.0): vale la de una versión publicada.
  if [ -z "$installed_hash" ] && is_known_hash "$destination_hash"; then installed_hash="$destination_hash"; fi

  if [ "$IS_UPDATE" -eq 1 ]; then update_existing_file
  elif [ "$IS_FORCE" -eq 1 ]; then
    backup_file=$(next_backup_path "$destination_file")
    if [ "$IS_APPLY" -eq 1 ]; then cp -p "$destination_file" "$backup_file"; echo "  ~ respaldo: $backup_file"; fi
    write_file "$source_file" "$destination_file" "reemplazaría (con respaldo)" "copiado"
    record_entry "$source_hash" "$relative_path"
  else
    echo "  = ya existe, no se toca: $destination_file (combinalo a mano; si es de una versión anterior del kit, usá --update)"
    record_entry "${installed_hash:-$source_hash}" "$relative_path"
  fi
}

update_existing_file() {  # usa las variables de copy_kit_file; el archivo existe y es distinto al del kit
  record_entry "$source_hash" "$relative_path"
  if [ "$destination_hash" = "$installed_hash" ]; then
    COUNT_UPDATED=$((COUNT_UPDATED + 1))
    write_file "$source_file" "$destination_file" "actualizaría" "actualizado"
  elif [ "$installed_hash" = "$source_hash" ]; then
    echo "  = lo modificó el proyecto y el kit no lo cambió: $destination_file"
  else
    COUNT_TO_MERGE=$((COUNT_TO_MERGE + 1))
    echo "  ! lo modificó el proyecto, no se toca: $destination_file"
    write_file "$source_file" "$destination_file.new" "dejaría la versión del kit al lado" "versión del kit, para combinar"
  fi
}

copy_kit_folder() {
  for kit_file in "$KIT_DIR/$1"/*; do
    [ -f "$kit_file" ] || continue
    copy_kit_file "$1/$(basename -- "$kit_file")" "$2/$(basename -- "$kit_file")"
  done
}

copy_stack_into() {  # stack.md lo completa el proyecto: solo se reemplaza con --stack y --force
  if [ -n "$SELECTED_STACK" ] && [ "$IS_UPDATE" -eq 0 ]; then
    copy_kit_file "profiles/$SELECTED_STACK.md" "$1/stack.md"; return 0
  fi
  stack_source="standards/stack.md"
  [ -n "$SELECTED_STACK" ] && stack_source="profiles/$SELECTED_STACK.md"
  stack_hash=$(hash_file "$KIT_DIR/$stack_source")
  find_entry_hash "$OLD_ENTRIES" "docs/standards/stack.md"
  copy_project_file "$stack_source" "$1/stack.md"
  if [ -n "$FOUND_HASH" ] && [ "$IS_UPDATE" -eq 0 ]; then stack_hash="$FOUND_HASH"; fi
  if [ -n "$FOUND_HASH" ] && [ "$FOUND_HASH" != "$stack_hash" ]; then
    echo "  ! $stack_source cambió en el kit: compará y sumá a mano lo nuevo a tu stack.md"
  fi
  record_entry "$stack_hash" "docs/standards/stack.md"
}

copy_standards_into() {
  for kit_file in "$KIT_DIR"/standards/*; do
    [ -f "$kit_file" ] || continue
    standard_name=$(basename -- "$kit_file")
    if [ "$standard_name" = "stack.md" ]; then copy_stack_into "$1"
    else copy_kit_file "standards/$standard_name" "$1/$standard_name"; fi
  done
}

copy_skills_into() {
  for skill_dir in "$KIT_DIR"/skills/*/; do
    skill_name=$(basename -- "$skill_dir")
    is_skill_selected "$skill_name" || continue
    copy_kit_file "skills/$skill_name/SKILL.md" "$1/$skill_name/SKILL.md"
  done
}

copy_project_docs() {  # base de la documentación: se crea si falta; --update solo avisa
  for template_file in "$KIT_DIR"/templates/docs/*.md; do
    template_name=$(basename -- "$template_file")
    if [ "$IS_UPDATE" -eq 0 ]; then copy_project_file "templates/docs/$template_name" "$TARGET_DIR/docs/$template_name"
    elif [ ! -e "$TARGET_DIR/docs/$template_name" ]; then
      echo "  · falta docs/$template_name: hay una plantilla en templates/docs/ del kit"
    fi
  done
}

copy_automatic_checks() {  # pre-commit y GitHub Actions: se copian, no se activan. --update solo toca los scripts
  echo "Controles automáticos -> .githooks/ y .github/workflows/checks.yml"
  for hook_file in .gitattributes pre-commit check_files.sh; do
    copy_kit_file "templates/githooks/$hook_file" "$TARGET_DIR/.githooks/$hook_file"
  done
  [ "$IS_UPDATE" -eq 1 ] && return 0
  if [ -f "$TARGET_DIR/.githooks/pre-commit" ] && [ "$IS_APPLY" -eq 1 ]; then chmod +x "$TARGET_DIR/.githooks/pre-commit"; fi
  copy_project_file "templates/githooks/exceptions.txt" "$TARGET_DIR/.githooks/exceptions.txt"
  ci_template="templates/ci/${SELECTED_STACK:-$OLD_STACK}.yml"
  [ -f "$KIT_DIR/$ci_template" ] || ci_template="templates/ci/generic.yml"
  copy_project_file "$ci_template" "$TARGET_DIR/.github/workflows/checks.yml"
  cat <<'CHECKS_STEPS'
Para activar los controles, en el proyecto:
  1. Probalos:                  sh .githooks/check_files.sh
     Lo heredado que no se corrige ahora se anota, con su motivo, en .githooks/exceptions.txt.
  2. Hacé ejecutable el hook:   git add --chmod=+x .githooks/pre-commit
  3. Activalo (cada persona, una vez por clon):   git config core.hooksPath .githooks
  4. Ajustá .github/workflows/checks.yml a tus carpetas y comandos: corre al subirlo a GitHub.
CHECKS_STEPS
}
