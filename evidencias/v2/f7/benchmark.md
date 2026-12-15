# Benchmark Fase 7 — Tamaño de bloque (loopback local)

> [!IMPORTANT]
> Medición ejecutada sobre loopback IPv4 local en `"Windows 11 Home Single Language" 10.0 (Build 26200)` con carga sintética determinista de 8 MiB (5 repeticiones por variante). No sustituye mediciones sobre red Wi-Fi LAN física Android ↔ Windows.

- **Carga útil**: 8388608 bytes (8 MiB)
- **Repeticiones**: 5 por tamaño de bloque
- **Retransmisiones**: 0 bytes (loopback sin pérdida)
- **Pico maxRss del proceso**: 260153344 bytes
- **Decisión regla T7.2.4 (umbral >= 10 % sobre mediana)**: Mantener 2 MiB (valor por defecto)

| Bloque | Bloques | Prep mediana (ms) | Red mediana (ms) | Verif mediana (ms) | Confirm mediana (ms) | Total mediana (ms) | Rango [min..max] (ms) | IQR (ms) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- | ---: |
| 256 KiB | 32 | 265.73 | 1288.64 | 104.56 | 213.02 | 1850.55 | [1820.66..2064.02] | 220.25 |
| 1 MiB | 8 | 222.68 | 1020.22 | 84.95 | 188.24 | 1546.02 | [1381.4..1781.09] | 155.27 |
| 2 MiB | 4 | 212.78 | 904.17 | 81.56 | 180.24 | 1417.42 | [1369.74..1542.18] | 132.19 |
