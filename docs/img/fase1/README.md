# Capturas de la Fase 1

Capturas de la Fase 1 (Infraestructura) que sirven de evidencia para la [`memoria`](../../fase1/memoria-fase1.md). Están ordenadas por **día de trabajo** (una carpeta por fecha, `DD-MM`) y, dentro de cada día, por bloque de tareas. El número del nombre indica el orden en que se hicieron. Las capturas de la Fase 2 van en [`../fase2/`](../fase2/).

## Estructura

```
fase1/
├── 12-11/                      Preparación de las VMs Windows e instalación de WS2025
├── 16-11/
│   ├── 01-dc01-preparacion/    Drivers VirtIO, IP fija, DNS y WinRM en DC01
│   ├── 02-dc01-dominio/        Verificación del dominio con Ansible
│   └── 03-cierre/              Apagado ordenado de las VMs en proxmoxAB
├── 17-11/
│   └── 04-firewalls/           Instalación y configuración base de FW01 y FW02 (OPNsense)
├── 19-11/
│   ├── 04-firewalls/           HA, VIP CARP, NAT, corte de red de Proxmox y failover (28 a 39)
│   ├── 05-dc02/                Preparación, promoción y réplica de DC02
│   ├── 06-dhcp01/              Drivers VirtIO en DHCP01
│   ├── 07-dhcp02/              Drivers VirtIO en DHCP02
│   ├── 08-ad-estructura-dhcp/  OUs, unión al dominio y DHCP con failover
│   └── 09-redimensionado/      RAM y CPU de las VMs tras el cambio
├── 23-11/                      Red del nodo, arranque de DC01, relay DHCP de la VLAN 50 y dashboards de Checkmk
├── 24-11/
│   └── 11-alta-usuarios/       Alta de usuarios, grupos, PSO y permisos desde el CSV del Anexo I
├── 27-11/
│   └── pc01/                   Puesto cliente PC01: drivers VirtIO, agente de QEMU, actualización y unión al dominio
├── 30-11/
│   └── 11-copias/              Disco y carpeta de copias en BACKUP, copia de FILES01 y restauración de un fichero
├── 01-12/
│   └── pruebas-anexo-i/        Las 15 pruebas del Anexo I: acceso efectivo, perfiles, horario, cuota y auditoría
├── 02-12/
│   ├── 09-repositorio/         Subida de los commits del día a GitHub
│   ├── 10-checkmk/             Agentes con TLS, reglas de hora, .NET de DC01 y revisión desde la web
│   ├── 11-revision-servicios/  Web, réplica de MariaDB, hora y SSSD de las Linux y segunda pasada del alta
│   ├── 11-prueba-10/           Prueba 10 repetida con recepcion.bcn limitada a CN-PC01
│   └── 11-verificacion-final/  Verificación completa de solo lectura de todos los servidores
├── 03-12/
│   ├── a1-redundancia/         PENDIENTE DE SUBIR: prueba de redundancia (figuras 11.9.1 a 11.9.11)
│   ├── a4-relay-dhcp/          PENDIENTE DE SUBIR: conmutación del DHCP por el relay (figuras 11.9.12 a 11.9.16)
│   ├── a5-capturas/            PENDIENTE DE SUBIR: pveversion, configuración SFTP y permisos del fichero restaurado (figuras 11.9.36 a 11.9.38)
│   ├── anexo-i/                Cambio obligatorio de contraseña de los becarios y pruebas 7 y 12
│   ├── bbdd/                   Copia diaria de MariaDB desde DB02 y comprobación de la restauración
│   ├── gpo/                    GPO de inicio de sesión de las cuentas adm. y de servicio
│   └── movimientos/            Script de movimientos de personal: estado inicial y simulación
└── 04-12/
    ├── web/                    Publicación de la web por SFTP en WEB01 y comprobación en WEB02
    ├── cierre/                 Credenciales iniciales, DSRM, vault y estado de Proxmox
    ├── cnadmin/                Cuenta local cnadmin en los Linux y cuenta alex bloqueada
    ├── verificacion/           Ansible llega a todos los Linux al cierre
    ├── dfs-backup/             Consola DFS, cifrado SMB de las copias y restauración cronometrada
    ├── repo/                   Cierre del repositorio: main, etiqueta y pull requests
    └── 12-matriz-permisos/     Recursos, DFS, ACL NTFS, herencia, denegar de Proyectos y AGDLP para la matriz P-01 a P-44
```

## 12/11/2026 — Preparación de las VMs Windows

**De qué trata:** las 7 VMs Windows estaban mal creadas: tenían la ISO equivocada (la de idiomas, LOF), no tenían etiqueta de VLAN, usaban tarjetas `e1000` y dos no arrancaban desde el disco (P2). Se borraron y se volvieron a crear con un playbook de Ansible (`proxmox-vms-windows.yml`), con la ISO de Windows Server 2025, los drivers VirtIO y la VLAN 40. Después se empezó la instalación de Windows.

**Qué hay en las capturas:** el estado de las VMs antes y después del cambio, el código del playbook y su commit, la prueba de que se puede ejecutar dos veces sin cambiar nada (idempotencia) y el instalador de Windows cargando el driver del disco VirtIO.

Carpeta [`12-11/`](12-11/). La columna *Sección* indica dónde se enlaza en la memoria.

| Fichero | Sección | Qué se ve |
| --- | --- | --- |
| `12-11/06-dc01-hardware-vlan40.png` | 3 (bitácora del 12/11) | Web de Proxmox, pestaña *Hardware* de la VM 100 (DC01) con la etiqueta `ws2025`: 4 GiB de RAM, 2 núcleos tipo `host`, SeaBIOS, máquina `pc-i440fx-11.0`, controlador VirtIO SCSI single, `WS2025_eval.iso` en ide2 y `virtio-win.iso` en ide3, disco `scsi0` de 60 GB en `local-lvm` (discard e iothread) y tarjeta `virtio` en `vmbr1` con `firewall=1` y **`tag=40`** |
| `12-11/07-proxmox-isos.png` | 7 | Shell de proxmoxAB: `ls -lh` en `/var/lib/vz/template/iso` con las cuatro ISO (18 GB en total): la de idiomas y características LOF (6,4 GB), Ubuntu Server 24.04.4 (3,2 GB), `virtio-win.iso` (837 MB) y `WS2025_eval.iso` (7,7 GB) |
| `12-11/09-git-commit-playbook-proxmox.png` | 9 | VM Ansible, en `~/cibernova/ansible`: `git add` de `inventario.ini` y `playbooks/proxmox-vms-windows.yml` y commit `06aff21` `feat(proxmox)` (2 ficheros, 107 líneas añadidas) |
| `12-11/09-proxmox-playbook-inicio.png` | 9.5 | VM Ansible, en `~/cibernova/ansible`: lanzamiento de `ansible-playbook playbooks/proxmox-vms-windows.yml --ask-vault-pass`; pide la contraseña del vault y empieza el play *Crear VMs Windows Server 2025 en Proxmox* con la tarea *Comprobar que las ISO están descargadas* |
| `12-11/09-proxmox-playbook-codigo.png` | 9.5 | Primera parte de `proxmox-vms-windows.yml`: se ejecuta sobre el grupo `proxmox`; variables (`local-lvm`, `vmbr1`, VLAN 40, las dos ISO, etiqueta `ws2025`) y la lista de las 7 VMs con su id, núcleos, RAM y disco; primeras tareas: comprobar que existen las ISO, **parar si falta alguna antes de borrar nada**, leer el `qm config` de cada VM y crear `/root/qm-antes` para guardar la configuración antigua |
| `12-11/09-proxmox-playbook-idempotencia.png` | 3 y 9.5 | Segunda ejecución del playbook: las tareas *Borrar las VMs antiguas* y *Crear las VMs nuevas* salen en **skipping** para las 7 VMs (no cambia nada) y la tarea final muestra el `qm list` con las Windows paradas, cada una con su disco |
| `12-11/11-ad-instalador-vioscsi.png` | 11.1 | Instalador de Windows Server 2025, pantalla *Instalar el controlador*: ruta `E:\vioscsi\2k25\amd64` y el controlador **Red Hat VirtIO SCSI pass-through controller** (`vioscsi.inf`) listo para instalar |
| `12-11/11-ad-instalador-disco.png` | 11.1 | Instalador de Windows Server 2025, *Seleccionar ubicación*: después de cargar `vioscsi` ya aparece el **Disco 0** con 60 GB sin asignar |
| `12-11/12-p2-qm-config-antes.png` | 12 (P2) | Shell de proxmoxAB con el `qm config` de las 7 VMs Windows **antes** del cambio: todas tienen montada la ISO LOF en ide2, ninguna tiene `tag` en `net0`, cinco usan tarjeta `e1000` (DC01 y DC02 ya tenían `virtio`), y la 102 (DHCP) y la 109 (FILES02) arrancan con `order=ide2;net0` (sin el disco) y tienen un disco `unused0` |
| `12-11/12-p2-qm-list-antes.png` | 12 (P2) | `qm list` **antes** del cambio: la 102 (DHCP) y la 109 (FILES02) muestran `BOOTDISK 0.00`; debajo, `ls` de la carpeta de ISO con solo la LOF y la de Ubuntu (todavía faltaba la de WS2025) |
| `12-11/12-p2-qm-list-despues.png` | 3 (bitácora del 12/11) | Salida de la tarea *Mostrar qm list* del playbook **después** del cambio: la 102 ya tiene 40 GB y la 109 60 GB; todas las Windows están paradas y el resto de VMs en marcha |

## 16/11/2026 — DC01: preparación, dominio y cierre

**De qué trata:** primera sesión con Windows Server. Se preparó DC01, el primer controlador de dominio: drivers, red y administración remota. Después se creó y comprobó el dominio `cibernova.local` con Ansible, y al final se apagaron las VMs de forma ordenada.

Carpeta [`16-11/`](16-11/). Estas capturas se enlazan en el apartado 11.2 de la memoria.

### `01-dc01-preparacion/` — Drivers, red y WinRM en DC01

