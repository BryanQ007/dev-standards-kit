# Normas de operación

> **Aplica a:** todo lo que corre fuera del equipo de quien programa. Con qué se implementa (hosting, logs, métricas, backups) está en [stack.md](stack.md); los datos concretos de cada entorno, en `docs/runbook.md`. Qué pide cada nivel de exigencia: [levels.md §2](levels.md).
> Relacionadas: [backend.md](backend.md) · [database.md §9](database.md) · [security.md](security.md) · procedimiento `std-release`

La meta es poder responder tres preguntas sin adivinar: **¿anda?, ¿qué pasó?, ¿cómo vuelvo atrás?**

## 1. Estado del servicio

- **`GET /health/live`:** el proceso responde. No consulta nada externo: si falla, se reinicia el contenedor.
- **`GET /health/ready`:** puede atender, es decir, llega a la base y la base está en la versión de migración que el código espera. Si falla, no recibe tráfico, pero no se reinicia.
- Una integración externa caída **no** hace fallar `ready`: esa capacidad responde su error y el resto sigue andando.
- Son públicos y solo dicen `ok` o `error`. El detalle (versiones, hosts, mensajes) va al log.
- El worker y los jobs también tienen control: registran su última corrida correcta (§5).

## 2. Logs

- **Un evento por línea, en JSON, a la salida estándar.** La aplicación no escribe archivos ni los rota: lo hace la plataforma.
- **Campos fijos:** `timestamp` (UTC, ISO 8601), `level`, `event` (nombre estable, `project_created`), `request_id`, `organization_id`, `user_id` (el id, nunca el nombre ni el correo), y en las peticiones `method`, `route`, `status` y `duration_ms`.
  - `route` es la plantilla (`/projects/{id}`), no la URL: los parámetros pueden traer datos personales o tokens.

| Nivel | Cuándo |
|---|---|
| `error` | Algo falló y alguien tiene que mirarlo |
| `warning` | Salió mal, pero el sistema se arregló solo (un reintento, un proveedor lento) |
| `info` | Lo que importa del negocio y cada petición |
| `debug` | Solo en desarrollo |

- Una regla de negocio rechazada (4xx) es `info`, no `error`: si no, los errores de verdad se pierden entre el ruido.
- **Nunca en un log:** secretos, tokens, cabeceras de autorización, cuerpos de peticiones o respuestas, datos personales, destinos ni contenido de mensajes ([security.md](security.md), [architecture.md §7](architecture.md)).
- La **retención** se define y se anota en el runbook. Los logs no reemplazan a la auditoría, que vive en la base.

## 3. Seguir una petición: `request_id`

1. Un middleware toma la cabecera `X-Request-Id` si tiene formato de UUID; si no, genera uno. Nunca se copia al log un valor sin validar.
2. Va en **todos** los logs de esa petición y vuelve en la misma cabecera de la respuesta.
3. Se propaga: en las llamadas a otros servicios y en el evento del outbox, para que el worker siga el mismo hilo.
4. Ante un error inesperado, la pantalla muestra ese código ("Si sigue pasando, avisanos con este código"), así soporte lo encuentra sin pedir capturas.

**Errores no previstos:** el handler global registra la excepción completa con su `request_id` y responde 500 con `code: "internal_error"` y un mensaje genérico. El detalle técnico nunca llega al usuario.

## 4. Métricas y alertas

**Lo mínimo que se mide:**
- por endpoint: cantidad, porcentaje de 5xx y duración (p95);
- de la base: conexiones usadas, espacio y consultas más lentas;
- del outbox y los jobs: pendientes, antigüedad del más viejo y última corrida correcta;
- vencimientos: certificado y dominio.

**Las alertas:**
- avisan de lo que **nota una persona** (no responde, muchos 5xx, cola trabada, backup que no corrió), no de cada pico de CPU;
- tienen una persona responsable y un paso concreto en el runbook;
- una que se ignora seguido se ajusta o se borra.

Al menos un control corre **desde afuera**: si se cae el servidor entero, sus propias alertas no salen.

## 5. Tareas programadas y workers

- **Idempotentes:** correr dos veces da el mismo resultado.
- **Una sola a la vez:** un bloqueo en la base evita que dos instancias hagan lo mismo.
- Registran inicio, fin, cantidad procesada y errores. Si una fila falla, sigue con las demás y lo informa.
- **Al apagarse**, la aplicación deja de tomar trabajo, termina lo que está haciendo y recién ahí se cierra.

## 6. Backups

**Un backup que nunca se restauró no cuenta como backup.**

