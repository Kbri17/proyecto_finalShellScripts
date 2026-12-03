#!/bin/bash
# =============================================================
# monitor_logs.sh - Deteccion de eventos criticos en logs
#
# Uso:
#   ./monitor_logs.sh [-f archivo] [-u umbral] [-n cantidad] [-h]
#
# Opciones:
#   -f archivo  log a analizar (por defecto logs_prueba/auth_ejemplo.log)
#   -u umbral   eventos criticos a partir de los cuales se alerta (def. 5)
#   -n cantidad cuantas IP mostrar en el ranking (def. 3)
#   -h          muestra esta ayuda
#
# Eventos criticos: "Failed password", "ERROR" y "CRITICAL".
# Salida:  0 = sin alerta | 1 = error de uso | 2 = alerta (criticos >= umbral)
# Genera:  reporte_logs.txt (sobrescribe) y alertas.log (agrega)
# =============================================================

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ARCHIVO="$DIR/logs_prueba/auth_ejemplo.log"
UMBRAL=5
TOP=3
REPORTE="$DIR/reporte_logs.txt"
ALERTAS="$DIR/alertas.log"

uso() { sed -n '3,16p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; }
error() { echo "ERROR: $1" >&2; exit 1; }

while getopts ":f:u:n:h" opt; do
    case "$opt" in
        f) ARCHIVO="$OPTARG" ;;
        u) UMBRAL="$OPTARG" ;;
        n) TOP="$OPTARG" ;;
        h) uso; exit 0 ;;
        :) error "la opcion -$OPTARG requiere un valor" ;;
        *) uso >&2; error "opcion desconocida -$OPTARG" ;;
    esac
done

[ -e "$ARCHIVO" ] || error "no existe el archivo '$ARCHIVO'"
[ -f "$ARCHIVO" ] || error "'$ARCHIVO' no es un archivo regular"
[ -r "$ARCHIVO" ] || error "sin permiso de lectura sobre '$ARCHIVO'"
[[ "$UMBRAL" =~ ^[0-9]+$ ]] && [ "$UMBRAL" -ge 1 ] || error "el umbral debe ser un entero mayor o igual a 1"
[[ "$TOP" =~ ^[0-9]+$ ]] && [ "$TOP" -ge 1 ] || error "la cantidad de IP (-n) debe ser un entero mayor o igual a 1"

# Una sola pasada con awk: cuenta eventos y registra las IP de los fallos
RESUMEN=$(awk '
    { total++ }
    /Failed password/        { fallos++; if (match($0, /[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+/)) ip[substr($0, RSTART, RLENGTH)]++ }
    /ERROR|CRITICAL/         { errores++ }
    /Accepted password/      { accesos++ }
    END {
        printf "TOTAL=%d\nFALLOS=%d\nERRORES=%d\nACCESOS=%d\n", total, fallos, errores, accesos
        for (i in ip) printf "IP %s %d\n", i, ip[i]
    }' "$ARCHIVO")

TOTAL=$(grep '^TOTAL=' <<< "$RESUMEN" | cut -d= -f2)
FALLOS=$(grep '^FALLOS=' <<< "$RESUMEN" | cut -d= -f2)
ERRORES=$(grep '^ERRORES=' <<< "$RESUMEN" | cut -d= -f2)
ACCESOS=$(grep '^ACCESOS=' <<< "$RESUMEN" | cut -d= -f2)
CRITICOS=$((FALLOS + ERRORES))

{
    echo "=========================================="
    echo "      REPORTE DE LOGS"
    echo "=========================================="
    echo "Archivo        : $ARCHIVO"
    echo "Fecha          : $(date '+%Y-%m-%d %H:%M:%S')"
    echo "Lineas leidas  : $TOTAL"
    echo "Accesos validos: $ACCESOS"
    echo "Fallos de login: $FALLOS"
    echo "Errores/Critic.: $ERRORES"
    echo "------------------------------------------"
    echo "IP con mas fallos de acceso:"
    grep '^IP ' <<< "$RESUMEN" | sort -k3 -nr | head -n "$TOP" | awk '{printf " %d. %-15s %s fallo(s)\n", NR, $2, $3}'
    echo "------------------------------------------"
    echo "Eventos criticos: $CRITICOS (umbral $UMBRAL)"
    if [ "$CRITICOS" -ge "$UMBRAL" ]; then
        echo "ESTADO: ALERTA"
    else
        echo "ESTADO: NORMAL"
    fi
    echo "=========================================="
} | tee "$REPORTE"

if [ "$CRITICOS" -ge "$UMBRAL" ]; then
    echo "$(date '+%Y-%m-%d %H:%M:%S') ALERTA: $CRITICOS eventos criticos en $ARCHIVO (umbral $UMBRAL)" >> "$ALERTAS"
    exit 2
fi
exit 0