**De qué trata:** dejar DC01 listo para gestionarlo desde Ansible. Se instalaron los drivers VirtIO (sin ellos Windows no ve la tarjeta de red), se le puso la IP fija `192.168.40.10` con su puerta de enlace y sus DNS y se activó WinRM, que es por donde Ansible se conecta a Windows. Las capturas siguen ese orden e incluyen una incidencia de teclado en la consola de Proxmox (P13).

| Fichero | Qué se ve |
| --- | --- |
| `01-dc01-powershell-inicial.jpg` | Consola de Proxmox (noVNC) de la VM 100 (DC01) con *Windows PowerShell* abierto como administrador sobre el Administrador del servidor |
| `02-dc01-incidencia-teclado-novnc.png` | **Incidencia de teclado** en la consola noVNC (P13). Se escribió `Get-NetAdapter \| Format-Table ...`, que muestra en una tabla los adaptadores de red, pero apareció `get'netadapter ç format'table`. La distribución del teclado de la consola no coincide con la del PC: el guion sale como `'` y la barra vertical como `ç` |
| `03-dc01-sconfig-menu-winrm-habilitado.png` | Menú de `SConfig` en Windows Server 2025 Standard Evaluation: grupo de trabajo `WORKGROUP`, nombre provisional `WIN-HNGB913JVHC`, **Administración remota habilitada** y Escritorio remoto deshabilitado |
| `04-dc01-sin-adaptadores-de-red.png` | `SConfig` → *Configuración de red*: la lista de adaptadores sale **vacía** porque Windows aún no tiene el driver de la tarjeta VirtIO |
| `05-dc01-explorador-unidades-cd.jpg` | Explorador de archivos de DC01: en el panel lateral se ven las dos unidades de CD, D: (instalador de WS2025) y E: (`virtio-win`) |
| `06-dc01-cd-virtio-guest-tools.jpg` | Contenido de la unidad E: (`virtio-win-0.1.302`): carpetas de drivers (`vioscsi`, `viostor`, `vioserial`...) y el instalador `virtio-win-guest-tools` |
| `07-dc01-instalador-guest-tools.jpg` | Pantalla de bienvenida del instalador *Virtio-win guest tools*, con las licencias (MS-RL, GPL v2, Apache 2) |
| `08-dc01-componentes-drivers.jpg` | *Virtio-win-driver-installer*, pantalla *Custom Setup*: lista de drivers que se instalan (Balloon, Network, Pvpanic, Fwcfg, Qemupciserial, Viinput, Viorng, Vioscsi, Vioserial...) |
| `09-dc01-instalando-drivers.jpg` | Barra de progreso: *Installing Windows Virtio-Win Drivers* |
| `10-dc01-guest-tools-instaladas.jpg` | Fin del instalador: *Installation Successfully* |
| `11-dc01-adaptador-virtio-detectado.png` | `SConfig` → *Configuración de red*: ahora aparece el adaptador 6, **Red Hat VirtIO Ethernet Adapter**, con una IP automática `169.254.80.124` |
| `12-dc01-config-adaptador-antes.png` | Detalle del adaptador **antes** de configurarlo: IP APIPA `169.254.80.124/16`, DHCP habilitado y sin puerta de enlace ni DNS |
| `13-dc01-ip-estatica-datos.png` | Introducción de la IP estática: `192.168.40.10`, máscara `255.255.255.0` (valor por defecto) y puerta de enlace `192.168.40.1` |
| `14-dc01-ip-estatica-aplicada.png` | Mensajes de confirmación: DHCP deshabilitado, puerta de enlace y dirección IP aplicadas correctamente |
| `15-dc01-adaptador-con-ip-fija.png` | Detalle del adaptador **después**: `192.168.40.10/24`, DHCP `False`, puerta de enlace `192.168.40.1` y todavía sin servidores DNS |
| `16-dc01-dns-asignados.png` | Opción *Establecer servidores DNS*: se asignan `8.8.8.8` y `1.1.1.1`, antes de crear el dominio |
| `17-dc01-ping-ansible-e-internet.png` | PowerShell de DC01: `ping 192.168.40.5` a la VM Ansible (0 % perdidos, < 1 ms) y `ping 8.8.8.8` a Internet (0 % perdidos, 12 ms), que confirma el routing y el NAT de Proxmox |
| `18-dc01-winrm-test-wsman-ok.png` | Activación y prueba de WinRM, el servicio por el que Ansible se conecta a Windows. `Enable-PSRemoting -Force -SkipNetworkProfileCheck` permite ejecutar PowerShell en DC01 desde otros equipos y `Test-WSMan localhost` comprueba que WinRM responde. La respuesta es correcta (fabricante Microsoft, pila 3.0): **WinRM listo para Ansible** |

### `02-dc01-dominio/` — Verificación del dominio

**De qué trata:** comprobar desde la VM Ansible que el dominio `cibernova.local` se creó bien. Un playbook revisa el nivel del dominio, los roles FSMO de DC01, el estado del DC (`dcdiag`) y que el DNS resuelve los servidores. Las capturas muestran el resultado y los dos fallos de `dcdiag` que salieron (P14 y P15). También hay una prueba previa de SSH de Proxmox a la VM Ansible, que fue rechazada.

| Fichero | Qué se ve |
| --- | --- |
| `00-shell-proxmox-teclado-ok.png` | Shell de proxmoxAB: prueba de teclado con caracteres especiales (`a-b_c\|d/e:f~g$h>i`), que salen correctos; después, `ssh` de root a `alex@192.168.40.5` (VM Ansible): primero `Host key verification failed` y, al aceptar la clave, **`Permission denied (publickey,password)`** |
| `01-dc01-verificacion-dominio-fsmo-dcdiag.jpg` | VM Ansible: `git log` (último commit `06aff21`), contraseña de Vault y ejecución de la verificación sobre `cn-dc01`. Resultados: dominio `cibernova.local` (NetBIOS `CIBERNOVA`) con nivel `Windows2025Domain`, **DC01 como único DC** y con los roles PDC, RID y Esquema; `dcdiag` **no supera** las pruebas `DFSREvent` (avisos de SYSVOL) y `SystemLog` (error `0x0000158C`: DC01 y CIBERNOVA con el mismo SID de máquina). Las tildes salen como `�` por la codificación de la salida de Windows |
| `02-dc01-verificacion-dns-recap.jpg` | Continuación: resolución DNS (`dc01` → `192.168.40.10`, `db01` → `192.168.40.40`, `web01` → `192.168.100.30`, `www.google.com` resuelve; **`dc02` no resuelve**), resumen de replicación vacío (solo hay un DC), la parte de DHCP en *skipping* (sin hosts) y `PLAY RECAP` de `cn-dc01` con `ok=5`, `changed=0` y `failed=0` |

### `03-cierre/` — Apagado ordenado

**De qué trata:** cerrar la sesión sin dañar nada. Se apagaron las VMs una a una desde Proxmox (`qm shutdown`), dando a cada una hasta 5 minutos para cerrarse sola en lugar de cortarles la corriente. Las capturas muestran qué VMs estaban en marcha antes y que al final quedaron todas paradas.

| Fichero | Qué se ve |
| --- | --- |
| `01-proxmox-vms-antes-de-apagar.png` | `qm list` en proxmoxAB antes de apagar: en marcha DC01, WEB01, WEB02, DB01, DB02, Ansible y CMK; el resto parado |
| `02-proxmox-todas-las-vms-apagadas.jpg` | Apagado con `qm shutdown <id> --timeout 300` en segundo plano para cada VM, con aviso de que el QEMU Guest Agent no responde en la 111 (Ansible); termina en `FIN` y el `qm list` final muestra **todas las VMs paradas** |



## 17/11/2026 — Firewalls OPNsense (FW01 y FW02)

**De qué trata:** se montaron los dos firewalls de la infraestructura, FW01 y FW02, como VMs con OPNsense 26.7. Van a sustituir a Proxmox como router y NAT. En esta sesión se dejaron instalados y con la configuración básica. La alta disponibilidad entre los dos se termina el 19/11.

Carpeta [`17-11/04-firewalls/`](17-11/04-firewalls/). Estas capturas se enlazan en el apartado 6.4 de la memoria. El zip de la sesión traía también las carpetas `01` a `03`, que son las del 16/11 y ya están en [`16-11/`](16-11/).

### `04-firewalls/` — Instalación y configuración base de FW01 y FW02

**De qué trata:** todo el montaje de los firewalls, en orden. Primero se comprobó qué VHID libres había en la red del aula y se guardó una copia de la red de Proxmox. Después se crearon las dos VMs y se instaló OPNsense en cada una. Luego se asignaron las interfaces y las IP de LAN y WAN por consola y se pasó el asistente web. Por último se crearon las primeras reglas (SYNC y TEMPORAL). Incluye la incidencia del DHCP del aula en FW02 (P20).

