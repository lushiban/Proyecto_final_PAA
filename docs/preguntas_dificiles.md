# Preguntas difíciles y respuestas técnicas

> Todas las respuestas se basan en lo que el código y las evidencias muestran. Si no sabes algo, la respuesta correcta es "no lo hemos medido / queda para v1.0".

---

## A. Producto y arquitectura

**1. ¿Por qué HTTPS con certificado autofirmado? ¿No es inseguro?**
El usuario coteja la huella SHA-256 del certificado recibido por un canal independiente antes de conectar. La aplicación usa raíces confiables desactivadas y el certificado público importado como ancla. El SAN debe corresponder a la IP usada. La renovación y la revocación automáticas quedan fuera del MVP.

**2. ¿Por qué no mTLS si ambos lados son tuyos?**
mTLS autenticaría también al cliente con un certificado y requeriría provisión y gestión del material de confianza en ambos dispositivos. En el MVP, Android verifica el certificado de Windows, usa un token temporal para autorizar peticiones y el receptor decide por archivo. ADR-06 permanece abierto en el diseño histórico.

**3. ¿Por qué una sola transferencia a la vez?**
El producto resuelve el caso "pasa este archivo"; FIFO/concurrencia no está en los requisitos. Una sola transferencia simplifica la máquina de estados, el token y la puerta de publicación (`canPublish`). `SingleTransferCoordinator` rechaza ofertas con la transferencia ocupada.

**4. ¿Qué pasa si se cae la conexión a mitad?**
La transferencia queda en `interrupted` o `unconfirmed`. La escritura parcial está en `temp/receive-*` y **no se publica**: al arrancar, `cleanIncompleteAtStartup` la borra. No hay reanudación (no hay resume/checkpoint); se repite la transferencia.

**5. ¿Cuándo se considera éxito?**
No cuando se envían el 100 % de los bytes. Solo tras: recibir todo el contenido, verificar **tamaño == declarado** y **SHA-256 == ofertado**, publicar con `rename` sin sobrescritura y que el receptor envíe recibo con `status:'saved'`. La UI lo dice literalmente.

---

## B. Calidad y métricas

**6. La cobertura es 51,94 %. ¿No es baja?**
Sí, y lo reconozco. La media esconde que las piezas **de seguridad** están bien cubiertas (host 180 líneas, cliente, almacenamiento, dominio) y las pantallas no: `app_controller.dart` 11/205 y `main.dart` 88/227. Son pantallas y adaptadores de UI; su cobertura exige `flutter_test` de widgets, que es lo siguiente. No presento el número como prueba de calidad absoluta.

**7. ¿Los escenarios `.feature` son tests?**
No. Son especificación Gherkin y su cabecera lo declara: describen comportamiento, no se ejecutan automáticamente. Los 21 tests de `flutter test` sí se ejecutan.

**8. ¿Por qué solo 3 repeticiones en INV-L01?**
Codex usó tres repeticiones por variante y tamaño. Claude usó cinco en una réplica con otro intérprete y un subproceso por medición. Ambos observaron memoria Python acotada con streaming. La dispersión, la instrumentación y la caché limitan afirmaciones sobre tiempos. [Resultados](investigacion.md)

**9. ¿Qué mide "tasa media"?**
`bytes * 1e6 / duración_total` por transferencia en el historial: incluye consentimiento, transferencia, verificación y confirmación. No es la velocidad de red ni un benchmark; sirve para saber cuánto tardó la operación entera. Los dos equipos (20,362 s Android vs 9,022 s Windows) no son comparables entre sí por hardware distinto y lo dejo escrito así.

---

## C. MCP y agentes

**10. ¿Qué demuestra el MCP? Que el agente puede leer cualquier fichero?**
Acepta IDs del catálogo cerrado y opera sobre los archivos sintéticos registrados. Valida los tipos, rechaza escapes y enlaces y acota las lecturas. El cliente stdio confirmó que la paginación estricta rechaza booleanos, texto numérico y decimales integrales. [Contrato y límites](mcp_anexo.md)

**11. ¿Por qué el MCP está fuera del runtime del producto?**
Porque la app no debe exponer herramientas a un LLM en producción. El MCP sirve para diagnosticar y verificar la integridad de los artefactos de prueba; su diseño (solo lectura, confinado) es coherente con "el agente inspecciona, no opera el sistema".

**12. Dime tres errores reales del agente y cómo se corrigieron.**
La API anterior FastMCP se corrigió a MCPServer. Una firma no serializable se sustituyó por ToolResult de Pydantic. El oráculo de integridad se corrigió a la ruta real del fixture. El muestreo de memoria y el error de llamada Win32 fueron dos incidentes distintos. [Evaluación documentada](agentic_evaluacion.md)

**13. ¿Fue el agente autónomo? ¿Dónde estuvo el humano?**
El responsable fijó el alcance y autorizó H1 y el merge del PR #7. El SDK, el clasificador y CI aplicaron barreras automáticas. La evaluación conserva el enlace de cada decisión. [Bloque avanzado](bloque_avanzado.md)

**14. ¿Qué diferencia hay entre tu MCP y el del producto?**
El servidor recomendado tiene cinco herramientas para seis casos sintéticos. verify_file_integrity recibe case_id y file_id y compara ambos archivos. El mínimo conservado para reproducir el Paquete A recibe case_id y expected_sha256 para su caso demo. La configuración del proyecto registra el servidor de cinco herramientas. [Comparación](mcp.md)

---

## D. Seguridad y honestidad

**15. ¿SHA-256 protege de un archivo malicioso?**
SHA-256 permite detectar que el contenido recibido difiere de lo ofertado. El consentimiento permite decidir si se acepta el archivo. El sistema carece de análisis de malware.

**16. ¿Qué está pendiente y qué está aprobado?**
El PR #7 se integró con CI verde y aprobación humana. Se verificaron 21 pruebas Flutter, el MCP local y ambas mediciones INV-L01. La prueba física corresponde al Paquete A anterior. Quedan la repetición con el candidato, licencia, revisión externa y autorización de release. [Estado de entrega](entrega_final.md)

**17. ¿El CI corre en cada push?**
El workflow se dispara en pull_request. El último run comprobado del PR #7 fue 48131988112 sobre db893bc y ambos jobs concluyeron correctamente. [Run](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/48131988112)
