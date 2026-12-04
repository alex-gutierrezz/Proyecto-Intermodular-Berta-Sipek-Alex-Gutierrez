# Manual de operación y plan de recuperación

Cómo arrancar y parar la infraestructura en orden y qué hacer cuando algo falla. Es el procedimiento para manejar la infraestructura ya montada, de aquí en adelante; no es el relato de cómo la montamos, que está en la bitácora de la memoria. Estado a 04/12/2026.&#32;

## 1. Antes de tocar nada

- Todo se gobierna desde **proxmoxAB** (192.168.202.7). Desde el PC del aula se entra por SSH con Proxmox de salto y, para la web y el RDP («Remote Desktop Protocol»: el escritorio remoto de Windows, que deja ver y manejar el escritorio de un servidor desde otro equipo), con túneles SSH.
- El inventario real lo da `qm list` en proxmoxAB: identifica cada VM por su nombre y su VMID («Virtual Machine ID»: el número con el que Proxmox identifica cada máquina virtual) antes de arrancarla o pararla.
- Antes de un cambio que pueda romper algo, snapshot de la VM: `qm snapshot <vmid> antes-de-<cambio>`.
- La consola noVNC de Proxmox cambia las mayúsculas y algunos símbolos. Para escribir comandos, usar el Shell del nodo (xterm.js) y entrar por SSH en la VM, por ejemplo `ssh cnadmin@192.168.40.5` para la VM Ansible (P52 de la memoria).

## 2. Arranque ordenado

El orden importa porque cada capa depende de la anterior. Los cortafuegos van primero porque son la puerta de enlace de las cuatro VLAN: sin ellos, dos máquinas de redes distintas no se ven entre sí ni salen a Internet. Después van los controladores de dominio, que llevan el DNS y la autenticación de cibernova.local; lo que arranque antes de ellos no encuentra el dominio. Con la red y el dominio arriba, el resto (DHCP, ficheros, copias, Ansible, Checkmk y los servidores web y de base de datos) ya arranca encontrando lo que necesita. Arrancarlo todo de golpe no suele romper nada, pero deja errores en el visor de sucesos y servicios parados que luego hay que levantar a mano.

Desde el 23/11 esto ya no hay que hacerlo a mano: en Proxmox todas las VMs tienen el arranque automático activado y un orden con su espera, de modo que al encender el nodo arrancan solas en la secuencia de abajo. Los comandos sirven para arrancar una VM suelta, para comprobar el orden o si el arranque automático falla.

1. **proxmoxAB.** Encender el servidor físico y esperar a que responda la web en `https://192.168.202.7:8006`.
2. **FW01 y después FW02.** Son la puerta de enlace de todas las VLAN y el NAT hacia el aula. Esperar a que FW01 tenga las VIP en MASTER antes de seguir; en el arranque automático la espera configurada es de 30 segundos.
3. **DC01 y después DC02.** Active Directory y DNS. Hasta que no estén, ninguna máquina del dominio autentica. DC01 va primero y lleva la espera más larga, 120 segundos, porque es el que levanta el dominio; DC02 arranca 60 segundos después.
4. **DHCP01 y DHCP02.** Necesitan el dominio para estar autorizados en AD. Espera de 30 segundos; al arrancar, el failover vuelve solo a Normal.
5. **FILES01, FILES02 y BACKUP.** Dependen del dominio para los permisos y para las copias. FILES01 y FILES02 publican el espacio DFS \\\\cibernova.local\\empresa y lo replican con DFS-R; BACKUP guarda la copia de FILES01 en \\\\BACKUP\\copias.
6. **Ansible y Checkmk.** Ninguna de las dos da servicio a los usuarios, así que en el arranque automático van en este grupo, después de los servidores. Si vas a lanzar playbooks o a comprobar algo, arranca la VM Ansible a mano en cuanto esté el nodo: está en la VLAN 40 igual que los servidores, así que no necesita los cortafuegos para hablar con ellos.
7. **WEB01, WEB02, DB01 y DB02.** Último grupo: la web y la base de datos no hacen falta para que el dominio y los ficheros funcionen. Desde el 23/11 arrancan con el DNS apuntando a los DC y su segundo disco montado.

En proxmoxAB, una a una: `qm start <vmid>`, y comprobar con `qm status <vmid>` antes de pasar a la siguiente.