| Fichero | Qué se ve |
| --- | --- |
| `01-proxmox-escaneo-vhid-carp-aula.jpg` | Consola de proxmoxAB con `tcpdump` de anuncios VRRP/CARP en la red del aula: ya se usan el **vrid 8** (desde 192.168.202.38) y el **vrid 34** (desde 192.168.202.35), por eso elegimos el VHID 7 |
| `02-proxmox-backup-red-y-versiones-opnsense.png` | Preparación antes de tocar la red. Se ven las copias de la configuración de red de Proxmox (`/root/interfaces.bak`, `interfaces.pre-ad` y la nueva **`interfaces.pre-firewall`** del 17/11), que sirven para volver atrás si algo falla. También se ve la lista de versiones de OPNsense publicadas (de la 24.7 a la **26.7**), consultada para descargar la más reciente, y la carpeta de ISO de Proxmox donde se guarda |
| `03-proxmox-iso-opnsense-checksum-ok.png` | Descarga de `OPNsense-26.7-dvd-amd64.iso.bz2` (471 MB) y su SHA256, que coincide con el publicado |
| `04-proxmox-vms-fw01-fw02-creadas.png` | Creación de las dos VMs de los firewalls y su configuración (`qm config` de FW01):<br>• VMs **113 (FW01)** y **114 (FW02)**<br>• 2 núcleos tipo `host`, 4 GB de RAM y disco de 20 GB en `local-lvm`<br>• ISO de OPNsense montada en ide2 y arranque automático (`onboot: 1`)<br>• 5 tarjetas de red: `net0` en `vmbr0` (WAN, red del aula) y `net1` a `net4` en `vmbr1` con las VLAN 40, 50, 100 y 99 |
| `05-fw01-modo-live-lan-en-vtnet0-riesgo-dhcp.jpg` | Modo live de OPNsense en FW01: por defecto asigna **LAN → vtnet0**, que es la red del aula; con un DHCP activo en esa LAN habría repartido IPs al aula (P17) |
| `06-proxmox-link-down-wan-durante-instalacion.png` | Se «desenchufa» el cable virtual de la WAN (`link_down=1` en `net0`) de las VMs 113 y 114 mientras se instala OPNsense. El modo live de OPNsense pone su LAN en la tarjeta que está en la red del aula y podría repartir IPs por DHCP a los equipos de clase (P17). Con la WAN desconectada no hay riesgo |
| `07-fw01-instalador-menu.jpg` | Menú del instalador de OPNsense 26.7, que pregunta con qué sistema de ficheros instalar. **ZFS** es moderno y avanzado (instantáneas, comprobación de datos), pero gasta más RAM. **UFS** es el clásico de FreeBSD: sencillo y ligero. Elegimos UFS |
| `08-fw01-confirmar-disco-da0.jpg` | El instalador pide confirmación para borrar el disco `da0`, que es el disco virtual de 20 GB de la VM. OPNsense se instala ocupando todo el disco, así que hay que borrarlo. Es una VM nueva y el disco estaba vacío, así que no se pierde nada |
| `09-fw01-instalando.jpg` | Progreso de la instalación en FW01 |
| `10-fw01-configuracion-final-root.jpg` | *Final Configuration*: cambio de la contraseña de root y *Complete Install* |
| `11-fw02-instalando.jpg` | Progreso de la instalación en FW02 |
| `12-fw01-asignacion-interfaces.jpg` | En la consola de FW01 se dice qué tarjeta de red hace cada función. `vtnetX` es el nombre que da FreeBSD (la base de OPNsense) a las tarjetas VirtIO de Proxmox: `vtnet0` es la `net0`, `vtnet1` la `net1` y así sucesivamente. Queda: WAN → vtnet0 (aula), LAN → vtnet1 (VLAN 40), OPT1 → vtnet2 (VLAN 50), OPT2 → vtnet3 (VLAN 100) y OPT3 → vtnet4 (VLAN 99, SYNC) |
| `13-fw01-lan-wan-configuradas.jpg` | Menú de consola de FW01 (OPNsense 26.7): LAN `192.168.40.2/24` y WAN `192.168.202.84/22`; las OPT todavía sin IP |
| `14-fw01-ping-internet-ok.jpg` | Opción 7 (*Ping host*) desde FW01 a `8.8.8.8`: 3 paquetes, 0 % perdidos, unos 11 ms |
| `15-fw02-asignacion-interfaces.jpg` | La misma asignación de interfaces en FW02 |
| `16-fw02-incidencia-dhclient-antiguo.png` | Incidencia P20: FW02 había cogido una IP del DHCP del aula (192.168.200.67) en vez de la fija. La causa eran procesos `dhclient` (el programa que pide IP por DHCP) que se habían quedado en marcha en `vtnet0` y `vtnet1` desde antes de poner las IP fijas. Se resolvió reiniciando los dos firewalls |
| `17-fw02-reinicio-limpio-lan-wan.jpg` | FW02 después del reinicio limpio: LAN `192.168.40.3/24` y WAN `192.168.202.85/22` |
| `18-fw01-reinicio-limpio-lan-wan.jpg` | FW01 después del reinicio limpio: LAN `192.168.40.2/24` y WAN `192.168.202.84/22` |
| `19-proxmox-ping-y-web-gui-ambos-fw-ok.png` | Desde proxmoxAB: ping a 192.168.40.2 y 192.168.40.3 correcto y web de FW01 y FW02 con **HTTP 200** |
| `20-fw01-asistente-datos-generales.png` | Asistente web de FW01: hostname `fw01`, dominio `cibernova.local`, zona `Europe/Madrid`, DNS 8.8.8.8 y 1.1.1.1 y Unbound activado |
| `21-fw01-asistente-wan-gateway.png` | Paso de la WAN en el asistente web de FW01: IP fija `192.168.202.84/22` y puerta de enlace `192.168.200.254` (el router del aula). Se desmarca **Block RFC1918 Private Networks**, una opción que bloquea en la WAN las IP privadas (192.168.x.x, 10.x.x.x…). Nuestra WAN es la red privada del aula, así que con ese bloqueo no saldría nada |
| `22-fw01-asistente-terminado.jpg` | Final del asistente web de FW01 (*Finished initial configuration!*): la configuración básica (nombre, dominio, DNS, LAN y WAN) ya está aplicada. Arriba se ve `root@fw01.cibernova.local`, es decir, el usuario root conectado al equipo `fw01` del dominio `cibernova.local`. Eso confirma que se aplicaron el nombre y el dominio |
| `23-fw01-reglas-sync-clientes-dmz.jpg` | *Firewall: Rules* de FW01: regla flotante **TEMPORAL** que permite todo desde CLIENTES y DMZ (se restringe en la Fase 3), reglas por defecto de la LAN y regla **SYNC** que permite pfsync y XMLRPC entre FW01 y FW02 |
| `24-fw02-asistente-datos-generales.jpg` | Asistente web de FW02: hostname `fw02` con los mismos datos que FW01 |
| `25-fw02-asistente-terminado.jpg` | *Finished initial configuration!* en FW02 (`root@fw02.cibernova.local`) |
| `26-fw02-interfaces-configuradas.jpg` | *Interfaces: Overview* de FW02: WAN `192.168.202.85/22` con gateway `192.168.200.254`, LAN `192.168.40.3/24`, CLIENTES `192.168.50.3/24`, DMZ `192.168.100.3/24` y SYNC `192.168.99.2/24` |
| `27-fw02-regla-sync-aplicada.jpg` | Reglas de FW02 con la regla **SYNC** aplicada. OPNsense bloquea por defecto todo el tráfico en una interfaz nueva. Esta regla permite el tráfico entre FW01 y FW02 por la VLAN 99 para que puedan sincronizarse (pfsync y XMLRPC). Se crea a mano en los dos, porque sin ella FW02 no podría recibir la sincronización. El resto de reglas, como la TEMPORAL, le llegan después desde FW01 |

## 19/11/2026 — Firewalls en HA, DC02, estructura de AD y DHCP con failover

**De qué trata:** la sesión con más avances de la Fase 1. Los firewalls pasan a funcionar en alta disponibilidad y sustituyen a Proxmox como router. Se añade el segundo controlador de dominio (DC02), se crea la estructura de Active Directory y se monta el DHCP con dos servidores en failover. Al final se ajustan la RAM y la CPU de todas las VMs.

Carpeta [`19-11/`](19-11/). Estas capturas se enlazan en los apartados 6.4, 8.1 y 11.3 de la memoria. El zip de la sesión traía también las capturas 24 a 27 de `04-firewalls`, que son las del 17/11 y ya están en [`17-11/04-firewalls/`](17-11/04-firewalls/).

### `04-firewalls/` — HA, VIP CARP, NAT, corte de red y failover

**De qué trata:** terminar la alta disponibilidad de los firewalls y ponerlos en servicio. FW01 copia a FW02 su configuración y las conexiones abiertas; los dos comparten las IP de puerta de enlace (VIP CARP) y las redes internas salen a Internet por la VIP de la WAN (NAT). Después se hizo el corte: Proxmox dejó de ser el router. Por último se probó el failover apagando FW01 con un ping en marcha, que no se cortó.

La numeración sigue la de [`17-11/04-firewalls/`](17-11/04-firewalls/).

