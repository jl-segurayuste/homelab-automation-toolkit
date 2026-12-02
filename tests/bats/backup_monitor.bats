#!/usr/bin/env bats
# backups-local/scripts/backup_monitor.sh

setup() {
    SCRIPT="$BATS_TEST_DIRNAME/../../backups-local/scripts/backup_monitor.sh"
    export BACKUP_DIR="$BATS_TEST_TMPDIR/backup"
    mkdir -p "$BACKUP_DIR"/{system/etc,logs}
}

@test "ÚLTIMOS BACKUPS solo enseña líneas con [OK] literal" {
    printf '%s\n' "lunes: [OK] /etc respaldado" "lunes: Iniciando copia de KVM" "lunes: [X] ERROR en home" > "$BACKUP_DIR/logs/backup.log"
    run bash "$SCRIPT"
    [[ "$output" == *"[OK] /etc respaldado"* ]]
    [[ "$output" != *"Iniciando copia de KVM"* ]]
}

@test "última copia de /etc íntegra: sale con 0" {
    tar -czf "$BACKUP_DIR/system/etc/etc_backup_20261201.tar.gz" -C "$BATS_TEST_TMPDIR" backup/logs
    run bash "$SCRIPT"
    [ "$status" -eq 0 ]
    [[ "$output" == *"[OK] Backup /etc íntegro"* ]]
}

@test "última copia de /etc corrupta: sale con 1" {
    echo "no es un tar" > "$BACKUP_DIR/system/etc/etc_backup_20261202.tar.gz"
    run bash "$SCRIPT"
    [ "$status" -eq 1 ]
    [[ "$output" == *"corrupto"* ]]
}