**En qué se basa este orden.** Es el que configuramos en Proxmox el 23/11, con la espera de cada grupo, y sale de las dependencias entre servicios. Lo que sigue pendiente es probar el arranque entero de una vez, y así consta en el apartado 7. Mientras la montábamos no seguíamos este orden: íbamos arrancando cada máquina según la instalábamos, y lo único ordenado que hicimos fue el apagado del 16/11, con `qm shutdown` y 300 segundos por VM. Al escribir este manual vimos que, para operar la infraestructura ya montada, el orden que tiene sentido es el de arriba, y no el que seguíamos por casualidad mientras la construíamos. Queda probarlo entero y corregir aquí lo que no cuadre.

## 3. Comprobaciones después de arrancar

1. **Red.** En la VM Ansible (192.168.40.5): `ping -c3 192.168.40.1`, que es la VIP de los cortafuegos, y `ping -c3 8.8.8.8`. Si responde el primero pero no el segundo, falla el NAT de salida; si no responde ninguno, los cortafuegos no han arrancado bien.
2. **Cortafuegos.** En la web de FW01, a la que se llega por túnel SSH, en *Virtual IPs: Status*: las cuatro VIP (WAN, LAN, CLIENTES y DMZ) tienen que salir en MASTER, y esas mismas en FW02 en BACKUP. Si aparecen en MASTER en los dos a la vez es que no se ven entre ellos: hay que mirar el enlace de sincronización de la VLAN 99.
3. **Dominio.** En DC01, en PowerShell: `repadmin /replsummary` tiene que dar 0 errores en los dos sentidos, y `dcdiag /q` no debe imprimir nada, porque solo saca los fallos. Desde la VM Ansible vale también `ansible-playbook playbooks/ad-99-verificar.yml`, que es el que usamos el 16/11.
4. **DHCP.** En DHCP01, en PowerShell: `Get-DhcpServerv4Failover` tiene que mostrar la relación CN-DHCP01-DHCP02 en estado *Normal*, y `Get-DhcpServerv4Scope`, el ámbito activo. Si sale como comunicación interrumpida, es que el otro DHCP todavía no está arriba.
5. **Web.** Desde la VM Ansible, `curl -I http://192.168.100.30` y `curl -I http://192.168.100.31`: los dos tienen que responder HTTP 200.
6. **Base de datos.** En DB02, `sudo mariadb -e "SHOW REPLICA STATUS\G"`: Slave\_IO\_Running y Slave\_SQL\_Running en Yes y Seconds\_Behind\_Master a 0.
7. **Ficheros.** En FILES01 y FILES02, `Get-Service DFSR` tiene que salir en Running, y desde CN-PC01 se tiene que abrir \\\\cibernova.local\\empresa.
8. **Hora.** En las Linux del dominio, `timedatectl timesync-status` tiene que mostrar dc01 como servidor; en los Windows, `w32tm /query /status` tiene que mostrar DC01 o DC02 como origen.
9. **Todo junto.** Desde el PC del aula, abrir el túnel `-L 8080:192.168.40.20:80` y entrar en el sitio cibernova de Checkmk: ningún host ni servicio en rojo. El túnel pasa por Proxmox porque 192.168.40.20 (Checkmk, VLAN 40) no se alcanza directamente desde el aula, y se usa el puerto 8080 porque sin permisos de administrador no se pueden abrir puertos bajos como el 80. Es la comprobación que lo resume todo, pero tarda un par de minutos en refrescar. La dirección es http://localhost:8080/cibernova/. Si el ssh del PC del aula se niega a leer su fichero config por los permisos, se añade -F NUL: ssh -F NUL -L 8080:192.168.40.20:80 root@192.168.202.7 (P57 de la memoria). Al cierre de la Fase 1 quedan tres avisos conocidos que no hay que tocar: la temperatura y el NTP Time de proxmoxAB y la hora de DC01 ([sección 10 de la memoria](memoria-fase1.md#10-monitorización-con-checkmk)).

**Si compruebas justo después de arrancar.** La lista sigue el mismo orden que el arranque, con una salvedad: la comprobación de red se lanza desde la VM Ansible, que arranca en el grupo 6. Si vas comprobando a medida que arranca, haz el primer ping desde proxmoxAB (`ping -c3 192.168.40.1`) y repite el resto desde la VM Ansible cuando ya esté arriba.

## 4. Parada ordenada

Al apagar el nodo, Proxmox para las VMs en el orden inverso al del arranque, así que normalmente no hay que hacer nada. Esta lista es para pararlo a mano cuando toca: mantenimiento del servidor, moverlo de sitio o un corte de luz avisado. El orden es el del arranque al revés: primero lo que no da servicio a nadie y al final lo que necesita todo lo demás. Conviene respetarlo porque los controladores de dominio y los servidores DHCP guardan su base de datos en disco: si se les corta la corriente con escrituras a medias, al volver pueden dar errores de replicación o del ámbito, y arreglarlo cuesta más que apagar bien.