| Fichero | Qué se ve |
| --- | --- |
| `28-fw01-ha-ajustes.jpg` | Configuración de la alta disponibilidad en FW01 (*System: High Availability: Settings*). Se le dice que copie a FW02 (`192.168.99.2`), por la interfaz SYNC, dos cosas: el estado de las conexiones abiertas (pfsync), para que no se corten si FW01 cae, y la configuración (XMLRPC), con el usuario `root` y todos los servicios marcados. La contraseña no aparece en la captura |
| `29-fw01-ha-conectado-con-fw02.jpg` | Comprobación de que FW01 se comunica con FW02 (*High Availability: Status*). FW01 consigue leer las versiones de FW02 (firmware, base y kernel 26.7), así que la conexión por XMLRPC funciona. Desde aquí se pulsa *Synchronize and reconfigure all* para copiar la configuración de FW01 a FW02 |
| `30-fw01-carp-wan-master.jpg` | Estado de la VIP de la WAN en FW01 (*Virtual IPs: Status*): `192.168.202.86` con **VHID 7** en **MASTER**, es decir, ahora mismo la tiene FW01. *freq. 1/0* son los dos valores de CARP: anuncia cada 1 segundo y con prioridad 0 (*advskew*), la más alta. Por eso FW01 es el que manda mientras esté encendido |
| `31-fw02-carp-wan-backup.jpg` | La misma VIP vista en FW02: VHID 7 en **BACKUP**, esperando por si FW01 cae. Su *freq. 1/100* indica que anuncia con prioridad 100, peor que la 0 de FW01, así que solo se queda la VIP si deja de oír a FW01. Las capturas 30 y 31 juntas demuestran que la pareja CARP funciona |
| `32-fw01-nat-salida-vip.jpg` | NAT de salida de FW01 (*Firewall: NAT: Source NAT*) en modo **Hybrid**: OPNsense mantiene sus reglas automáticas y además acepta reglas manuales. La regla manual cambia la IP de origen de todo lo que sale de las redes internas (alias `REDES_INTERNAS`: VLAN 40, 50 y 100) por la VIP `192.168.202.86`. Así, aunque salga por FW02 tras un fallo, la IP pública sigue siendo la misma |
| `33-proxmox-corte-vmbr1-40-a-punto-4.jpg` | El momento del corte en la consola de proxmoxAB: Proxmox deja de ser el router. `vmbr1.40` pasa a la **192.168.40.4** (la .1 queda libre para la VIP de los firewalls) y la tabla `POSTROUTING` sale vacía, sin las reglas MASQUERADE, así que Proxmox ya no hace NAT. Los avisos `post-down` salen porque esas reglas ya se habían borrado (P24) y no afectan |
| `34-fw02-todas-vip-backup.jpg` | Estado normal de FW02 antes de la prueba de failover: sus cuatro VIP (WAN con VHID 7, LAN 40, CLIENTES 50 y DMZ 100) están en **BACKUP**. Esto confirma que FW01 lleva todas las puertas de enlace y que FW02 está preparado para relevarlo |
| `35-proxmox-tras-corte-rutas-y-pings-ok.jpg` | Comprobación después del corte. Las rutas de proxmoxAB mandan las VLAN 50 y 100 a través de los firewalls (`via 192.168.40.1`). Los pings responden a la VIP (.40.1), a FW01 (.40.2), a FW02 (.40.3), a Ansible (.40.5), a CMK (.40.20), a WEB01 (.100.30) y a DB01 (.40.40): la red sigue funcionando con el nuevo router |
| `36-ansible-internet-por-firewall-ok.jpg` | Prueba de salida a Internet desde la VM Ansible (192.168.40.5) con `ping 8.8.8.8` sin pérdidas. Ahora el tráfico ya no pasa por Proxmox, sino por la VIP `192.168.40.1` de los firewalls y su NAT. Este mismo ping se deja en marcha para la prueba de failover de la captura 37 |
| `37-failover-ping-sin-cortes-fw01-apagado.jpg` | **Prueba de failover**: se apaga FW01 mientras sigue el ping de la captura 36. `icmp_seq` es el número de cada ping; si se perdiera alguno, habría un salto en la numeración. No hay ninguno, así que FW02 tomó el relevo sin cortar la conexión, gracias a CARP (la VIP) y a pfsync (las conexiones abiertas) |
| `38-failover-fw02-master.jpg` | FW02 durante el failover, con FW01 apagado: sus cuatro VIP han pasado de BACKUP a **MASTER**. Ahora FW02 hace de puerta de enlace y de NAT para todas las redes. Junto con la captura 37, demuestra que la alta disponibilidad funciona |
| `39-ansible-inventario-proxmox-40-4.png` | Ajustes en Ansible después del corte, para que pueda seguir gestionando Proxmox. Antes, Ansible se conectaba a Proxmox por la `192.168.40.1`, pero esa IP ahora es la VIP de los firewalls: sin el cambio, Ansible intentaría entrar por SSH en un firewall. Por eso el inventario apunta a la nueva IP de Proxmox, la `192.168.40.4`. Además, en el playbook general `cibernova-dominio.yml` se comenta (se desactiva) el paso 7, `proxmox-vlan50-relay.yml`, que preparaba la VLAN 50 en Proxmox: ya no hace falta, porque esa red la dan los firewalls |

### `05-dc02/` — Preparación, promoción y réplica de DC02

**De qué trata:** añadir un segundo controlador de dominio para que AD y DNS no dependan solo de DC01. Se instalaron los drivers VirtIO, se configuraron la IP `192.168.40.11`, el DNS y WinRM, y se comprobó que su SID de máquina es distinto del de DC01. Después se promovió a controlador de dominio y se verificó que los dos DC se replican sin errores.

| Fichero | Qué se ve |
| --- | --- |
| `01-dc02-instalador-guest-tools.jpg` | Primer paso con DC02 (VM 101): instalar los drivers VirtIO, igual que en DC01. Se ve el instalador `virtio-win-guest-tools`, que está en el CD E: (`virtio-win-0.1.302`). Sin estos drivers, Windows no reconoce la tarjeta de red de Proxmox |
| `02-dc02-guest-tools-instaladas.jpg` | Fin de la instalación de los drivers en DC02 (*Installation Successfully*). A partir de aquí Windows ya ve la tarjeta de red y se le puede configurar la IP |
| `03-dc02-ip-dns-winrm-por-agente.png` | Configuración de DC02 lanzada desde proxmoxAB con `qm guest exec`, que ejecuta órdenes dentro de la VM a través del agente QEMU sin abrir la consola. Resultados: IP fija `192.168.40.11`, conexión correcta con DC01, el DNS encuentra el controlador del dominio (registro SRV de `dc01.cibernova.local`, puerto 389) y WinRM en marcha y automático, listo para Ansible |
| `04-dc02-renombrado-sid-distinto.png` | Comprobación del SID de máquina, el identificador único de cada Windows. DC01 (`S-1-5-21-3903391704-…`) y DC02 (`S-1-5-21-654049888-…`) tienen SID distintos. Es imprescindible antes de promover DC02: dos máquinas con el mismo SID dan errores en el dominio, como ya pasó con DC01 (P15) |
| `05-dc02-replicacion-ok.jpg` | DC02 ya es controlador de dominio y se comprueba la réplica con `repadmin /replsummary`: **0 errores** en los dos sentidos y las 5 particiones de AD replicadas. Además están publicadas `SYSVOL` y `NETLOGON` (las carpetas compartidas que necesitan los DC) y el DNS devuelve `dc01` y `dc02`. El dominio ya no depende de un solo servidor |

### `06-dhcp01/` y `07-dhcp02/` — Drivers VirtIO

**De qué trata:** primer paso para preparar los dos servidores DHCP. Igual que en DC01 y DC02, se instalaron los drivers VirtIO para que Windows reconozca la tarjeta de red y el disco. Sin ellos no se pueden configurar la red ni WinRM, ni unirlos al dominio.

| Fichero | Qué se ve |
| --- | --- |
| `06-dhcp01/01-dhcp01-guest-tools-instaladas.jpg` | Drivers VirtIO instalados en DHCP01 (VM 102), con el CD `virtio-win-0.1.302` en D:. Es el mismo paso que en DC01 y DC02 y hace falta para que Windows vea la tarjeta de red antes de configurarle la IP y unirlo al dominio |
| `07-dhcp02/01-dhcp02-guest-tools-instaladas.jpg` | Lo mismo en DHCP02 (VM 104), con el CD en E:. Con los dos servidores DHCP ya con red, se pueden unir al dominio y montar el failover (subcarpeta `08`) |

### `08-ad-estructura-dhcp/` — OUs, unión al dominio y DHCP

**De qué trata:** tres playbooks de Ansible seguidos. El primero crea la estructura de Active Directory: las unidades organizativas (OU) y la directiva de contraseñas y bloqueo. El segundo une DHCP01 y DHCP02 al dominio. El tercero crea el ámbito DHCP de la VLAN 50 y el failover entre los dos servidores, que se reparten las IPs al 50 % y se cubren si uno cae.

| Fichero | Qué se ve |
| --- | --- |
| `01-ad03-ous-directiva.png` | Playbook `ad-03-estructura.yml` ejecutado en DC01: crea las unidades organizativas (OU), las carpetas de AD donde se ordenan usuarios, grupos y equipos, y la directiva de contraseñas y bloqueo de cuentas. Con `redircmp`, los equipos nuevos van a `OU=Puestos` en lugar del contenedor por defecto. `ok=5 changed=5 failed=0`: todo creado sin errores |
| `02-ad04-dhcp-unidas-dominio.png` | Playbook `ad-04-unir-servidores.yml`: pone como DNS de DHCP01 y DHCP02 a DC01 y DC02 y los une al dominio en `OU=Servidores`. Después comprueba el canal seguro, la relación de confianza entre cada servidor y el dominio. Resultado: `DHCP01 -> cibernova.local` y `DHCP02 -> cibernova.local`, con `failed=0` |
| `03-dhcp-ambito-failover-ok.png` | Playbook `dhcp-01-failover.yml`. Autoriza los dos servidores en AD (un DHCP no autorizado no reparte IPs en un dominio) y crea el ámbito de la VLAN 50 con sus opciones. Después configura el failover `CN-DHCP01-DHCP02` en **LoadBalance 50 %**: cada servidor reparte la mitad de las IPs y, si uno cae, el otro atiende a todos. Estado **Normal**: los dos se ven y están sincronizados |

### `09-redimensionado/` — RAM y CPU

**De qué trata:** ajustar los recursos de cada VM a la carga real de su servicio, para no reservar memoria y núcleos que no se usan. Quedaron 36 vCPU y 78 GB asignados de los 128 GB del servidor. La captura muestra los núcleos y la memoria de cada VM después del cambio y la memoria total del host.

| Fichero | Qué se ve |
| --- | --- |
| `01-proxmox-recursos-vms-tras-cambio.png` | Resultado del redimensionado: núcleos, memoria y tipo de CPU de cada VM después de ajustarlos a lo que necesita su servicio, y la memoria del servidor (125 GB en total, 43 GB en uso en ese momento). FILES01, FILES02 y BACKUP estaban apagadas. El reparto final es de 36 vCPU y 78 GB asignados de 128 GB |


## 23/11/2026 — Comprobaciones, relay DHCP y Checkmk

Carpeta [`23-11/`](23-11/). Son las seis capturas de la sesión que se citan en la bitácora (B20).

| Fichero | Sección | Qué se ve |
| --- | --- | --- |
| `23-11/01-proxmox-red-nodo.jpg` | 3 (bitácora del 23/11) | Red de proxmoxAB antes de tocar nada en la sesión |
| `23-11/02-proxmox-dc01-opciones-arranque.jpg` | 3 (bitácora del 23/11) | Opciones de la VM 100 (DC01) en Proxmox: *Iniciar al arranque* en Sí, orden `order=2,up=120` y agente QEMU activado |
| `23-11/03-fw01-dhcrelay-configuracion.jpg` | 3 (bitácora del 23/11) | Configuración del relay DHCP de la VLAN 50 en FW01 |
| `23-11/04-fw01-dhcrelay-log-cliente-vlan50.jpg` | 3 (bitácora del 23/11) | *Services: DHCRelay: Log File* en FW01: peticiones BOOTREQUEST del cliente de la VLAN 50 reenviadas a DHCP01 (192.168.40.12) |
| `23-11/05-checkmk-dashboard-general.jpg` | 3 (bitácora del 23/11) | Dashboard general de Checkmk |
| `23-11/06-checkmk-dashboard-virtualizadores.jpg` | 3 (bitácora del 23/11) | Dashboard de virtualizadores de Checkmk |

## 24/11/2026 — Alta de usuarios, grupos y permisos

