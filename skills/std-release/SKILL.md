---
name: std-release
description: Prepara una versión para desplegar - qué incluye, controles en verde, orden de migraciones y configuración, backup, vuelta atrás, pasos de despliegue y verificación posterior - y deja el registro. El asistente prepara y verifica; la persona despliega. Usar cuando el usuario pida "publicar", "desplegar", "sacar una versión", "pasar a producción", "volver atrás" o antes del primer uso real del sistema.
---

# Preparar un despliegue

La norma es **`docs/standards/operations.md`** (§7 despliegue, §8 vuelta atrás). Los comandos están en `docs/standards/stack.md §4` y los datos de cada entorno, en `docs/runbook.md`. Esta skill no los copia: los aplica.

**El asistente no despliega, no corre migraciones en un entorno compartido, no crea etiquetas y no hace push por cuenta propia.** Entrega los pasos en orden y la persona los ejecuta o los autoriza uno por uno.

## Antes

1. **Delimitar la versión:** entorno de destino, versión desplegada hoy y hitos que entran (`git log <versión-actual>..HEAD --oneline` y el changelog). Si algún hito está a medias, avisar.
2. **Primer uso real del entorno:** recorrer la checklist de `operations.md §11` y confirmar el nivel de exigencia (`levels.md`). Lo que falte se informa antes de seguir.
3. **Controles:** suite completa, lint y tipos, CI en verde sobre ese mismo commit, rutina de dependencias (`std-dependency-audit`) y auditoría de seguridad, según el nivel. Si algo falla, no se sigue.
4. **Base de datos:**
   - comparar la versión del entorno (solo lectura) con la que necesita el código;
   - listar las migraciones que faltan, **en orden**;
   - revisar una por una si el código desplegado hoy sigue funcionando después de correrla. Si borra, renombra o vuelve obligatoria una columna en uso, frenar y partirla en pasos (`operations.md §7`);
   - avisar de las que pueden bloquear una tabla grande.
5. **Configuración:** comparar `.env.example` con el de la versión desplegada y listar las variables nuevas, por nombre y para qué sirven. Nunca pedir ni mostrar sus valores.
6. **Backup:** confirmar con la persona la fecha del último y de la última restauración probada. Si hay migraciones, uno nuevo justo antes.
7. **Vuelta atrás:** escribir los pasos concretos con la versión anterior. Si no se puede volver, decirlo de forma destacada: lo decide la persona.

## Entregar el plan

Un bloque corto y numerado, para seguir sin leer otra cosa:

1. qué cambia para quien usa el sistema;
2. los pasos en orden, con su comando: backup → variables → migraciones → código → verificación;
3. cómo volver atrás, y en qué casos hacerlo;
4. los riesgos, y si conviene avisar o elegir un horario.

**Versión:** `MAYOR.MENOR.PARCHE`. Parche si solo corrige, menor si agrega, mayor si obliga a hacer algo a quien lo usa. La etiqueta la crea la persona.

Esperar la confirmación antes de seguir.

## Después

1. **Verificar**, solo lectura: `ready`, la versión desplegada, la versión de la base y los errores de los primeros 15 minutos.
2. **Probar el flujo principal** con una organización de prueba, nunca con datos de otra persona.
3. **Si algo falla y hay personas afectadas:** proponer la vuelta atrás primero, e investigar después.
4. **Registrar:** la entrada en `docs/changelog.md` (versión, fecha, migraciones, comandos sin secretos, resultado) y las versiones de cada entorno en `docs/runbook.md` y `docs/current_stage.md`.
5. **Responder** en corto: qué se comprobó, qué **no**, y qué queda por mirar.