- **Qué:** la base **y** los archivos subidos. Los secretos se guardan aparte, en su gestor.
- **Cuánto se puede perder y cuánto se puede tardar en volver** (RPO y RTO): lo decide la persona responsable del negocio, se anota en el runbook y de ahí sale la frecuencia.
- **Dónde:** en otro lugar que la base, con otras credenciales y cifrado. La credencial de la aplicación no puede borrarlos.
- **Automático**, con una alerta si falta uno.
- **Prueba de restauración:** al menos cada tres meses y antes del primer uso real:
  1. se restaura en un entorno aislado;
  2. se comprueban la versión de la base, la cantidad de registros de las tablas principales y que un archivo abra;
  3. se anota en el runbook la fecha, cuánto tardó y el resultado;
  4. se borra la copia.
- **Un backup tiene datos reales:** lleva los mismos cuidados que producción. Nunca se restaura en el equipo de una persona ni se usa como datos de desarrollo.

## 7. Despliegue

- **Se construye una sola vez:** la misma imagen, identificada por versión o commit (nunca `latest`), pasa por prueba y después por producción. Lo que cambia es la configuración.
- **Solo se despliega lo que está en la rama estable** con los controles en verde. Nada se edita a mano en el servidor.
- **La configuración va antes que el código:** toda variable nueva se carga en el entorno antes de desplegar.
- **La base cambia en pasos compatibles** (agregar → migrar → quitar), para que la versión anterior del código siga funcionando:

  | Paso | Versión | Qué hace |
  |---|---|---|
  | 1. Agregar | N | Columna o tabla nueva, sin obligar a usarla. El código escribe en las dos |
  | 2. Migrar | N | Copia los datos viejos y comprueba que coincidan |
  | 3. Usar | N+1 | El código lee y escribe solo la nueva |
  | 4. Quitar | N+2 | Se elimina la vieja, cuando ya no hace falta volver a N |

  Renombrar o borrar una columna en un solo paso deja sin vuelta atrás.
- **Después de desplegar** se comprueba `ready`, la versión de la base, el flujo principal con una organización de prueba, y los errores durante los primeros 15 minutos.
- **Queda registrado** en el changelog: versión, fecha, migraciones y resultado.

## 8. Vuelta atrás

- **Antes de desplegar se sabe cómo volver.** Si no hay vuelta atrás, se dice y lo decide la persona responsable.
- **El código** vuelve desplegando la imagen anterior, que se conserva.
- **La base va hacia adelante:** en un entorno con datos reales no se corre la bajada de una migración, porque puede borrar lo cargado desde entonces. Con cambios compatibles (§7) no hace falta tocarla; si hay que corregir algo, va en una migración nueva.
- **Restaurar un backup es el último recurso:** se pierde todo lo posterior. Lo decide la persona responsable, con esa pérdida a la vista.
- **Primero se vuelve atrás y después se investiga**, si hay personas afectadas.

## 9. Incidentes

1. **Frenar el daño:** volver atrás o apagar la función que falla.
2. **Avisar** a quienes lo usan qué pasa y cuándo hay novedades.
3. **Guardar la evidencia** (logs, hora, `request_id`) antes de reiniciar o limpiar.
4. **Corregir**, con un test que falle sin la corrección.
5. **Anotarlo** en el runbook: qué pasó, desde cuándo, a quién afectó, la causa y qué cambia para que no se repita. Se buscan causas, no culpables.

Si hubo acceso indebido a datos o se filtró un secreto: se revoca el secreto enseguida y se avisa a la persona responsable, que define los avisos que correspondan por ley.

## 10. Asistentes de IA

- **No despliegan, no vuelven atrás, no restauran backups y no corren migraciones** en un entorno compartido por cuenta propia. Preparan los pasos y la persona los ejecuta o los autoriza uno por uno.
- Leen los logs sin copiar datos personales a la respuesta, al changelog ni a un servicio externo.

## 11. Checklist antes del primer uso real

- [ ] `live` y `ready` responden, y la plataforma los usa.
- [ ] Los logs salen en JSON, con `request_id`, y se revisó que no lleven datos personales ni secretos.
- [ ] Un 500 muestra el código de la petición y nunca el detalle técnico.
- [ ] Hay backup automático de la base y los archivos, y **se restauró uno** con éxito.
- [ ] RPO y RTO definidos por la persona responsable.
- [ ] Se probó volver a la versión anterior.
- [ ] Hay alertas con responsable, y al menos un control externo.
- [ ] `docs/runbook.md` está completo, y otra persona puede seguirlo.