**De qué trata:** dar de alta a los 89 empleados del Anexo I con sus grupos, sus permisos y las cuentas especiales, con un script de PowerShell que lee el CSV (`scripts/alta-usuarios.ps1`) y que se lanza desde Ansible (`ad-05-usuarios.yml`). Antes de tocar el dominio real se probó entero en un dominio aislado (una VM clonada de DC01 en una VLAN sin nadie más), y después se ejecutó en `cibernova.local` con snapshots previos en los dos controladores. El detalle está en el apartado 11.4 de la memoria.

**Qué hay en las capturas:** el resultado en Active Directory (OU, becaria con su caducidad, horario y grupos, los grupos DL_ y el AGDLP, quién es administrador del dominio y la PSO de 15 caracteres), los dos logs que demuestran que el script es idempotente, la réplica en DC02 y el repositorio ya ordenado en GitHub.

### `11-alta-usuarios/` — Resultado del alta y evidencias

| Fichero | Qué se ve |
| --- | --- |
| `01-ad-ou-usuarios.png` | Árbol de OU de `CiberNova` en DC01, con los 16 usuarios de Desarrollo dentro de la OU de su departamento. Cada empleado va a la OU que le toca según el CSV |
| `02-ad-becaria-caducidad.png` | Pestaña *Cuenta* de una becaria: cambio de contraseña en el siguiente inicio de sesión y caducidad el 30/06/2027, que es lo que pide el Anexo para las becas |
| `03-ad-becaria-horario.png` | Sus horas de inicio de sesión: de lunes a viernes, de 8:00 a 15:00. Fuera de esa franja no puede entrar |
| `04-ad-becaria-grupos.png` | Sus grupos: `G_Becarios_Desarrollo` y `G_Sede_Barcelona`, y ningún `G_Desarrollo`. Es la prueba 1 del Anexo: una becaria no tiene los permisos de la plantilla de su departamento |
| `05-ad-grupos-dl.png` | OU `DominioLocal` con los grupos `DL_`; en la descripción de cada uno, la carpeta y el nivel de acceso (C de consulta, M de modificación, L de lectura o el de denegar) |
| `06-ad-agdlp-presupuestos.png` | AGDLP en una imagen: `DL_Administracion_Presupuestos_M` no contiene usuarios, contiene al grupo global `G_Comercial`. El permiso se da al grupo local de dominio y la gente entra por su grupo global |
| `07-ad-admins-dominio.png` | *Admins. del dominio*: solo el Administrador y `G_Adm_Sistemas`, que es donde están las seis cuentas `adm.`. Las cuentas del día a día, incluidas las de Sistemas, no son administradoras del dominio |
| `08-ad-pso-15.png` | La PSO `PSO_15_Caracteres` (15 caracteres, historial de 10, 90 días, bloqueo a los 5 intentos durante 15 minutos) y los grupos a los que se aplica: `G_Adm_Sistemas`, `G_Direccion` y `G_Sistemas` |
| `09a-ad-log-alta.png` | Final del log de la ejecución real en DC01: creación de los últimos grupos `DL_`, la PSO, el aviso de dónde quedan las contraseñas iniciales y el resumen `Cambios: 363 · cuentas creadas: 101 · avisos: 2 · errores: 0` |
| `09b-ad-log-segunda-pasada.png` | Log de la segunda pasada, lanzada justo después: `Cambios: 0 · cuentas creadas: 0 · avisos: 2 · errores: 0`. Es la evidencia de que el script es idempotente: lo que ya está bien no se vuelve a tocar |
| `10-github-scripts-alta-usuarios.jpg` | Carpeta `scripts/` del repositorio con el script y la carpeta `datos/` (el CSV del Anexo, `config-alta.psd1` y `grupos-dl.csv`) |
| `11-github-commits-2411.jpg` | Historial de commits del día: el alta de usuarios, la corrección de las rutas y la sincronización del repositorio de la VM Ansible con GitHub |
| `12-ad-dc02-replica.png` | *Usuarios y equipos de Active Directory* conectado a **DC02**: los usuarios de Consultoría ya están ahí. El script solo se ejecutó en DC01; a DC02 han llegado por la replicación del dominio |

## 27/11/2026 — Puesto cliente PC01

**De qué trata:** PC01 es el Windows 11 de pruebas de la VLAN 50. Se instalaron los drivers VirtIO y el agente de QEMU desde la ISO `virtio-win`, se actualizó Windows y se unió al dominio `cibernova.local`. Se enlazan desde la sección 11.5 de la [`memoria`](../../fase1/memoria-fase1.md).

| Archivo | Qué muestra |
| --- | --- |
| `pc01/01-pc01-este-equipo-cd-virtio.jpg` | Este equipo con la unidad de CD de VirtIO |
| `pc01/02-pc01-iso-virtio-guest-tools.jpg` | Contenido de la ISO virtio-win con el instalador de las guest tools |
| `pc01/03-pc01-instalador-guest-tools.jpg` | Instalador de las guest tools |
| `pc01/04-pc01-drivers-virtio-componentes.jpg` | Componentes de drivers VirtIO a instalar |
| `pc01/05-pc01-drivers-virtio-completado.jpg` | Instalación de los drivers completada |
| `pc01/06-pc01-guest-tools-instalado.jpg` | Guest tools instaladas |
| `pc01/07-pc01-actualizacion-windows.jpg` | Actualización de Windows |
| `pc01/08-pc01-tras-union-dominio.jpg` | PC01 tras unirse al dominio |

## 30/11/2026 — Copias de seguridad de FILES01 en BACKUP

Carpeta [`30-11/11-copias/`](30-11/11-copias/). Las 44 capturas del procedimiento, en el mismo orden que las figuras 11.6.1 a 11.6.44 de la memoria: disco nuevo y carpeta compartida en BACKUP, característica de copias en FILES01, copia del volumen de datos y restauración de un fichero borrado.

| Fichero | Sección | Qué se ve |
| --- | --- | --- |
| `30-11/11-copias/01-backup-hardware-antes.jpg` | 11.6 | Hardware de la VM 110 (BACKUP) en Proxmox, con un único disco de sistema de 60 GB. |
| `30-11/11-copias/02-backup-agregar-disco-100G.jpg` | 11.6 | Alta del segundo disco en Proxmox: SCSI 1, almacenamiento local-lvm, 100 GiB y la opción Discard. |
| `30-11/11-copias/03-backup-hardware-scsi1.jpg` | 11.6 | El disco scsi1 de 100 GB añadido en caliente a la VM. |
| `30-11/11-copias/04-backup-disco1-desactivado.jpg` | 11.6 | Administración de discos de BACKUP con el Disco 1 sin conexión. |
| `30-11/11-copias/05-backup-inicializar-gpt.jpg` | 11.6 | Inicialización del Disco 1 con tabla de particiones GPT. |
| `30-11/11-copias/06-backup-formato-ntfs-copias.jpg` | 11.6 | Formato rápido NTFS con la letra F: y la etiqueta copias. |
| `30-11/11-copias/07-backup-resumen-volumen.jpg` | 11.6 | Resumen del asistente de nuevo volumen simple. |
| `30-11/11-copias/08-backup-volumen-F-creado.jpg` | 11.6 | Volumen copias (F:) disponible, con 99,98 GB. |
| `30-11/11-copias/09-backup-carpeta-copias.jpg` | 11.6 | Carpeta F:\\copias creada. |
| `30-11/11-copias/10-backup-compartir-copias.jpg` | 11.6 | Uso compartido avanzado de la carpeta con el nombre copias. |
| `30-11/11-copias/11-backup-seleccionar-grupos.jpg` | 11.6 | Selección de los grupos que van a tener permisos. |
| `30-11/11-copias/12-backup-recurso-permiso-adm-sistemas.jpg` | 11.6 | Permiso de recurso compartido de G\_Adm\_Sistemas: control total. |
| `30-11/11-copias/13-backup-recurso-permiso-svc-backup.jpg` | 11.6 | Permiso de recurso compartido de G\_Svc\_Backup: cambiar. |
| `30-11/11-copias/14-backup-recurso-copias-compartido.jpg` | 11.6 | Recurso publicado como \\\\BACKUP\\copias, ya sin el grupo Todos. |
| `30-11/11-copias/15-backup-ntfs-adm-sistemas-control-total.jpg` | 11.6 | Permisos NTFS sin herencia y sin las entradas de Usuarios, con control total para G\_Adm\_Sistemas. |
| `30-11/11-copias/16-backup-ntfs-svc-backup-modificar.jpg` | 11.6 | Permiso NTFS de G\_Svc\_Backup: modificar. |
| `30-11/11-copias/17-backup-ntfs-permisos-finales.jpg` | 11.6 | Lista final de permisos NTFS de F:\\copias. |
| `30-11/11-copias/18-backup-seguridad-copias-final.jpg` | 11.6 | Pestaña Seguridad de la carpeta al terminar. |
| `30-11/11-copias/19-files01-asistente-servidor-destino.jpg` | 11.6 | Selección del servidor FILES01.cibernova.local en el asistente de roles y características. |
| `30-11/11-copias/20-files01-caracteristica-copias-windows-server.jpg` | 11.6 | Característica Copias de seguridad de Windows Server marcada. |
| `30-11/11-copias/21-files01-confirmar-instalacion.jpg` | 11.6 | Confirmación de la instalación. |
| `30-11/11-copias/22-files01-instalacion-correcta.png` | 11.6 | Instalación de la característica completada. |
| `30-11/11-copias/23-files01-consola-wbadmin.png` | 11.6 | Consola de Copias de seguridad de Windows Server, en Copia de seguridad local. |
| `30-11/11-copias/24-files01-copia-unica-opciones.png` | 11.6 | Hacer copia de seguridad una vez, con la opción de opciones diferentes. |
| `30-11/11-copias/25-files01-configuracion-personalizada.png` | 11.6 | Tipo de copia personalizada. |
| `30-11/11-copias/26-files01-elemento-datos-F.png` | 11.6 | Selección del volumen DATOS (F:). |
| `30-11/11-copias/27-files01-elementos-seleccionados.png` | 11.6 | Elementos incluidos en la copia. |
| `30-11/11-copias/28-files01-destino-carpeta-remota.png` | 11.6 | Destino en carpeta compartida remota. |
| `30-11/11-copias/29-files01-confirmacion-copia.jpg` | 11.6 | Confirmación de la copia antes de lanzarla. |
| `30-11/11-copias/30-files01-progreso-copia.png` | 11.6 | Progreso de la copia. |
| `30-11/11-copias/31-files01-copia-completada.png` | 11.6 | Copia completada, con 123,75 MB transferidos. |
| `30-11/11-copias/32-files01-ultima-copia-correcta.png` | 11.6 | Última copia correcta el 30/11/2026 a las 18:54. |
| `30-11/11-copias/33-files01-fichero-prueba-antes.png` | 11.6 | Fichero prueba-restauracion.txt en la carpeta Intercambio antes de borrarlo. |
| `30-11/11-copias/34-files01-fichero-borrado.png` | 11.6 | La carpeta Intercambio vacía después de borrar el fichero. |
| `30-11/11-copias/35-files01-recuperar-introduccion.png` | 11.6 | Asistente de recuperación, con la copia guardada en este servidor. |
| `30-11/11-copias/36-files01-recuperar-fecha.png` | 11.6 | Selección de la fecha de la copia. |
| `30-11/11-copias/37-files01-recuperar-credenciales.png` | 11.6 | Petición de credenciales para acceder a la carpeta compartida. |
| `30-11/11-copias/38-files01-recuperar-archivos-carpetas.png` | 11.6 | Tipo de recuperación: archivos y carpetas. |
| `30-11/11-copias/39-files01-problema-acceso-denegado.png` | 11.6 | Error al examinar la copia: acceso denegado en DATOS (F:). |
| `30-11/11-copias/40-files01-recuperar-seleccion-fichero.png` | 11.6 | Selección del fichero que se va a recuperar. |
| `30-11/11-copias/41-files01-recuperar-opciones.png` | 11.6 | Opciones de recuperación: ubicación original, crear copias y restaurar los permisos (ACL). |
| `30-11/11-copias/42-files01-recuperar-confirmacion.png` | 11.6 | Confirmación de la recuperación. |
| `30-11/11-copias/43-files01-recuperacion-completada.png` | 11.6 | Recuperación completada, con 1 KB de 1 KB. |
| `30-11/11-copias/44-files01-fichero-restaurado.png` | 11.6 | El fichero de nuevo en la carpeta Intercambio. |

