# Perfil X.509 de diseño

Hoja X.509 v3 autofirmada no CA, P-256 de curva nombrada y ECDSA/SHA-256 con parámetros de firma ausentes. Serial positivo, único por emisor y máximo 20 octetos. Sujeto no vacío. basicConstraints crítico CA=false, keyUsage crítico digitalSignature, doble EKU serverAuth/clientAuth y SAN DNS única no críticos. Rechazar otros campos de extensión, duplicados y críticas desconocidas. Verificar autoemisión, autofirma, perfil y pin exacto incluso cuando una biblioteca confíe normalmente en la hoja.

Nombre lógico derivado del UUID esperado, SAN exacta, SNI y Host de esa autoridad, conexión directa a IPv4 LAN, sin CN ni DNS público. Pin SHA-256 hex minúsculo del DER completo de la hoja. DER distinto con misma clave exige nuevo emparejamiento. UTC fiable de emisión como notBefore, notAfter 365 días después y autorización solo en el intervalo semiabierto. Revalidar socket reutilizado y cortar al expirar.

[Seguridad §4](../../docs/seguridad.md#4-alternativas-de-diseño-criptográfico) · [RFC 5280](https://www.rfc-editor.org/info/rfc5280/) · [RFC 5480](https://www.rfc-editor.org/info/rfc5480/) · [RFC 9525](https://www.rfc-editor.org/info/rfc9525/)
