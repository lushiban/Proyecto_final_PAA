# Decisión imprescindible — señal P/T

**¿Autorizar perfiles de alcance P y T diferenciados durante la negociación TLS en el mismo endpoint?** La variante preferida para revisión es ALPN. La especificación no selecciona ni registra un valor ALPN nuevo.

| Alternativa | Garantía y límite | Cambio |
| --- | --- | --- |
| Solo contextos TLS separados según confianza | Clasificación local útil. Mismos certificados y listener no prueban por sí solos qué alcance evaluó el otro extremo, particularmente en asimetría. | Sin cambio de red, insuficiente como gate remoto autónomo. |
| Perfiles P/T durante TLS | La selección autenticada se liga al handshake. Cada extremo solicita o selecciona T solo tras comprobar su registro persistente y los pins. Un par conforme declara su propia admisión, sin prueba remota directa de SQLite. Perfil ausente, discordante o P impide HTTP sensible. | Aprobar distinción en negociación del mismo endpoint, sin nuevos puertos ni rutas. |
| Confirmación autenticada mínima ligada al socket | Podría afirmar T antes de datos incluyendo en oculto, pero requiere una interacción autorizada concreta y semántica antirreplay. La sonda general actual no aplica. | Autorizar un mensaje mínimo o un ajuste de alcance de interacción. |

La candidata falla cerrado hasta disponer de evidencia autenticada de T para ese socket. Los demás pendientes son de validación técnica. [RFC 7301](https://www.rfc-editor.org/info/rfc7301/) · [Spikes](spikes-adr06.md).