## 01/12/2026 — Pruebas del Anexo I

Carpeta [`01-12/pruebas-anexo-i/`](01-12/pruebas-anexo-i/). Capturas de las 15 pruebas, en el mismo orden que las figuras 11.7.1 a 11.7.24 de la memoria; el nombre lleva el número de figura y el de la prueba.

| Fichero | Sección | Qué se ve |
| --- | --- | --- |
| `01-12/pruebas-anexo-i/01-nerea-ruiz-primer-inicio-cambio-contrasena.png` | 11.7 | Primer inicio de sesión de nerea.ruiz en CN-PC01: Windows obliga a poner una contraseña nueva. |
| `01-12/pruebas-anexo-i/02-prueba01-nerea-ruiz-codigo-lectura.png` | 11.7 | Prueba 1. Acceso efectivo de nerea.ruiz en Desarrollo\\Codigo: solo lectura; crear, escribir y eliminar, denegados. |
| `01-12/pruebas-anexo-i/03-prueba01-nerea-ruiz-becarios-modificar.png` | 11.7 | Prueba 1. Acceso efectivo de nerea.ruiz en Desarrollo\\Becarios: crear, escribir y eliminar permitidos (Modificar). |
| `01-12/pruebas-anexo-i/04-prueba02-adrian-campos-facturacion-denegado.png` | 11.7 | Prueba 2. Acceso efectivo de adrian.campos en Administracion\\Facturacion: todo denegado. |
| `01-12/pruebas-anexo-i/05-prueba02-adrian-campos-presupuestos-modificar.png` | 11.7 | Prueba 2. Acceso efectivo de adrian.campos en Administracion\\Presupuestos: lectura y escritura permitidas. |
| `01-12/pruebas-anexo-i/06-prueba03-eva-marquez-sanitario-denegado.png` | 11.7 | Prueba 3. Acceso efectivo de eva.marquez en Proyectos\\Sanitario: todo denegado. |
| `01-12/pruebas-anexo-i/07-prueba04-daniel-carrasco-sanitario.png` | 11.7 | Prueba 4. Acceso efectivo de daniel.carrasco en Sanitario: crear y escribir permitidos. |
| `01-12/pruebas-anexo-i/08-prueba04-daniel-carrasco-financiero.png` | 11.7 | Prueba 4. Acceso efectivo de daniel.carrasco en Financiero: crear y escribir permitidos. |
| `01-12/pruebas-anexo-i/09-prueba05-irene-moreno-nominas-denegado.png` | 11.7 | Prueba 5. Acceso efectivo de irene.moreno en RRHH\\Nominas: todo denegado. |
| `01-12/pruebas-anexo-i/10-prueba06-rosa-martinez-nominas-lectura.png` | 11.7 | Prueba 6. Acceso efectivo de rosa.martinez en Nominas: leer permitido; escribir y eliminar, denegados. |
| `01-12/pruebas-anexo-i/11-prueba07-eva-marquez-buzon-denegado.png` | 11.7 | Prueba 7. Acceso efectivo de eva.marquez sobre buzon-adrian.txt, cuyo propietario es Adrián Campos: todo denegado, incluida la lectura. |
| `01-12/pruebas-anexo-i/12-prueba08-eva-marquez-intercambio-lectura.png` | 11.7 | Prueba 8. Acceso efectivo de eva.marquez sobre intercambio-adrian.txt: leer permitido; escribir y eliminar, denegados. |
| `01-12/pruebas-anexo-i/13-prueba09-javier-lozano-primer-inicio.png` | 11.7 | Prueba 9. Primer inicio de sesión de javier.lozano en CN-PC01: «Se cambió su contraseña». |
| `01-12/pruebas-anexo-i/14-prueba09-javier-lozano-escritorio.png` | 11.7 | Prueba 9. Escritorio de javier.lozano con prueba9.txt antes de cerrar sesión. |
| `01-12/pruebas-anexo-i/15-prueba10-recepcion-fondo-original.png` | 11.7 | Prueba 10. Primer inicio de sesión de recepcion.bcn con el fondo original. |
| `01-12/pruebas-anexo-i/16-prueba10-recepcion-fondo-rojo.png` | 11.7 | Prueba 10. Fondo cambiado a rojo liso antes de cerrar sesión. |
| `01-12/pruebas-anexo-i/17-prueba10-recepcion-fondo-no-conservado.png` | 11.7 | Prueba 10. Segundo inicio de sesión: vuelve el fondo original y el cambio no se ha guardado. |
| `01-12/pruebas-anexo-i/18-prueba11-izan-moreno-fuera-de-horario.png` | 11.7 | Prueba 11. izan.moreno fuera de horario: «Tu cuenta tiene restricciones de tiempo que no te dejan iniciar la sesión ahora». |
| `01-12/pruebas-anexo-i/19-prueba11-izan-moreno-consola-proxmox.jpg` | 11.7 | Prueba 11. El mismo aviso visto en la consola de la VM 115 (PC01) en Proxmox. |
| `01-12/pruebas-anexo-i/20-prueba12-cuota-nerea-ruiz-500mb.png` | 11.7 | Prueba 12. Cuota de F:\\Empresa\\Personales\\nerea.ruiz en FSRM: límite de 500 MB con la plantilla CN-Personal-500MB. |
| `01-12/pruebas-anexo-i/21-prueba13-hugo-pascual-comercial-lectura.png` | 11.7 | Prueba 13. Acceso efectivo de hugo.pascual en Departamentos\\Comercial: leer permitido; crear y escribir, denegados. |
| `01-12/pruebas-anexo-i/22-prueba14-marta-vidal-personal-denegado.png` | 11.7 | Prueba 14. Acceso efectivo de marta.vidalr (Marta Vidal Rey) en Personales\\marta.vidal: todo denegado. |
| `01-12/pruebas-anexo-i/23-prueba15-evento-4663-cuenta.png` | 11.7 | Prueba 15. Evento 4663 del 01/12/2026 a las 17:07:32 con la cuenta CIBERNOVA\\daniel.carrasco. |
| `01-12/pruebas-anexo-i/24-prueba15-evento-4663-objeto.png` | 11.7 | Prueba 15. El mismo evento: objeto F:\\Empresa\\Proyectos\\Sanitario\\prueba-p15-sanitario.txt. |

## 02/12/2026 — Revisión final y verificación de la Fase 1

**De qué trata:** última sesión práctica antes de la entrega del 04/12. Comprobamos que los servicios mínimos responden, corregimos la hora y SSSD de las Linux del dominio, registramos los agentes de Checkmk con TLS, cerramos los pendientes del alta de usuarios (recepcion.bcn limitada a CN-PC01 y caducidad de auditor.ext) y repetimos la prueba 10. Al final repasamos todos los servidores frente a los requisitos de la Fase 1, solo leyendo y sin cambiar nada. Se enlazan desde la sección 10 y el apartado 11.8 de la [`memoria`](../../fase1/memoria-fase1.md); el resultado de la verificación está también en [`verificacion-final-fase1.md`](../../fase1/verificacion-final-fase1.md).

Carpeta [`02-12/`](02-12/). El número del nombre es el orden en que se hicieron las capturas durante la sesión.

### `10-checkmk/` — Checkmk

