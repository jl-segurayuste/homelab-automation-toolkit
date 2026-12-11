# backups-local — copias de seguridad locales por niveles

Suite de scripts para **backup local** de un host Linux sobre una partición/disco dedicado
(`/mnt/backup_local` por defecto), orquestada por un script maestro y pensada para `cron`.
Complementa la sección [`../backups`](../backups) (restic/BorgBackup cifrado): aquí el enfoque
es `rsync`/`tar` local, snapshots LVM e imágenes de VMs.

> Ajusta las rutas del inicio de cada script a tu entorno. No hay datos reales: el correo de
> alertas es un placeholder (`tu-email@ejemplo.com`) y las rutas/volúmenes son de ejemplo.

## Scripts

| Script | Función |
|--------|---------|
| `backup_master.sh` | Orquesta el resto, cuenta errores y envía un reporte por email (msmtp). Planifica: diario `/etc` + `/home` + configs; domingos paquetes + snapshot LVM; día 1 de mes VMs completas, resto incrementales |
| `backup_etc.sh` | Copia comprimida de `/etc` |
| `backup_home.sh` | Backup incremental de `/home` con `rsync --link-dest` y rotación |
| `backup_configs.sh` | Configuraciones de usuario (dotfiles, `~/.ssh`, claves GPG), cifradas con GPG simétrico (ver abajo) |
| `backup_packages.sh` | Inventario de paquetes instalados y orígenes APT |
| `backup_lvm_snapshot.sh` | Snapshot LVM de la raíz (solo lectura) para copias consistentes |
| `backup_vms_full.sh` | Backup completo de VMs |
| `backup_vms_incremental.sh` | Backup incremental de VMs con rotación |
| `backup_cleanup.sh` | Retención: elimina copias antiguas según política |
| `backup_monitor.sh` | Estado del sistema de backup (tamaños, última copia, snapshots) |
| `backup_alerts.sh` | Alertas: partición llena, errores recientes, copia obsoleta |

## Uso

```bash
# 1) Revisa y ajusta variables al inicio de cada script (rutas, EMAIL, VG/LV, etc.)
# 2) Prueba un script suelto
bash backup_etc.sh

# 3) Orquesta todo
bash backup_master.sh

# 4) Programa en cron (ejemplo: a las 02:00)
# 0 2 * * *  /mnt/backup_local/scripts/backup_master.sh
```

`backup_cleanup.sh` y `backup_monitor.sh` toman la raíz de `BACKUP_DIR` (por defecto
`/mnt/backup_local`); la limpieza acepta además `LVM_VG` (vacío = no tocar snapshots) y
`DRY_RUN=1` para ver qué borraría sin borrar nada.

Cada script sale con **código 1 si algo falla** y `backup_master.sh` también, si hubo algún error:
así lo ven cron, systemd o la monitorización, además del correo. Si los backups fueron bien pero
falla el envío del reporte, `backup_master.sh` sale con **código 2** (sin `msmtp` no se envía
nada y no cuenta como error).

`backup_vms_full.sh` suspende las VMs en marcha mientras copia sus discos y las reanuda al acabar,
también si el script se corta a medias. Cuenta como error que una VM no se pueda suspender (su
copia puede no ser coherente) o que no se pueda reanudar (se queda parada).

### Frase de paso de `backup_configs.sh`

La copia lleva claves privadas y se cifra sin intervención (desde cron no hay quien teclee):

```bash
sudo install -m 600 /dev/null /root/.backup_gpg_pass
sudo sh -c 'cat > /root/.backup_gpg_pass'     # escribe la frase de paso y pulsa Ctrl+D
# otra ruta: BACKUP_GPG_PASSFILE=/ruta/al/fichero
```

Guárdala también fuera del equipo (gestor de contraseñas): sin ella la copia no se puede descifrar.
Si falta el fichero, el script falla y no deja nada sin cifrar.

## Requisitos

- `rsync`, `tar`, `gzip`; `msmtp` para los emails (opcional); `lvm2` para snapshots;
  herramientas de virtualización para los backups de VMs.
- Permisos `sudo` para snapshots LVM y lectura de `/etc`.

## Notas

- Los snapshots LVM asumen nombres de ejemplo (`vg_nvme/lv_root`): ponlos los de tu sistema.
- La línea de imagen `dd` en `backup_lvm_snapshot.sh` está comentada por defecto (consume tiempo).
- Pensado para tu **propio** equipo; revisa la retención antes de automatizar borrados.
