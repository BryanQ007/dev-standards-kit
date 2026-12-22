# Actualización (--update): plantillas nuevas de docs/, notas del CHANGELOG y resumen final. Lo carga scripts/install.sh.
MERGE_LIST=""  # archivos que quedaron con su .new en esta corrida

is_version_number() { case "$1" in ""|*[!0-9.]*) return 1 ;; *) return 0 ;; esac; }

is_version_newer() {  # ¿$1 es posterior a $2? (X.Y.Z)
  awk -v a="$1" -v b="$2" 'BEGIN {
    split(a, x, "."); split(b, y, ".")
    for (i = 1; i <= 3; i++) { if (x[i] + 0 > y[i] + 0) exit 0; if (x[i] + 0 < y[i] + 0) exit 1 }
    exit 1 }'
}

is_template_new_since_install() {  # ¿la plantilla $1 (p. ej. decisions/README.md) entró después de la versión instalada?
  is_version_number "$OLD_VERSION" || return 1
  added_in=$(tr -d '\r' < "$KIT_DIR/templates/docs/since.txt" | awk -v wanted="$1" '!/^#/ && $1 == wanted { print $2; exit }')
  [ -n "$added_in" ] && is_version_newer "$added_in" "$OLD_VERSION"
}

print_update_notes() {  # "Para actualizar un proyecto" de cada versión del CHANGELOG posterior a la instalada
  is_version_number "$OLD_VERSION" && [ -f "$KIT_DIR/CHANGELOG.md" ] || return 0
  update_notes=$(tr -d '\r' < "$KIT_DIR/CHANGELOG.md" | awk -v installed="$OLD_VERSION" '
    function is_newer(a, b,   x, y, i) {
      split(a, x, "."); split(b, y, ".")
      for (i = 1; i <= 3; i++) { if (x[i] + 0 != y[i] + 0) return (x[i] + 0 > y[i] + 0) }
      return 0
    }
    /^## [0-9]+\.[0-9]+\.[0-9]+/ { version = $2; next }
    /^\*\*Para actualizar un proyecto:\*\*/ && is_newer(version, installed) {
      sub(/^\*\*Para actualizar un proyecto:\*\* */, ""); print "  · " version ": " $0 }')
  [ -z "$update_notes" ] && return 0
  echo "Lo que pide cada versión nueva (CHANGELOG del kit):"
  echo "$update_notes"
}

print_update_summary() {
  echo "Resumen: $COUNT_UPDATED actualizados · $COUNT_ADDED nuevos · $COUNT_TO_MERGE para combinar a mano."
  if [ -n "$MERGE_LIST" ]; then
    echo "Para combinar a mano: pasá a tu archivo lo que te sirva de cada .new y después borrá el .new."
    printf '%s' "$MERGE_LIST"
  fi
  print_update_notes
  echo "Siguiente paso: revisá con 'git diff' en el proyecto y commiteá, incluido docs/standards/.kit-manifest."
}
