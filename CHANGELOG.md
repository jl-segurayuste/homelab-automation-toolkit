# Cambios

Formato basado en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/); versiones según
[SemVer](https://semver.org/lang/es/). Cada versión publicada tiene su etiqueta `vX.Y.Z` y su
release en GitHub.

## [Sin publicar]

### Seguridad
- `generate-keytab.sh`: con `ktutil`, el keytab se podía leer por otros usuarios desde que se creaba
  hasta el `chmod`. Ahora nace ya con permisos 600.

### Corregido
- Las comprobaciones `comando | grep -q` con `pipefail` podían fallar al azar aunque el texto
  estuviera: `health-alerts.sh` avisaba de un contenedor caído que funcionaba, y
  `security-audit.sh`, `detect-kerberoast.sh` y `generate-keytab.sh` podían no ver lo que buscan.
- `backup_configs.sh` conserva los permisos y las fechas de los ficheros copiados.

## [1.0.1] — 2026-12-18

### Corregido
- `backup_vms_full.sh`: si una VM no se puede suspender o reanudar, ahora cuenta como error y el
  script sale con 1. Antes solo se anotaba en el log: la VM podía quedarse suspendida, o su disco
  copiarse en marcha, y el script terminaba en 0. Solo se reanudan las VMs que se suspendieron.
- `backup_master.sh`: si falla el envío del reporte por email, sale con código 2 aunque los
  backups fueran bien; antes terminaba en 0 y nadie se enteraba de que los avisos no llegaban.
- `ad-powershell/docs/winrm-setup.md`: enlace actual al script `ConfigureRemotingForAnsible.ps1`;
  el anterior daba 404.

## [1.0.0] — 2026-12-11

Primera versión etiquetada. Recoge el contenido publicado desde el 28/06/2026 y todas las
correcciones posteriores.

### Contenido
- **Redes y VPN:** `openvpn/` (instalador derivado de angristan/openvpn-install, diagnóstico,
  copias, monitor, caducidad de certificados y checklist de seguridad), `wireguard/` (servidor y
  alta de peers con PSK) y `network-tools/`.
- **Identidad:** `kerberos-linux-dc/` (Samba AD DC, keytabs solo AES, renovación de tickets,
  auditoría de cifrado débil, detección de Kerberoasting), `ad-powershell/` (usuarios y grupos de
  AD con atributos POSIX, también como módulos de Ansible para Windows) y `ansible-dc/`.
- **Ansible:** `ansible-starter/` (plantilla de proyecto) y `ansible-security/` (baseline
  declarativo y clientes Linux en AD con SSSD).
- **Seguridad:** `hardening/`, `linux-audit/` (auditoría de solo lectura al estilo CIS),
  `incident-response/` (triaje y caza de persistencia) y `docker/` (instalación, endurecimiento y
  auditoría CIS).
- **Copias:** `backups/` (restic, borg, Vaultwarden y claves cifradas con GPG) y `backups-local/`
  (copias locales por niveles con informe y alertas).
- **Operación:** `monitoring/`, `maintenance/`, `ai-stack/`, `bash-toolkit/` y `web-form/`.
- CI con gitleaks, escaneo propio del repositorio, shellcheck, PSScriptAnalyzer con pruebas de
  AD simulado y pruebas con bats; hooks que bloquean secretos, nombres reales e iconos en scripts.

### Corregido desde la publicación inicial
- **OpenVPN:** el instalador del repositorio era una descarga fallida («404: Not Found»); se
  restauró con su atribución y licencia (MIT, no GPL-3.0) y se probó en Debian 12 con un cliente
  real. La instalación desatendida volvía a preguntar el primer cliente y no detectaba los
  errores de easyrsa.
- **OpenVPN:** `monitor-vpn` fallaba en sistemas en español y la alerta de CPU no saltaba;
  `openvpn-diagnostics`, `security-checklist` y `check-vpn-certs` salen con error cuando
  encuentran fallos.
- **Copias locales:** varios scripts registraban el error y salían con 0, así que el informe
  daba por buena una copia fallida; `backup_configs` perdía la copia desde cron (gpg pedía la
  frase de paso por teclado); `backup_packages` fallaba siempre; las VMs se quedaban suspendidas
  si la copia completa salía a medias; `backup_cleanup` nunca limpiaba las copias completas de
  VMs, y `backup_monitor` daba por buena cualquier línea con una «O» o una «K».
- **Active Directory:** `win_ad_user` no cargaba por un error de sintaxis; un fallo del
  controlador de dominio daba por libre un UID, GID o nombre ocupado; las contraseñas usan un
  generador criptográfico.
- **Kerberos:** `generate-keytab.sh` calculaba las claves AES de los SPN de AD con el salt
  equivocado (el fallo solo se veía al retirar RC4); ahora usa el salt de la cuenta y comprueba
  el keytab con `kvno -k`.
- Avisos de shellcheck, enlaces rotos de la documentación y una IP real sustituida por una de
  ejemplo.

### Seguridad
- Política de seguridad (`SECURITY.md`) con aviso privado de vulnerabilidades.
- gitleaks fijada por SHA en el CI; el script que genera `network-tools/ip-diagnostics.py` se crea
  con permisos 0700 (solo su dueño).

[Sin publicar]: https://github.com/jl-segurayuste/homelab-automation-toolkit/compare/v1.0.1...HEAD
[1.0.1]: https://github.com/jl-segurayuste/homelab-automation-toolkit/releases/tag/v1.0.1
[1.0.0]: https://github.com/jl-segurayuste/homelab-automation-toolkit/releases/tag/v1.0.0
