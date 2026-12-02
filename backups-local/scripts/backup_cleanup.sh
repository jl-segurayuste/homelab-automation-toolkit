#!/bin/bash
# backup_cleanup.sh - Retención de las copias locales.
#
# Política:
#   /etc                   30 días
#   /home (incrementales)  14 días
#   VMs incrementales       7 días
#   VMs completas          solo la más reciente de cada disco
#   Snapshots LVM           7 días
#   Logs                   60 días
#
# Variables de entorno:
#   BACKUP_DIR  raíz de las copias (por defecto /mnt/backup_local)
#   LVM_VG      grupo de volúmenes de los snapshots (por defecto vg_nvme; vacío = no tocarlos)
#   DRY_RUN=1   enseña lo que borraría sin borrar nada
#
# Sale con 1 si algún paso falla.

set -uo pipefail

BACKUP_DIR="${BACKUP_DIR:-/mnt/backup_local}"
LVM_VG="${LVM_VG-vg_nvme}"
DRY_RUN="${DRY_RUN:-0}"
LOG="${BACKUP_DIR}/logs/backup.log"
STATUS=0

mkdir -p "${BACKUP_DIR}/logs"

log() { echo "$(date): $*" | tee -a "${LOG}"; }

borrar() {
    # borrar RUTA...: respeta DRY_RUN
    if [ "${DRY_RUN}" = "1" ]; then
        printf 'Se borraría: %s\n' "$@"
    else
        rm -rf -- "$@" || STATUS=1
    fi
}

# borrar_antiguos DIR DIAS [find-args...]: borra lo que encaje y tenga más de DIAS días
borrar_antiguos() {
    local dir="$1" dias="$2"; shift 2
    [ -d "${dir}" ] || return 0
    local f
    while IFS= read -r -d '' f; do
        borrar "${f}"
    done < <(find "${dir}" -mindepth 1 "$@" -mtime +"${dias}" -print0)
}

log "Iniciando limpieza de backups antiguos..."

borrar_antiguos "${BACKUP_DIR}/system/etc" 30 -name '*.tar.gz'
log "[OK] Limpiados backups /etc >30 días"

borrar_antiguos "${BACKUP_DIR}/home/incremental" 14 -maxdepth 1 -type d
log "[OK] Limpiados backups /home >14 días"

borrar_antiguos "${BACKUP_DIR}/vms/incremental" 7 -maxdepth 1 -type d
log "[OK] Limpiados backups VMs incrementales >7 días"

# VMs completas: backup_vms_full.sh las guarda como <disco>_<AAAAMMDD>.gz
# (p. ej. web.qcow2_20261201.gz). Se agrupa por el nombre exacto del disco, para que
# las copias de «web.qcow2» no se mezclen con las de «web_db.qcow2».
if [ -d "${BACKUP_DIR}/vms/full" ]; then
    declare -A ultima=()
    copias=()
    for f in "${BACKUP_DIR}/vms/full"/*_[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9].gz; do
        [ -f "${f}" ] || continue
        nombre=$(basename "${f}")
        disco="${nombre%_*.gz}"
        fecha="${nombre##*_}"; fecha="${fecha%.gz}"
        copias+=("${disco}|${fecha}|${f}")
        if [[ -z "${ultima[${disco}]:-}" || "${fecha}" > "${ultima[${disco}]}" ]]; then
            ultima[${disco}]="${fecha}"
        fi
    done
    for c in "${copias[@]}"; do
        IFS='|' read -r disco fecha f <<< "${c}"
        [ "${fecha}" = "${ultima[${disco}]}" ] || borrar "${f}"
    done
fi
log "[OK] Limpiadas copias completas de VMs (se conserva la última de cada disco)"

# Snapshots LVM con fecha AAAAMMDD en el nombre
if [ -n "${LVM_VG}" ] && command -v lvs >/dev/null 2>&1; then
    hoy=$(date +%s)
    while read -r snap; do
        fecha=$(grep -oE '[0-9]{8}' <<< "${snap}" | head -1)
        [ -n "${fecha}" ] || continue
        dias=$(( (hoy - $(date -d "${fecha}" +%s)) / 86400 ))
        if [ "${dias}" -gt 7 ]; then
            if [ "${DRY_RUN}" = "1" ]; then
                echo "Se borraría el snapshot LVM: ${snap}"
                continue
            fi
            sudo umount "${BACKUP_DIR}/snapshots/lvm/${snap}" 2>/dev/null
            if sudo lvremove -f "/dev/${LVM_VG}/${snap}"; then
                log "[OK] Eliminado snapshot LVM: ${snap}"
            else
                log "[X] ERROR eliminando snapshot LVM: ${snap}"
                STATUS=1
            fi
        fi
    done < <(sudo lvs --noheadings -o lv_name "${LVM_VG}" 2>/dev/null | awk '/snap/ {print $1}')
fi

borrar_antiguos "${BACKUP_DIR}/logs" 60 -name '*.log'

if [ "${STATUS}" -eq 0 ]; then
    log "[OK] Limpieza completada"
else
    log "[X] Limpieza terminada con errores"
fi

df -h "${BACKUP_DIR}" | tail -1 | awk '{print "Espacio disponible: "$4}'
exit "${STATUS}"