| Fichero | Figura | Qué se ve |
| --- | --- | --- |
| `10-checkmk/05-checkmk-registro-tls-proxmoxab.png` | 10.1 | Segunda ejecución de checkmk-02-registro-tls.yml: los equipos ya registrados se saltan y solo cambia proxmoxab, el que faltaba. |
| `10-checkmk/06-playbook-checkmk-02-registro-tls.png` | 10.2 | El playbook checkmk-02-registro-tls.yml: primero mira el estado del Agent Controller y solo registra el equipo si todavía no está conectado al sitio. El secreto sale del vault y no se muestra en la salida (no_log). |
| `10-checkmk/08-checkmk-estado-tls-registrado-16-equipos.png` | 10.3 | Estado tras el registro: los 16 equipos con TLS. En ese momento aún salían BACKUP y DC02 en CRIT por la hora y el .NET de DC01 en WARN. |
| `10-checkmk/10-windows-resincronizacion-hora-w32tm.png` | 10.4 | w32tm /resync en los Windows miembros: todos vuelven a tomar la hora de DC01 o DC02. |
| `10-checkmk/11-checkmk-estado-final-y-commits.png` | 10.5 | Estado a mitad de la sesión (465 servicios en OK y el CRIT de .NET) y los tres commits del día. |
| `10-checkmk/15-dc01-procesos-dotnet.png` | 10.6 | Procesos .NET de DC01: solo los PowerShell de la sesión de WinRM y ADWS, que es el único permanente. |
| `10-checkmk/16-checkmk-dotnet-dc01-reconocido.png` | 10.7 | El servicio DotNet Memory Management de DC01 reconocido en Checkmk, con el valor del 15,94 % que no cambiaba. |
| `10-checkmk/24-checkmk-web-dashboard-general.png` | 10.8 | Web de Checkmk, Dashboard General: 16 equipos en UP, 466 servicios y la nota con las IP y el orden de arranque. |
| `10-checkmk/25-checkmk-web-main-dashboard.jpg` | 10.9 | Main dashboard: el único aviso es la hora de DC01. En los eventos se ve que entra y sale del WARN y que el .NET de DC01 volvió a OK. |
| `10-checkmk/26-checkmk-web-todos-los-equipos.jpg` | 10.10 | Todos los equipos: los 16 en UP, con el aviso de la hora en cn-dc01. |
| `10-checkmk/27-checkmk-web-check-mk-agent-ok.jpg` | 10.11 | Check_MK Agent en OK en los equipos con agente, versión 2.5.0p18. |
| `10-checkmk/28-checkmk-web-regla-hora-windows.jpg` | 10.12 | Regla de Windows Time service status en la carpeta Windows Server: estrato WARN 7 y CRIT 8. |
| `10-checkmk/29-checkmk-web-regla-hora-linux.jpg` | 10.13 | Regla de Systemd timesyncd en la carpeta Linux: jitter WARN 500 ms y CRIT 1 s. |
| `10-checkmk/30-checkmk-web-problemas-dc01-hora.jpg` | 10.14 | El aviso que queda abierto: desfase de -292 ms de DC01 frente a es.pool.ntp.org, con el aviso a 200 ms. |

### `11-revision-servicios/` — Servicios, Linux del dominio y alta de usuarios

| Fichero | Figura | Qué se ve |
| --- | --- | --- |
| `11-revision-servicios/01-web01-web02-nginx-sftp-rsync.png` | 11.8.1 | WEB01 y WEB02: Nginx activo y HTTP 200, el usuario deploy con /usr/sbin/nologin y el cron de rsync de WEB01 a WEB02. |
| `11-revision-servicios/02-mariadb-replica-db01-db02.png` | 11.8.2 | Réplica de MariaDB: DB01 principal (read_only 0) y DB02 réplica (read_only 1), la misma posición GTID y 0 s de retraso. |
| `11-revision-servicios/03-linux-hora-sincronizada-dc.png` | 11.8.3 | DB01, DB02 y CMK sincronizados con dc01.cibernova.local, con RootDistanceMaxSec=30. |
| `11-revision-servicios/04-linux-sssd-sin-sockets-fallidos.png` | 11.8.4 | SSSD activo, los tres sockets desactivados y ninguna unidad fallida; el grupo g_adm_sistemas sigue resolviendo sus 6 cuentas. |
| `11-revision-servicios/07-diff-linux-01-dominio-y-config-alta.png` | 11.8.5 | Cambios en linux-01-dominio.yml (tarea de los sockets de SSSD) y en config-alta.psd1 (CN-PC01 para recepción y caducidad de auditor.ext). |
| `11-revision-servicios/09-dc01-alta-segunda-pasada-recepcion-auditor-credenciales.png` | 11.8.6 | Segunda pasada del alta: 0 cambios, 0 avisos y 0 errores; recepcion.bcn limitada a CN-PC01, auditor.ext deshabilitada y sin ficheros en C:\CiberNova\credenciales. Las fechas salen como mes/día/año. |

### `11-prueba-10/` — Prueba 10 repetida

**De qué trata:** recepcion.bcn ya solo puede iniciar sesión en CN-PC01 y tiene contraseña nueva, así que repetimos la prueba 10 del Anexo I: con el perfil obligatorio, los cambios no se guardan al cerrar sesión.

| Fichero | Figura | Qué se ve |
| --- | --- | --- |
| `11-prueba-10/18-prueba10-recepcion-escritorio-inicial.jpg` | 11.8.7 | Prueba 10: recepcion.bcn entra en CN-PC01 con la contraseña nueva. |
| `11-prueba-10/19-prueba10-sesion-recepcion-bcn.png` | 11.8.8 | Prueba 10: Configuración muestra la sesión de Recepción Barcelona. |
| `11-prueba-10/20-prueba10-cambio-de-tema.png` | 11.8.9 | Prueba 10: cambiamos el tema de Windows. |
| `11-prueba-10/21-prueba10-tema-aplicado-antes-de-cerrar-sesion.png` | 11.8.10 | Prueba 10: el tema oscuro aplicado, antes de cerrar sesión. |
| `11-prueba-10/22-prueba10-segundo-inicio-preparando-perfil.jpg` | 11.8.11 | Prueba 10: al volver a entrar, Windows prepara otra vez el perfil, porque el obligatorio se carga de nuevo desde el servidor. |
| `11-prueba-10/23-prueba10-tema-no-conservado.png` | 11.8.12 | Prueba 10: vuelve el tema claro por defecto; el cambio no se ha guardado. |

### `11-verificacion-final/` — Verificación completa

| Fichero | Figura | Qué se ve |
| --- | --- | --- |
| `11-verificacion-final/14-proxmox-vms-almacenamiento-snapshots.jpg` | 11.8.13 | Estado de proxmoxAB: 16 VMs en marcha, local-lvm al 18,5 %, local al 33,9 % y los 22 snapshots pre-* que quedan. |
| `11-verificacion-final/31-verificacion-linux-red-proxmox.jpg` | 11.8.14 | Verificación de las Linux, la web, las bases de datos, Checkmk, la red y Proxmox (incluye pveversion y el orden de arranque). |
| `11-verificacion-final/32-verificacion-rsync-bd-hora-proxmox-dns.png` | 11.8.15 | Verificación del rsync, el acceso de WEB01 al 3306 de las bases de datos, la hora de Proxmox y el DNS de las Linux. |
| `11-verificacion-final/33-verificacion-dc01-ad-usuarios-politicas-gpo.jpg` | 11.8.16 | Verificación de Active Directory desde DC01: dominio, OU, usuarios, grupos, directivas, becarios, cuentas especiales y GPO. |
| `11-verificacion-final/34-verificacion-dc02-dhcp01-dhcp02.png` | 11.8.17 | Verificación de DC02 y de DHCP01 y DHCP02: ámbito, opciones, concesión de CN-PC01 y conmutación por error en estado Normal. |
| `11-verificacion-final/35-verificacion-dcdiag-sysvol-replicacion.png` | 11.8.18 | dcdiag, SYSVOL y repadmin en los dos DC, con los dos avisos menores. |
| `11-verificacion-final/36-verificacion-files-estructura-auditoria-herencia.png` | 11.8.19 | FILES01: estructura de Empresa, auditoría en Nominas, Expedientes y Sanitario, herencia cortada y eventos de la copia. |
| `11-verificacion-final/37-verificacion-backup-y-estado-windows.png` | 11.8.20 | BACKUP (contenido y permisos de F:\copias) y estado común de los 7 Windows Server, con los días de licencia de evaluación. |
| `11-verificacion-final/38-verificacion-files-recursos-dfs-fsrm-dc02.png` | 11.8.21 | FILES01 y FILES02: recursos con ABE, espacio libre, DFS-R, cuotas FSRM y último evento 4663; y el evento 19 del KDC en DC02. |

### `09-repositorio/` — Repositorio

| Fichero | Qué se ve |
| --- | --- |
| `09-repositorio/12-github-push-commits-0212.png` | Subida a GitHub de los tres commits del día (`263cd7c..ca1c9f0`) |
| `09-repositorio/13-readme-ruta-vault-y-alertas-pendientes.png` | Commit `d88ce2e` con la ruta del vault en el README y los dos avisos que quedaban en ese momento (.NET de DC01 y temperatura de proxmoxAB) |
| `09-repositorio/17-github-push-readme.png` | Subida del commit `d88ce2e` |

## 03/12/2026 — GPO de inicio de sesión, pruebas 7 y 12, copia de MariaDB y movimientos de personal

### `gpo/` — GPO de las cuentas adm. y de servicio

| Fichero | Qué se ve |
| --- | --- |
| `gpo/gpo-01-grupo-cuentas-servicio.png` | Grupo `G_Cuentas_Servicio` |
| `gpo/gpo-01a-seleccion-cuentas-servicio.png` | Selección de las cuentas de servicio que forman el grupo |
| `gpo/gpo-02a-nuevo-gpo-puestos.png` | Creación de la GPO `CN-C-Puestos-Sin-Admin` |
| `gpo/gpo-02-puestos-derechos.png` | Derechos de inicio de sesión denegados en los puestos |
| `gpo/gpo-03-servidores-ambito.png` | Ámbito de la GPO `CN-C-Servicio-Sin-Inicio` (OU Servidores) |
| `gpo/gpo-03a-servidores-denegar-local.png` | *Denegar el inicio de sesión local* en servidores |
| `gpo/gpo-03b-servidores-denegar-rdp.png` | *Denegar inicio de sesión a través de Servicios de Escritorio remoto* en servidores |
| `gpo/gpo-03c-domain-controllers-vinculos.png` | Vínculos de la GPO en Domain Controllers |
| `gpo/gpo-03d-domain-controllers-orden.png` | Orden de los vínculos en Domain Controllers |
| `gpo/gpo-03e-servidores-derechos.png` | Derechos aplicados en los servidores |
| `gpo/gpo-04-pc01-gpupdate.png` | `gpupdate /force` en PC01 |
| `gpo/gpo-05-pc01-adm-denegado.png` | Una cuenta `adm.` no puede iniciar sesión en PC01 |
| `gpo/gpo-06-pc01-usuario-normal-ok.png` | Un usuario normal inicia sesión en PC01 sin problema |
| `gpo/gpo-07-dc01-gpupdate.png` | `gpupdate /force` en DC01 |
| `gpo/gpo-08-dc01-secpol-derechos.png` | `secpol.msc` en DC01 con las directivas aplicadas |