1. Checkmk y Ansible.
2. WEB01/WEB02 y DB01/DB02.
3. FILES01 y FILES02.
4. DHCP02 y DHCP01.
5. DC02 y después DC01.
6. FW02 y después FW01.
7. proxmoxAB.

Los comandos de este apartado se lanzan en proxmoxAB. Siempre con apagado ordenado, nunca con `qm stop`, que es tirar del cable: `qm shutdown <vmid> --timeout 300`. Si una VM no se para en ese tiempo, mirar por qué antes de forzarla. Al terminar, `qm list` debe mostrarlas todas en *stopped*.

## 5. Qué hacer cuando falla algo

**Cae FW01.** No hay que hacer nada: FW02 asume las VIP solo. Probado el 19/11 con un ping continuo, sin perder ni un paquete. Después, arrancar FW01 y comprobar en *Virtual IPs: Status* que vuelve a MASTER.

**Cae un controlador de dominio.** El otro sigue autenticando y resolviendo DNS. Arrancar el caído y comprobar `repadmin /replsummary` antes de darlo por bueno.

**Cae un DHCP.** El otro sirve el ámbito completo. Probado el 19/11 reiniciando primero uno y luego el otro. Al volver, comprobar que el failover vuelve a *Normal*.

**Falla un disco.** El RAID 10 sigue funcionando con el espejo. Sustituir el disco y dejar que la controladora reconstruya; mientras tanto, no tocar nada más.

**Se cae el servidor físico.** Cae todo a la vez: es el punto único de fallo que tenemos documentado. La recuperación es reinstalar Proxmox y restaurar las VMs desde las copias.

## 6. Restaurar desde copia de seguridad

