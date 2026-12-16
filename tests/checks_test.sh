#!/usr/bin/env sh
# Tests de templates/githooks/ (check_files.sh y pre-commit). Uso: sh tests/checks_test.sh
# Trabaja en un repositorio de git temporal, que se borra al terminar. Los secretos de prueba son inventados.
set -u

REPO_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
WORK_DIR=$(mktemp -d)
trap 'rm -rf "$WORK_DIR"' EXIT
PASSED=0
FAILED=0

check() {  # check "descripción" comando…
  check_name="$1"; shift
  if "$@" >/dev/null 2>&1; then PASSED=$((PASSED + 1)); echo "ok    $check_name"
  else FAILED=$((FAILED + 1)); echo "FALLA $check_name"; fi
}
not() { ! "$@"; }
run_checks() { sh .githooks/check_files.sh "$@" > "$WORK_DIR/output" 2>&1; }
output_has() { grep -qF -- "$1" "$WORK_DIR/output"; }
write_lines() { awk -v total="$1" 'BEGIN { for (n = 1; n <= total; n++) print "linea" }'; }
commit_all() { git add -A && git commit -q -m prueba; }

mkdir "$WORK_DIR/repo" && cd "$WORK_DIR/repo" || exit 1
git init -q . && git config user.name prueba && git config user.email prueba@example.invalid
git config core.autocrlf false
mkdir .githooks "con espacios"
cp "$REPO_DIR"/templates/githooks/* "$REPO_DIR/templates/githooks/.gitattributes" .githooks/
chmod +x .githooks/pre-commit
git add -A && git add --chmod=+x .githooks/pre-commit
git config core.hooksPath .githooks

check "los propios controles pasan" run_checks
write_lines 200 > justo.py; write_lines 300 > notas.md; echo "API_KEY=" > .env.example
check "acepta 200 líneas, documentos largos y .env.example" commit_all

write_lines 201 > "con espacios/módulo.ts"
check "un archivo sin agregar no cuenta" run_checks
check "el pre-commit frena un archivo de 201 líneas" not commit_all
check "con --staged lo detecta" not run_checks --staged
check "informa la ruta y el largo" output_has "con espacios/módulo.ts: 201 líneas"
git commit -q --no-verify -m heredado
check "--staged ignora lo que no está en stage" run_checks --staged
check "sin --staged revisa todo" not run_checks
printf '# heredado\nlines con espacios/*.ts\n' >> .githooks/exceptions.txt
check "una excepción con * lo permite" run_checks
git checkout -q -- .githooks/exceptions.txt; git rm -q "con espacios/módulo.ts"
check "permite borrar un archivo que no cumplía" commit_all

for forbidden_file in .env backend/.env.local package-lock.json certs/server.key; do
  mkdir -p "$(dirname -- "$forbidden_file")"; echo "x" > "$forbidden_file"; git add -f "$forbidden_file"
  check "rechaza $forbidden_file" not run_checks --staged
  git rm -qf --cached "$forbidden_file"; rm "$forbidden_file"
done

fake_token="ghp_$(write_lines 9 | tr -d '\n' | cut -c1-36)"
printf 'uno\ntoken = "%s"\n' "$fake_token" > config.py; git add config.py
check "rechaza un token" not run_checks --staged
check "informa el archivo y la línea" output_has "config.py:2: parece un secreto"
check "no muestra el secreto" not output_has "$fake_token"
echo "secret config.py" >> .githooks/exceptions.txt
check "una excepción permite un falso positivo" run_checks --staged
write_lines 201 >> config.py; git add config.py
check "la excepción vale solo para su control" not run_checks --staged
check "rechaza una opción desconocida" not run_checks --todo

echo ""
echo "$PASSED bien, $FAILED con fallas"
[ "$FAILED" -eq 0 ]
