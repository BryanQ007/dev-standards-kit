# Áreas del proyecto: según lo que tiene (frontend, backend, base de datos, contenedores) se instalan sus normas,
# skills y reglas. El mapa está en areas.txt; lo que no figura ahí va siempre. Lo carga scripts/install.sh.

area_of_kit_path() {  # $1 = ruta en el kit (standards/x.md, skills/std-x, rules/…); vacío si va siempre
  tr -d '\r' < "$KIT_DIR/scripts/lib/areas.txt" | awk -v wanted="$1" '!/^#/ && $2 == wanted { print $1; exit }'
}

is_kit_path_selected() {  # ¿se instala $1 con las áreas elegidas?
  case ",$SELECTED_AREAS," in *",all,"*) return 0 ;; esac
  path_area=$(area_of_kit_path "$1")
  [ -z "$path_area" ] && return 0
  case ",$SELECTED_AREAS," in *",$path_area,"*) return 0 ;; *) return 1 ;; esac
}