### `movimientos/` — Movimientos de personal (Anexo I, apartado 11)

| Fichero | Qué se ve |
| --- | --- |
| `movimientos/02-movimientos-estado-inicial.png` | Los cuatro movimientos (M1 a M4) en estado *Pendiente* |
| `movimientos/03-movimientos-simulacion.png` | Simulación con `-WhatIf`: 16 cambios simulados, 0 avisos y 0 errores |

### `anexo-i/` — Becarios y pruebas 7 y 12

| Fichero | Qué se ve |
| --- | --- |
| `anexo-i/01-izan-moreno-cambio-contrasena-reactivado.png` | `izan.moreno` vuelve a tener el cambio obligatorio de contraseña |
| `anexo-i/02-nerea-ruiz-cambio-contrasena-reactivado.png` | `nerea.ruiz` vuelve a tener el cambio obligatorio de contraseña |
| `anexo-i/p07-01-luis-buzon-solo-su-fichero.png` | Prueba 7: el buzón de `luis.alvarez` solo muestra su fichero |
| `anexo-i/p07-02-ester-abrir-fichero-luis-denegado.png` | Prueba 7: `ester.guillen` no puede abrir el fichero de Luis |
| `anexo-i/p07-03-ester-buzon-solo-su-fichero.png` | Prueba 7: el buzón de `ester.guillen` solo muestra su fichero |
| `anexo-i/p12-01-fsrm-cuota-500mb-nerea-92-por-ciento.png` | Prueba 12: la carpeta de `nerea.ruiz` al 92 % de su cuota de 500 MB |
| `anexo-i/p12-02-visor-eventos-12325-aviso-90-por-ciento.png` | Prueba 12: evento 12325 de FSRM (aviso al 90 %) en FILES01 |
| `anexo-i/p12-03-nerea-cuota-tras-limpieza.png` | Prueba 12: la cuota de `nerea.ruiz` vuelve al 0 % tras borrar el fichero de prueba |

### `bbdd/` — Copia de MariaDB

| Fichero | Qué se ve |
| --- | --- |
| `bbdd/bbdd-01-mariadb-dump-db02.png` | Volcado de la base `cibernova` desde DB02 |
| `bbdd/bbdd-02-cron-copia-mariadb-db02.png` | Tarea programada diaria a las 02:30 con retención de 7 días |
| `bbdd/bbdd-03-comprobacion-copia-restaurada.png` | Tabla original y tabla restaurada con la misma fila |

## 04/12/2026 — Web, credenciales, vault y cierre

### `web/` — Publicación de la web corporativa

| Fichero | Qué se ve |
| --- | --- |
| `web/web-01-sftp-subida-index-estilos.png` | Subida de `index.html` y `estilos.css` por SFTP con el usuario `deploy` |
| `web/web-02-web01-pagina.png` | La página en WEB01 (`localhost:8081`) |
| `web/web-03-web02-sincronizada.png` | La misma página en WEB02 (`localhost:8082`) tras la sincronización |
| `web/web-04-sftp-jaula-ls.png` | El usuario `deploy` solo ve el contenido de `/var/www` (jaula SFTP) |
| `web/web-04b-sftp-jaula-winscp.png` | La misma jaula vista desde WinSCP |
| `web/web-05-deploy-sin-shell.png` | `deploy` no tiene shell: «This service allows sftp connections only» |
| `web/web-06-md5-web01-web02.png` | Los md5 de `index.html` y `estilos.css` coinciden en WEB01 y WEB02 |

### `cierre/` — Credenciales, DSRM, vault y Proxmox

| Fichero | Qué se ve |
| --- | --- |
| `cierre/cierre-01-dc01-credenciales-borradas.png` | `Test-Path C:\CiberNova\credenciales` → `False` en DC01 |
| `cierre/cierre-02a-dsrm-dc01.png` | Contraseña de DSRM establecida con `ntdsutil` en DC01 |
| `cierre/cierre-02b-dsrm-dc02.png` | Contraseña de DSRM establecida con `ntdsutil` en DC02 |
| `cierre/cierre-02-vault-cifrado.png` | Cabecera cifrada del vault y lista de nombres de variables, sin valores |
| `cierre/cierre-02c-vault-commit.png` | Último commit del vault: una sola contraseña DSRM |
| `cierre/cierre-03-proxmox-vms.png` | Las VMs de servidores en marcha en proxmoxAB |

### `cnadmin/` — Cuenta de administración de los Linux (memoria, DT49)

| Fichero | Qué se ve |
| --- | --- |
| `cnadmin/01-cnadmin-entra-y-sudo-en-5-servidores.jpg` | `cnadmin` entra y tiene sudo en WEB01, WEB02, DB01, DB02 y CMK |
| `cnadmin/02-cnadmin-vm-ansible.jpg` | `cnadmin` en la VM Ansible, con su fichero de sudoers correcto |
| `cnadmin/03-alex-bloqueado-en-los-servidores.jpg` | La cuenta `alex` bloqueada y caducada en los cinco servidores |

### `verificacion/` — Ansible al cierre

| Fichero | Qué se ve |
| --- | --- |
| `verificacion/ansible-ping-servidores-linux.jpg` | `ansible -m ping` con SUCCESS en los cinco Linux y en la VM Ansible |

### `dfs-backup/` — DFS y copias

| Fichero | Qué se ve |
| --- | --- |
| `dfs-backup/dfs-00-espacios-de-nombres.png` | Consola de DFS con el espacio de nombres y el grupo de replicación CN-Empresa |
| `dfs-backup/dfs-00b-namespace-carpetas.png` | Las cuatro carpetas del espacio de nombres: Comun, Departamentos, Personales y Proyectos |
| `dfs-backup/dfs-01-namespace-servidores.png` | Servidores del espacio de nombres: FILES01 y FILES02 habilitados |
| `dfs-backup/dfs-02-replicacion-miembros.png` | Miembros de CN-Empresa: `F:\Empresa` en FILES01 y FILES02 |
| `dfs-backup/dfs-03-replicacion-conexiones.png` | Conexiones de replicación en los dos sentidos |
| `dfs-backup/backup-01-smb-cifrado.png` | Recurso `copias` de BACKUP con `EncryptData = True` |
| `dfs-backup/backup-02-restauracion-rto.png` | Restauración de `F:\Empresa` con `wbadmin`: 135 elementos, 0 errores, 37,8 s |
| `dfs-backup/backup-03-recuento-restaurado.png` | Versión de la copia, tiempo y ficheros restaurados |

### `repo/` — Cierre del repositorio

| Fichero | Qué se ve |
| --- | --- |
| `repo/repo-01-raiz-main-tras-el-cierre.jpg` | Raíz de `main` tras la PR #33 (commit `dc61ade`) |
| `repo/repo-02-etiqueta-fase1-entrega-2026-12-04.jpg` | Etiqueta `fase1-entrega-2026-12-04` sobre `dc61ade` |
| `repo/repo-03-pull-requests-combinadas.jpg` | Pull requests combinadas, de la #24 a la #33 |
| `repo/repo-04-pr31-manual-acceso-credenciales.jpg` | PR #31: acceso y credenciales en el manual y cuenta `cnadmin` |
| `repo/repo-05-pr33-cierre-del-repositorio.jpg` | PR #33: cierre del repositorio |

## 04/12/2026 — Matriz de permisos P-01 a P-44

Evidencias de la [matriz de verificación de permisos](../../fase1/anexos/matriz-permisos-p01-p44.md). Todo son consultas de solo lectura en FILES01.

### `12-matriz-permisos/` — Permisos reales de FILES01

| Fichero | Figura | Qué se ve |
| --- | --- | --- |
| `12-matriz-permisos/01-recursos-compartidos-files01.png` | 01 | Recursos compartidos: `empresa` es la raíz DFS y `Empresa$` (`F:\Empresa`) el destino con los datos. |
| `12-matriz-permisos/02-vinculos-dfs-reparsepoint.png` | 02 | La raíz DFS solo contiene vínculos (`ReparsePoint`). |
| `12-matriz-permisos/03-destinos-dfs-files01-files02.png` | 03 | Cada vínculo DFS tiene destino en FILES01 y FILES02, los dos Online. |
| `12-matriz-permisos/04-permisos-recurso-empresa.png` | 04 | Permisos del recurso `Empresa$`. |
| `12-matriz-permisos/05-acl-ntfs-explicitas.png` | 05 | Permisos NTFS explícitos de la estructura, con tipo y flags de herencia. |
| `12-matriz-permisos/06-herencia-cortada.png` | 06 | Carpetas con la herencia cortada. |
| `12-matriz-permisos/07-deny-proyectos.png` | 07 | Denegar de `DL_Proyectos_Denegar` en Proyectos, Sanitario y Financiero. |
| `12-matriz-permisos/08-personales-propietario.png` | 08 | Ninguna carpeta personal sin permiso para su propietario. |
| `12-matriz-permisos/09-conflicto-deny-sin-resultados.png` | 09 | Ningún usuario del denegar está en los grupos de los proyectos. |
| `12-matriz-permisos/10-denegar-g-becarios-y-agdlp.png` | 10 | `DL_Proyectos_Denegar` contiene `G_Becarios`; ningún DL\_ tiene usuarios directos. |
| `12-matriz-permisos/11-agdlp-miembros-parcial.png` | 11 | Primera parte de la pertenencia de los DL\_ (captura cortada). |
| `12-matriz-permisos/12-acl-explicitos-exportada.png` | 12 | Segunda exportación de los permisos de `F:\Empresa`, primeras 15 filas. |
| `12-matriz-permisos/13-alcance-niveles-l-d-i.png` | 13 | Alcance de las entradas `_L`, `_D` e `_I`: solo la carpeta, o solo el contenido en Intercambio. |
