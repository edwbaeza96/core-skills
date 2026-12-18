# La oferta de cierre

Paso 8 de la skill `deterministify` (`SKILL.md` de esta carpeta). Cuando una regla hace cumplir una convención, su documentación solo tiene que decir lo que la regla no puede: el porqué. Ofrece dejar cada convención aplicada documentada de la misma forma, dentro de `AGENTS.md` § Invariantes (o junto a su requirement en `openspec/specs/`, si ya vive ahí). No crees `docs/` ni otro archivo de convenciones, y no agregues secciones a `AGENTS.md`.

```markdown
- <qué exige, en una oración>. <Por qué, si se conoce.>
  Enforced by: <herramienta> · <regla>
```

Envía un solo mensaje, en texto plano y en español, con las partes que apliquen:

1. **Podar**, para las convenciones escritas que hiciste cumplir: reduce a esa forma solo las declaraciones que una regla probada ahora hace cumplir en todo su alcance. Una declaración cuya línea dice `(only in <área>)` se queda como está: las otras áreas todavía necesitan su guía. La regla tiene el cómo, así que se van sus ejemplos y notas de cumplimiento. Todo lo demás del documento se queda: las declaraciones omitidas, las excepciones, la guía que ninguna regla reemplaza. Si un bullet mezcla una parte aplicada con otras que ninguna regla verifica, `Enforced by:` cita solo la parte aplicada y el resto queda marcado `No verificable por regla: <por qué>`. Lista los documentos y lo que sale de cada uno.
2. **Documentar**, para las convenciones extraídas que hiciste cumplir: escribe esa forma para cada una en `AGENTS.md` § Invariantes, solo si cumple el criterio de esa sección (si se rompe, rompe producción o un contrato). Si no lo cumple, la regla, su mensaje y el comentario junto a ella son su documentación: no la agregues a `AGENTS.md` y dilo en la oferta. Toma el porqué del repo (mensajes de commit, PRs, comentarios). Donde no diga nada, muestra la oración que escribirías y pide el porqué en una línea. El porqué es opcional: sin respuesta, documenta la convención sin él. Antes de escribir, confirma que `AGENTS.md` sigue en 500 líneas o menos; si no entra, dilo.
3. **Hook**, cuando ningún hook hace lint de los archivos cambiados antes de un commit: propón el comando que hace lint solo de esos archivos y el hook que lo corre, con la herramienta de hooks que ya tenga el repo. Es solo una oferta: no instales ni actives nada sin un sí explícito. El linter completo sigue en el comando de verificación y en CI.

Cierra con: "Responde `sí` para aceptar todo, o dime qué números cambiar u omitir."

Prepara lo que el usuario acepte como cambios separados (la documentación en uno, el hook en otro), cada uno con su mensaje de commit sugerido en el formato `type(TICKET): short description`. No hagas commit.
