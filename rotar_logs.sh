#!/bin/bash
# =============================================================
# rotar_logs.sh - Archiva y comprime logs antiguos
#
# Uso:
#   ./rotar_logs.sh [-d directorio] [-n dias] [-y] [-h]
#
# Opciones:
#   -d directorio  carpeta con los .log (por defecto logs_prueba)
#   -n dias        archiva los .log con mas de N dias (por defecto 7)
#   -y             no pide confirmacion (para usarlo desde cron)
#   -h             muestra esta ayuda
#
# Los logs se guardan en archivo/logs_FECHA.tar.gz y solo se borran
# los originales si el comprimido se creo correctamente.
# =============================================================

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CARPETA="$DIR/logs_prueba"
DIAS=7
CONFIRMAR=1

uso() { sed -n '3,16p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; }
error() { echo "ERROR: $1" >&2; exit 1; }

while getopts ":d:n:yh" opt; do
    case "$opt" in
        d) CARPETA="$OPTARG" ;;
        n) DIAS="$OPTARG" ;;
        y) CONFIRMAR=0 ;;
        h) uso; exit 0 ;;
        :) error "la opcion -$OPTARG requiere un valor" ;;
        *) uso >&2; error "opcion desconocida -$OPTARG" ;;
    esac
done

[ -d "$CARPETA" ] || error "no existe el directorio '$CARPETA'"
[ -r "$CARPETA" ] && [ -w "$CARPETA" ] || error "sin permisos sobre '$CARPETA'"
[[ "$DIAS" =~ ^[0-9]+$ ]] || error "los dias deben ser un entero"

mapfile -t VIEJOS < <(find "$CARPETA" -maxdepth 1 -type f -name '*.log' -mtime +"$DIAS")

if [ ${#VIEJOS[@]} -eq 0 ]; then
    echo "No hay logs con mas de $DIAS dias en $CARPETA."
    exit 0
fi

echo "Logs con mas de $DIAS dias:"
printf '  %s\n' "${VIEJOS[@]}"

if [ "$CONFIRMAR" -eq 1 ]; then
    read -r -p "Archivar y borrar estos ${#VIEJOS[@]} archivo(s)? (s/n): " r
    [[ "$r" == [sS] ]] || { echo "Operacion cancelada."; exit 0; }
fi

mkdir -p "$DIR/archivo" || error "no se pudo crear la carpeta archivo/"
DESTINO="$DIR/archivo/logs_$(date +%Y-%m-%d_%H%M%S).tar.gz"

if tar -czf "$DESTINO" "${VIEJOS[@]}" 2>/dev/null; then
    rm -f "${VIEJOS[@]}"
    echo "Archivados ${#VIEJOS[@]} log(s) en $DESTINO"
else
    rm -f "$DESTINO"
    error "fallo la compresion; no se borro ningun original"
fi
