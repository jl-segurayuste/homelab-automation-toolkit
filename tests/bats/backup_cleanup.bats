#!/usr/bin/env bats
# backups-local/scripts/backup_cleanup.sh: política de retención sobre un árbol de prueba.

setup() {
    SCRIPT="$BATS_TEST_DIRNAME/../../backups-local/scripts/backup_cleanup.sh"
    export BACKUP_DIR="$BATS_TEST_TMPDIR/backup" LVM_VG=""
    mkdir -p "$BACKUP_DIR"/{system/etc,home/incremental,vms/incremental,vms/full,logs}
    viejo() { touch -d "$1 days ago" "$2"; }
    touch "$BACKUP_DIR/system/etc/etc_backup_reciente.tar.gz"
    touch "$BACKUP_DIR/system/etc/etc_backup_viejo.tar.gz"; viejo 40 "$BACKUP_DIR/system/etc/etc_backup_viejo.tar.gz"
    mkdir "$BACKUP_DIR/home/incremental/"{nuevo,viejo}; viejo 20 "$BACKUP_DIR/home/incremental/viejo"
    mkdir "$BACKUP_DIR/vms/incremental/"{nuevo,viejo}; viejo 10 "$BACKUP_DIR/vms/incremental/viejo"
    # Copias completas con el nombre que pone backup_vms_full.sh: <disco>_<AAAAMMDD>.gz
    for f in web.qcow2_20261101 web.qcow2_20261201 web_db.qcow2_20261115 datos.img_20261001 datos.img_20261102; do
        touch "$BACKUP_DIR/vms/full/$f.gz"
    done
}

@test "borra lo antiguo y conserva lo reciente" {
    run bash "$SCRIPT"
    [ "$status" -eq 0 ]
    [ -f "$BACKUP_DIR/system/etc/etc_backup_reciente.tar.gz" ]
    [ ! -e "$BACKUP_DIR/system/etc/etc_backup_viejo.tar.gz" ]
    [ -d "$BACKUP_DIR/home/incremental/nuevo" ]
    [ ! -e "$BACKUP_DIR/home/incremental/viejo" ]
    [ -d "$BACKUP_DIR/vms/incremental/nuevo" ]
    [ ! -e "$BACKUP_DIR/vms/incremental/viejo" ]
}

@test "VMs completas: queda solo la última de cada disco, sin mezclar web con web_db" {
    run bash "$SCRIPT"
    [ "$status" -eq 0 ]
    run env LC_ALL=C ls "$BACKUP_DIR/vms/full"
    [ "$output" = $'datos.img_20261102.gz\nweb.qcow2_20261201.gz\nweb_db.qcow2_20261115.gz' ]
}

@test "DRY_RUN=1 no borra nada" {
    DRY_RUN=1 run bash "$SCRIPT"
    [ "$status" -eq 0 ]
    [[ "$output" == *"Se borraría: $BACKUP_DIR/vms/full/web.qcow2_20261101.gz"* ]]
    [ -f "$BACKUP_DIR/vms/full/web.qcow2_20261101.gz" ]
    [ -f "$BACKUP_DIR/system/etc/etc_backup_viejo.tar.gz" ]
}

@test "no falla si faltan carpetas" {
    rm -rf "${BACKUP_DIR:?}"/{vms,home}
    run bash "$SCRIPT"
    [ "$status" -eq 0 ]
}
