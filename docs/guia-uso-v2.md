# Guía de uso — LocalDrop v2

## 1. Requisitos y preparación de red

- **Anfitrión**: Windows 11 x64 en red LAN IPv4 privada. Si el Firewall de Windows solicita autorización al iniciar el anfitrión, permite únicamente redes privadas.
- **Cliente**: Android 10 o superior (API 29+) en la misma subred IPv4 privada.
- **Integración opcional en Windows ("Enviar a")**: en la pestaña **Transferencias**, activa o desactiva el interruptor **Integrar en Enviar a de Windows**, o usa manualmente por usuario los scripts `tools/windows/register_sendto.ps1` y `tools/windows/unregister_sendto.ps1` sin tocar archivos recibidos.

## 2. Emparejar dispositivos (Dispositivos)

1. **Windows**: elige la interfaz IPv4 LAN y el puerto (por defecto `45455`), y pulsa **Iniciar anfitrión**. El anfitrión inicia HTTPS (`/localdrop/v2` y compatibilidad `/lite/v1`) y anuncia su presencia por DNS-SD sin otorgar confianza.
2. **QR (recomendado)**: en Windows pulsa **Mostrar QR** (visible 90 s). En Android pulsa **Escanear QR**, acepta el permiso de cámara si se solicita y verifica en el diálogo que la pantalla corresponda al PC deseado.
3. **Alternativa manual**: exporta el certificado público PEM desde Windows, impórtalo en Android, compara la huella SHA-256 por otro medio, marca la confirmación e introduce IPv4, puerto y token.
4. **Modo compatible `/lite/v1`**: actívalo antes de conectar solo si necesitas operar contra un binario v1 (límite 50 MiB, sin bloques ni recuperación).
5. **Estado de conexión en tiempo real**: tras emparejar, ambas pantallas distinguen entre **Conectado en línea** (canal activo con heartbeat cada 5 s / detección en ≤15 s) y **Vinculado (sin conexión)** si se pierde temporalmente la red (recuperándose automáticamente al volver con la misma sesión). Si el anfitrión se reinicia o la sesión caduca (`401`), la aplicación avisa para volver a emparejar sin mostrar conexión falsa.

## 3. Enviar, recibir y usar la cola (Transferencias)

- **Elegir un archivo**: usa **Elegir un archivo (hasta 10 GiB)** o añade múltiples elementos con **Añadir varios a la cola (máx. 100)**.
- **Compartir desde Android**: al usar *Compartir* desde otra app (1 o varios archivos, con la app abierta o cerrada), LocalDrop copia temporalmente los `content://` válidos a su bandeja interna e informa individualmente cualquier elemento bloqueado o carpeta no admitida. **Ningún envío comienza solo.**
- **Arrastrar y Enviar a en Windows**: al arrastrar archivos a la ventana o elegir **Enviar a → LocalDrop**, si ya existe una instancia abierta del mismo usuario, los archivos pasan a su cola sin abrir una segunda instancia ni ejecutar comandos.
- **Consentimiento y bloques**: prepara el siguiente elemento de la cola, pulsa **Ofrecer / Enviar** y el receptor debe aceptar explícitamente antes de transferir bloques de 2 MiB.
- **Pausa, espacio y recuperación**: puedes pausar una transferencia en curso; al reconectar (o tras reiniciar dentro de la ventana de expiración), el bloque de **Operaciones recuperables** permite reanudar o descartar liberando temporales privados. Si la aplicación se reinició con elementos en cola, deberás confirmar explícitamente su continuación.

## 4. Historial y exportación (Historial)

- Cada operación completada, cancelada, rechazada o expirada registra estado, dirección, tamaño, SHA-256, duración y tasa media.
- En Android/Windows, **Exportar copia** guarda una copia mediante el selector del sistema sin mover los datos internos.
- En Windows, **Mostrar en el Explorador** abre el Explorador de archivos seleccionando el archivo recibido.

## 5. Limitaciones conocidas

- No admite transferencia directa de carpetas (se rechazan con aviso individual), mTLS, transferencia simultánea múltiple ni ejecución permanente en segundo plano.
- Las pruebas físicas de laboratorio en teléfonos/redes reales, la suspensión física del sistema operativo durante copias grandes y la firma de distribución siguen pendientes de validación presencial por el titular.