**Copias que existen hoy.** Desde el 30/11 hay una copia de los datos de FILES01 (volumen F:) hecha con Copias de seguridad de Windows Server en \\BACKUP\\copias, y se probó recuperando un fichero borrado ([apartado 11.6 de la memoria](memoria-fase1.md#116-copias-de-seguridad-de-files01-en-backup-3011)). Todavía no está programada y solo guarda la última versión. El 04/12 se cronometró una restauración de F:\\Empresa en otra carpeta: 37,8 s, y el recurso \\\\BACKUP\\copias cifra el tráfico con SMB (RTO y RPO de cada servicio en [operacion/rto-rpo.md](operacion/rto-rpo.md)). La base de datos tiene además una copia diaria desde DB02 (02:30, 7 días, playbook `db-02-copia-mariadb.yml`) en `/var/backups/mariadb`; se restaura en una base de pruebas con `gunzip -c /var/backups/mariadb/cibernova-AAAA-MM-DD.sql.gz | mariadb cibernova_restauracion`. Para las VMs enteras no hay política de copias: lo que viene a continuación es el procedimiento previsto con las copias de Proxmox, **todavía sin probar**.

1. En proxmoxAB, localizar la copia: `ls -lh /var/lib/vz/dump/`, o el almacenamiento que se acabe decidiendo.
2. Si se va a sobrescribir una VM que existe, pararla antes con `qm shutdown <vmid>`.
3. Restaurar: `qmrestore /var/lib/vz/dump/<fichero>.vma.zst <vmid>`. Añadir `--force` solo para sobrescribir una VM existente, porque eso borra su disco actual.
4. Revisar `qm config <vmid>`: etiqueta de VLAN, discos y orden de arranque (es justo lo que falló en P2).
5. Arrancar la VM y pasar las comprobaciones de la sección 3.

**Recuperar ficheros de FILES01 (probado el 30/11).**

1. En FILES01, abrir Copias de seguridad de Windows Server y lanzar el asistente de recuperación: indicar este servidor, la fecha de la copia y las credenciales de cibernova\\svc\_backup (su contraseña está en el vault), y elegir la recuperación de archivos y carpetas. El paso a paso, con capturas, está en el [apartado 11.6 de la memoria](memoria-fase1.md#116-copias-de-seguridad-de-files01-en-backup-3011).
2. Seleccionar el fichero o la carpeta y restaurarlo en su ubicación original, con la opción de crear copias si ya existe y restaurando las ACL.
3. Si el asistente da acceso denegado al examinar DATOS (F:), comprobar que CIBERNOVA\\FILES01$ y Admins. del dominio tienen lectura en el recurso compartido y en NTFS de \\BACKUP\\copias (P48 de la memoria).

Hoy las copias viven en el mismo servidor que protegen, así que no sirven si se pierde el host. Hace falta una copia fuera, con la regla 3-2-1.

## 7. Acceso y credenciales

Ninguna contraseña está escrita en el repositorio, en la memoria ni en las capturas. Las que necesita la automatización están en un **Ansible Vault** (cifrado AES-256), en `ansible/inventory/group_vars/all/vault.yml`. En el repositorio solo aparecen los nombres de las variables. La contraseña del vault la conocen únicamente los dos integrantes del grupo y no se guarda en ningún fichero del repositorio.

| Sistema | Cuenta | Acceso | Dónde se guarda |
| --- | --- | --- | --- |
| Hipervisor proxmoxAB | `root` | Web (puerto 8006) y SSH | Vault: `vault_proxmox_root_password` |
| Servidores Windows (DC, DHCP, FILES, BACKUP) | `CIBERNOVA\Administrador` | WinRM (Ansible) y RDP | Vault: `vault_win_admin_password` |
| Controladores de dominio, modo de restauración (DSRM) | Administrador de DSRM | Solo al arrancar en modo de restauración | Vault: `vault_dsrm_password` (la misma en DC01 y DC02) |
| Servidores Linux (WEB, DB, CMK y VM Ansible) | `cnadmin` (local) | Clave SSH; en la consola de Proxmox, contraseña | Vault: `vault_linux_admin_password` |
| DB01, DB02 y CMK: administración interactiva | Cuentas `adm.<usuario>` del dominio | Dominio; `sudo` solo para `G_Adm_Sistemas` | La conserva cada persona; no se guarda |
| Publicación de la web | `deploy` | SFTP enjaulado en `/var/www`, sin shell | Vault: `vault_sftp_deploy_password` |
| MariaDB | Réplica y aplicación web | Red de la VLAN 40 y DMZ | Vault: `vault_mariadb_repl_password` y `vault_mariadb_web_password`; `root` entra por socket local, sin contraseña de red |
| DHCP con failover | — | Secreto compartido entre DHCP01 y DHCP02 | Vault: `vault_dhcp_failover_secreto` |
| Checkmk | `cmkadmin` (web) y `automation` (API) | Web y API | Vault: `vault_cmk_admin_password` y `vault_cmk_api_secret` |
| Copias de seguridad | `svc_backup` | Cuenta de servicio, sin inicio de sesión interactivo | Vault: `vault_svc_backup_password` |
| Puesto PC01 | Administrador local | Consola | Vault: `vault_pc_local_admin_password` |
| Usuarios del dominio | Su propia cuenta | Contraseña inicial aleatoria de 16 caracteres, con cambio obligatorio en el primer inicio de sesión | No se guarda: el fichero de entrega se elimina |

Los firewalls OPNsense (`root` y el secreto de CARP) tienen sus contraseñas en el mismo vault (`vault_fw_root_password` y `vault_carp_password`).

**Quién entra con qué.** Las personas administran con su cuenta personal de dominio (`adm.<usuario>`, que el Anexo I separa de la cuenta de uso diario y limita a los servidores). La automatización usa la cuenta local `cnadmin` en Linux y `Administrador` en Windows. Las cuentas `adm.` no pueden iniciar sesión en los puestos de usuario (GPO `CN-C-Puestos-Sin-Admin`), pero sí en los servidores.

**Acceso de emergencia.** Si cae la red o el dominio, la consola noVNC de Proxmox permite entrar en cada VM Linux con `cnadmin` y su contraseña, sin depender del directorio. En Windows se usa el `Administrador` local y, en un controlador de dominio, el modo de restauración con la contraseña DSRM.

**Cómo se cambia una contraseña.** 1) Se cambia en el sistema. 2) Se actualiza el vault con `ansible-vault edit inventory/group_vars/all/vault.yml`, sin escribir nunca el valor en la línea de comandos. 3) Se comprueba con un playbook de consulta o con `--check`. Una variable no se duplica: Ansible usa la última si aparece dos veces (P65 de la memoria).

**Rotación.** El repositorio es público, y por tanto también lo es el vault cifrado. Todas las credenciales se rotan al terminar la entrega, y la contraseña del propio vault, la primera.

## 8. Lo que falta para cerrar este manual

- Programar la copia de FILES01, guardar otra fuera del host Proxmox, decidir su retención y la política de copias de las VMs.
- Probar la restauración de una VM entera desde Proxmox y anotar aquí cuánto tardó y qué hizo falta (la de ficheros ya se probó el 30/11).
- Apagar y arrancar la infraestructura entera siguiendo las secciones 2 y 4, y corregir lo que no cuadre.
- Añadir cómo se promueve DB02 a mano si cae DB01.
- Rotar todas las credenciales tras la entrega y retirar las cuentas temporales.
