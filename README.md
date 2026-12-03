# Monitoreo de logs automatizado (Shell Scripting - Evaluación Final)

Conjunto de scripts en Bash que detecta eventos críticos en logs, archiva los antiguos y automatiza todo con cron.

## Problema

La revisión manual de logs es lenta y los eventos críticos (fallos de acceso, errores del sistema) se detectan tarde.

## Scripts

| Script | Función |
|---|---|
| `sistema.sh` | Chequeo de salud: disco de la raíz, memoria y CPU |
| `monitor_logs.sh` | Analiza un log con awk y alerta si los eventos críticos superan un umbral |
| `rotar_logs.sh` | Archiva y comprime logs con más de N días |
| `automatizar.sh` | Elige qué tareas y con qué frecuencia ejecutarlas con cron |

## Uso rápido

```bash
chmod +x *.sh
./sistema.sh
./monitor_logs.sh -u 5 -n 3
./rotar_logs.sh -n 7
./automatizar.sh --tareas sistema,logs
./automatizar.sh --cron
```

Cada script muestra su ayuda con `-h` (`--ayuda` en `automatizar.sh`), excepto `sistema.sh`, que solo recibe la ruta opcional del reporte.

## Códigos de salida de `monitor_logs.sh`

| Código | Significado |
|---|---|
| 0 | Sin alerta |
| 1 | Error de uso o de validación |
| 2 | Alerta: los eventos críticos alcanzan el umbral |

## Tecnologías

Bash, awk, sed, find, tar, cron, Git. Probado en Ubuntu 24.04.
