#!/bin/sh
# Controla los archivos versionados contra las normas del proyecto (docs/standards/). Lo usan el pre-commit y CI.
#   sh .githooks/check_files.sh            todos los archivos versionados
#   sh .githooks/check_files.sh --staged   solo los que están en stage
# 1. Ningún archivo de código supera 200 líneas.
# 2. Sin .env, claves ni lockfiles de npm (security.md §1 y §8).
# 3. Sin secretos con formato conocido. Es una red más, no una garantía: no detecta cualquier contraseña.
# Mira lo que se va a commitear (el índice de git), no lo que está sin agregar. Excepciones: .githooks/exceptions.txt
set -eu
cd "$(git rev-parse --show-toplevel)"

MAX_LINES=200
EXCEPTIONS_FILE=".githooks/exceptions.txt"
NEWLINE='
'
IS_STAGED_ONLY=0
STAGED_FILES=""
case "${1:-}" in
  "") ;;
  --staged)
    IS_STAGED_ONLY=1
    STAGED_FILES=$(git -c core.quotePath=false diff --cached --name-only --diff-filter=d --no-renames) ;;
  *) echo "Opción desconocida: $1 (la única es --staged)" >&2; exit 2 ;;
esac

is_in_scope() {
  [ "$IS_STAGED_ONLY" -eq 0 ] && return 0
  case "$NEWLINE$STAGED_FILES$NEWLINE" in *"$NEWLINE$1$NEWLINE"*) return 0 ;; *) return 1 ;; esac
}

is_exception() {  # $1 = control, $2 = ruta
  [ -f "$EXCEPTIONS_FILE" ] || return 1
  while IFS=' ' read -r exception_check exception_path || [ -n "$exception_check" ]; do
    [ "$exception_check" = "$1" ] || continue
    # shellcheck disable=SC2254  # sin comillas a propósito: la ruta de la excepción acepta *
    case "$2" in $exception_path) return 0 ;; esac
  done < "$EXCEPTIONS_FILE"
  return 1
}

report() {  # $1 = control, $2 = ruta, $3 = ubicación que se muestra, $4 = motivo
  if is_in_scope "$2" && ! is_exception "$1" "$2"; then echo "  ✗ $3: $4"; fi
}

search_index() {  # git grep devuelve 1 cuando no encuentra nada: eso no es un error
  git -c core.quotePath=false grep --cached --no-color -I "$@" || [ $? -eq 1 ]
}

check_lines() {
  line_counts=$(search_index -c '' -- '*.ts' '*.tsx' '*.js' '*.jsx' '*.mjs' '*.cjs' '*.vue' '*.svelte' '*.py' \
    '*.java' '*.kt' '*.go' '*.php' '*.cs' '*.rb' '*.rs' '*.dart' '*.css' '*.scss' '*.sh' '*.ps1' \
    ':!*.d.ts' ':!*.min.js' ':!*.min.css' ':!*.generated.*')
  echo "$line_counts" | awk -F: -v max="$MAX_LINES" '$NF > max' | while IFS= read -r line_count; do
    report lines "${line_count%:*}" "${line_count%:*}" "${line_count##*:} líneas (máximo $MAX_LINES)"
  done
}

check_forbidden_files() {
  git -c core.quotePath=false ls-files |
    grep -E '(^|/)(\.env(\.[^/]*)?|package-lock\.json|npm-shrinkwrap\.json|id_(rsa|ed25519)|[^/]+\.(pem|key|p12|pfx))$' |
    grep -vE '\.(example|sample|template)$' | while IFS= read -r forbidden_file; do
      case "$forbidden_file" in
        *package-lock.json|*npm-shrinkwrap.json) report file "$forbidden_file" "$forbidden_file" "el proyecto usa pnpm" ;;
        *) report file "$forbidden_file" "$forbidden_file" "no se versiona: puede tener secretos" ;;
      esac
    done
}

check_secrets() {  # nunca muestra el contenido: solo el archivo y la línea
  secret_pattern='-----BEGIN ([A-Z]+ )*PRIVATE KEY-----'
  secret_pattern="$secret_pattern|AKIA[0-9A-Z]{16}|AIza[A-Za-z0-9_-]{35}"
  secret_pattern="$secret_pattern|gh[pousr]_[A-Za-z0-9]{36}|github_pat_[A-Za-z0-9_]{50}|glpat-[A-Za-z0-9_-]{20}"
  secret_pattern="$secret_pattern|sk-(ant|proj)-[A-Za-z0-9_-]{20}|[sr]k_live_[A-Za-z0-9]{20}"
  secret_pattern="$secret_pattern|xox[abprs]-[A-Za-z0-9-]{10}|npm_[A-Za-z0-9]{36}"
  secret_matches=$(search_index -n -E -e "$secret_pattern")
  [ -n "$secret_matches" ] || return 0
  echo "$secret_matches" | cut -d: -f1,2 | while IFS= read -r secret_location; do
    report secret "${secret_location%:*}" "$secret_location" "parece un secreto"
  done
}

problems=$(check_lines; check_forbidden_files; check_secrets)
if [ -n "$problems" ]; then
  echo "Hay archivos que no cumplen las normas (docs/standards/):"
  echo "$problems"
  echo "Corregilos, o anotá la excepción con su motivo en $EXCEPTIONS_FILE."
  echo "Si un secreto ya se subió, no alcanza con borrarlo: hay que revocarlo."
  exit 1
fi
echo "Archivos: bien."
