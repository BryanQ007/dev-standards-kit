---
name: std-decision-record
description: Redacta una decisión técnica (ADR) en docs/decisions/ - contexto, opciones con pros y contras, recomendación, consecuencias y cuándo revisarla - y la deja propuesta para que la acepte la persona. Usar al elegir o cambiar una tecnología de stack.md, el armado de contenedores, una pieza de infraestructura o un contrato que otros consumen; cuando el usuario diga "decidamos", "registrá la decisión", "por qué usamos X" o "ADR"; o antes de apartarse de una norma de forma permanente.
---

# Registrar una decisión técnica

La norma es **`docs/standards/workflow.md §1.1`**. La plantilla está en `docs/decisions/0000-plantilla.md` (si falta, en `templates/docs/decisions/` del kit).

**El asistente redacta y recomienda; la persona decide.** Nunca marca una decisión como `aceptada` por su cuenta ni edita una aceptada.

## Procedimiento

1. **¿Ya está decidido?** Leer `docs/decisions/README.md` y buscar una decisión sobre el tema. Si hay una `aceptada`, respetarla. Si el pedido la contradice, avisarlo y proponer una nueva que la reemplace; nunca cambiarla en silencio.
2. **¿Hace falta?** Confirmar que el tema está en la lista de `workflow.md §1.1`. Si lo resuelve una norma, citar la norma y no escribir nada. Una decisión de producto o de negocio va en `business_rules.md`, no acá.
3. **Contexto:** leer `stack.md` (con el nivel de exigencia), las normas del área y lo que ya existe en el repo. Anotar hechos y restricciones, no la solución.
4. **Opciones:** al menos dos reales, más "seguir como está" cuando aplique. Para cada una, a favor y en contra con criterios concretos: costo, complejidad, cómo se prueba, cómo se opera, qué normas cumple y cuánto cuesta volver atrás. Si entra una dependencia o una imagen nueva: su fuente, si se mantiene y la antigüedad mínima (`security.md §8`).
5. **Recomendar** una opción con su motivo principal, en pocas líneas, y preguntar a la persona.
6. **Escribir** `docs/decisions/NNNN-titulo-corto.md` con el número siguiente libre (nunca uno usado, aunque esté descartado), en estado `propuesta`, y sumar su fila al índice.
7. **Cuando la persona decide:** pasarla a `aceptada` o `descartada`, con la fecha y el rol de quien decide. Si reemplaza a otra, en la vieja cambiar solo el estado (`reemplazada por NNNN`), también en el índice.
8. **Llevar las consecuencias a su lugar:** filas de `stack.md`, hitos en `docs/plan.md`, `docs/runbook.md` o la norma del proyecto. La decisión va en el mismo commit que el cambio que motiva, o sola en un commit de documentación si se decide antes de implementar.

## En un proyecto que ya existe

Las decisiones grandes ya tomadas (framework, base, armado, hosting) se registran como `aceptada`, con el contexto que se conozca. Lo que no se sabe se dice ("motivo original no documentado"): **no se inventa un porqué**.

## Errores comunes

- Escribirla después de que el código ya la impuso y sin opciones reales: es documentación de fachada.
- Editar una aceptada para que coincida con lo nuevo: se pierde por qué se cambió.
- Una sola decisión enorme ("arquitectura del sistema"): va una por elección concreta.
- Nombres de personas, secretos o datos reales en el texto.
