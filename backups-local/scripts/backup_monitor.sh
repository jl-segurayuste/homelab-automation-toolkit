#!/bin/bash
# backup_monitor.sh - Estado del sistema de backup (espacio, tamaños, últimas copias, snapshots).
# BACKUP_DIR: raíz de las copias (por defecto /mnt/backup_local). Sale con 1 si la última copia
# de /etc está corrupta.

BACKUP_DIR="${BACKUP_DIR:-/mnt/backup_local}"
STATUS=0   # != 0 si algo falla: quien lo lance (cron, monitorización) se entera
LOG="${BACKUP_DIR}/logs/backup.log"

echo "========================================"
echo "ESTADO DEL SISTEMA DE BACKUP"
echo "Fecha: $(date)"
echo "========================================"

# Espacio usado/disponible
echo ""
echo " ESPACIO EN DISCO:"
df -h "${BACKUP_DIR}" | tail -1 | awk '{print "Usado: "$3" / "$2" ("$5")"}'

# Tamaño por categoría
echo ""
echo " TAMAÑO POR CATEGORÍA:"
du -sh "${BACKUP_DIR}"/system 2>/dev/null | awk '{print "Sistema:  "$1}'
du -sh "${BACKUP_DIR}"/home 2>/dev/null | awk '{print "Home:     "$1}'
du -sh "${BACKUP_DIR}"/vms 2>/dev/null | awk '{print "VMs:      "$1}'
du -sh "${BACKUP_DIR}"/snapshots 2>/dev/null | awk '{print "Snapshots:"$1}'

# Último backup exitoso
echo ""
echo " ÚLTIMOS BACKUPS:"
# -F: sin él, "[OK]" es una clase de caracteres y casaba cualquier línea con una O o una K
tail -20 "${LOG}" 2>/dev/null | grep -F "[OK]" | tail -5

# Snapshots LVM activos
echo ""
echo " SNAPSHOTS LVM ACTIVOS:"
if command -v lvs >/dev/null 2>&1; then
    sudo lvs 2>/dev/null | grep snap || echo "Ninguno"
else
    echo "lvm2 no instalado"
fi

# Advertencias de espacio
USAGE=$(df "${BACKUP_DIR}" | tail -1 | awk '{print $5}' | sed 's/%//')
if [ "${USAGE:-0}" -gt 80 ]; then
    echo ""
    echo "[!]  ADVERTENCIA: Partición de backup al ${USAGE}%"
    echo "   Considera limpiar backups antiguos"
fi

# Verificar integridad del último backup
echo ""
echo " VERIFICACIÓN DE INTEGRIDAD:"
LATEST_ETC=$(ls -t "${BACKUP_DIR}"/system/etc/etc_backup_*.tar.gz 2>/dev/null | head -1)
if [ -f "${LATEST_ETC}" ]; then
    if tar -tzf "${LATEST_ETC}" >/dev/null 2>&1; then
        echo "[OK] Backup /etc íntegro"
    else
        echo "[X] ERROR: Backup /etc corrupto"
        STATUS=1
    fi
fi

echo ""
echo "========================================"
exit "$STATUS"
