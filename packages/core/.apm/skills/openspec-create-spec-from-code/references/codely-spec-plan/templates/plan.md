---
name: "<!-- nombre del cambio -->"
description: "<!-- una frase -->"
created_at: "<!-- YYYY-MM-DDTHH:MM:SSZ -->"
---

# <!-- Título del plan -->

## Objetivo

<!-- 1-3 frases: qué se construye y por qué importa -->

## Decisiones

- <!-- elección o supuesto (en lugar de <alternativa descartada>, cuando no sea obvia) -->
- Fuera de alcance: <!-- lo que este cambio no hace -->

## Fases

### Fase 1: <!-- rebanada vertical -->

<!-- Qué entrega esta fase -->

**Contratos**

```<!-- lenguaje del proyecto -->
<!-- Tipo de contrato, como comentario -->
<!-- firma -->
```

**Tests**

- `<!-- suite de tests -->`: <!-- comportamientos que cubre -->

- [ ] <!-- tarea -->
- [ ] Ejecuta el comando de verificación del repo (`AGENTS.md` § Comandos; skill `verify`) y revisa el comportamiento de la fase en la app corriendo localmente, sin recursos remotos. Corrige lo que falle.

## Siguiente paso

Ejecuta `/openspec-apply-change` (o `/opsx:apply`, según cómo esté instalado OpenSpec) para implementar la primera fase.
