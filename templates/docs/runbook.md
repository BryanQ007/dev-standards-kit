# Guía de operación (runbook)

> Lo completa el proyecto (`docs/standards/operations.md`). Tiene que poder seguirla alguien que no desarrolló el sistema.
> **Sin secretos:** se anota dónde está cada credencial, nunca su valor (`<oculto>`).

## 1. Entornos

| Entorno | Dirección | Dónde corre | Versión desplegada | Versión de la base | Comprobado |
|---|---|---|---|---|---|
| Prueba | `<…>` | `<…>` | — | — | — |
| Producción | `<…>` | `<…>` | — | — | — |

- **Secretos:** `<gestor donde están y quién da acceso>`
- **Logs:** `<dónde se ven, y cuánto se guardan>`
- **Métricas y alertas:** `<dónde se ven>`

## 2. Responsables

| Tema | Rol o equipo | Cómo se avisa |
|---|---|---|
| Servicio caído | `<…>` | `<…>` |
| Decidir una restauración o una pérdida de datos | `<…>` | `<…>` |

## 3. Desplegar

Con el procedimiento `std-release`. Comandos de este proyecto, en orden:

1. `<…>`

## 4. Volver atrás

1. `<comando para desplegar la imagen anterior>`

## 5. Backups

| Dato | Valor |
|---|---|
| Cuánto se puede perder (RPO) | `<p. ej. 24 horas>` |
| Cuánto se puede tardar en volver (RTO) | `<p. ej. 4 horas>` |
| Base: frecuencia, lugar y retención | `<…>` |
| Archivos: frecuencia, lugar y retención | `<…>` |

**Restaurar, paso a paso:**

1. `<…>`

**Pruebas de restauración** (al menos cada tres meses):

| Fecha | Backup de | Cuánto tardó | Resultado |
|---|---|---|---|
| — | — | — | Todavía no se probó |

## 6. Qué hacer con cada alerta

| Alerta | Qué significa | Primer paso |
|---|---|---|
| `<…>` | `<…>` | `<…>` |

## 7. Incidentes

El más nuevo arriba. Sin datos personales ni nombres de personas.

<!--
### AAAA-MM-DD — título
- **Qué pasó y a quién afectó:**
- **Desde / hasta:**
- **Causa:**
- **Qué cambia para que no se repita:** (hito Hx.y)
-->
