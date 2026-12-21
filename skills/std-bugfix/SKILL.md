---
name: std-bugfix
description: Corrige un error en orden - reproducirlo, encontrar la causa, escribir un test que falle, corregir lo mínimo, verificar y revisar si dañó datos - como un hito propio. Usar cuando el usuario reporte un error, un 500, un dato incorrecto o algo que "no anda", o pida "arreglá esto".
---

# Corregir un error

Las normas son **`docs/standards/testing.md`**, **`workflow.md`** y **`operations.md`**. Esta skill no las copia: las aplica. Un error corregido sin test vuelve.

## 1. Reproducir

1. **Juntar los datos:** pasos exactos, qué se esperaba y qué pasó, entorno, versión desplegada, hora y el `request_id` si la pantalla lo mostró (`operations.md §3`).
2. **Mirar antes de tocar**, solo lectura:
   - los logs de esa petición, sin copiar datos personales a la respuesta;
   - la versión de la base del entorno (`stack.md §4`): muchos "errores" son una migración que falta;
   - si es un dato, qué hay en la base.
3. **Reproducirlo** en desarrollo o en una base descartable, nunca con datos de otra persona.
   - **Si no se reproduce, se dice.** No se corrige a ciegas: se pide el dato que falta, o se agrega un log que ayude la próxima vez.

## 2. Encontrar la causa

- **El caso más chico** que lo muestra.
- **La causa, no el síntoma.** Un `if` que tapa un valor nulo no corrige por qué llegó nulo.
- **¿Hay otros iguales?** Buscar el mismo patrón en el código. Si aparecen, entran en este hito o quedan anotados en el plan.

## 3. Test que falla

1. Escribir el test que reproduce el error, en el nivel donde vive la causa (`testing.md §1`): unitario si es una regla, de integración si es la API o la base.
2. **Correrlo y verlo fallar por el motivo correcto.** Un test que pasa antes de corregir no prueba nada.
3. Nombre según `testing.md §6`, que diga el caso: `test_baja_con_tareas_cerradas_se_permite`.
4. Solo datos sintéticos.

Si no se puede automatizar (algo visual, un proveedor externo), se describe la prueba manual en "Cómo se usa" y se dice por qué no hay test.

## 4. Corregir

- **Lo mínimo** que resuelve la causa. Sin refactor ni mejoras de paso: van en otro hito.
- Si la corrección cambia una regla de negocio, primero se actualiza la regla (`workflow.md §1`) y se confirma con la persona.

## 5. Verificar

- El test nuevo pasa, y también los del módulo, lint y tipos (`stack.md §4`).
- Si era un 500: que ahora responda con su `code` o que funcione, y que el log tenga el `request_id`.

## 6. Datos dañados

Si el error guardó datos incorrectos:
1. contar los registros afectados, por organización y por fecha, sin datos personales;
2. avisar a la persona responsable antes de proponer nada;
3. corregirlos con una migración o un script revisado, que deje motivo en la auditoría, como un paso aparte. Nunca a mano ni sin aprobación.

## 7. Cerrar

- Es un **hito** (`std-milestone`), con un código libre del plan.
- En el changelog: qué fallaba, desde cuándo si se sabe, la causa en palabras simples y "Cómo se usa" si cambia algo para quien usa el sistema.
- **Si está en producción y afecta a personas:** proponer el despliegue con `std-release` y anotar el incidente en `docs/runbook.md` (`operations.md §9`).
- **Responder** en corto: la causa, qué se corrigió, qué test lo cubre y qué **no** se verificó.
