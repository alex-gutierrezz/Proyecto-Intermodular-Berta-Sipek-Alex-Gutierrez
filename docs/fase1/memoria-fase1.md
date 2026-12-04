# Fase 1 — Infraestructura CiberNova (Documentación)

**Grupo 7:** Berta Sipek y Alex Gutiérrez

## Índice

1. [Introducción y alcance](#1-introducción-y-alcance)
2. [Calendario original](#2-calendario-original)
3. [Diario de trabajo (bitácora)](#3-diario-de-trabajo-bitácora)
4. [Desfases respecto al calendario](#4-desfases-respecto-al-calendario)
   - [Detalle de D2: preparación del servidor e instalación de Proxmox](#detalle-de-d2-preparación-del-servidor-e-instalación-de-proxmox)
   - [Detalle de D7: Ansible sobre las VMs Windows](#detalle-de-d7-ansible-sobre-las-vms-windows)
   - [Por qué adelantamos Checkmk (D5)](#por-qué-adelantamos-checkmk-d5)
5. [Diseño: decisiones tecnológicas](#5-diseño-decisiones-tecnológicas)
6. [Diseño de red: VLANs, IPs y diagrama](#6-diseño-de-red-vlans-ips-y-diagrama)
   - [6.1 Redes](#61-redes)
   - [6.2 Plan de direccionamiento](#62-plan-de-direccionamiento)
   - [6.3 Configuración en Proxmox](#63-configuración-en-proxmox)
   - [6.4 Firewalls OPNsense en alta disponibilidad (17/11)](#64-firewalls-opnsense-en-alta-disponibilidad-1711)
7. [Hipervisor Proxmox: guía de instalación reproducible](#7-hipervisor-proxmox-guía-de-instalación-reproducible)
8. [Inventario de máquinas y servicios](#8-inventario-de-máquinas-y-servicios)
   - [8.1 Redimensionado de RAM y CPU (19/11)](#81-redimensionado-de-ram-y-cpu-1911)
9. [Automatización con Ansible](#9-automatización-con-ansible)
   - [9.1 Plantilla cloud-init (VM 9000)](#91-plantilla-cloud-init-vm-9000)
   - [9.2 Proyecto y control de acceso](#92-proyecto-y-control-de-acceso)
   - [9.3 Inventario](#93-inventario)
   - [9.4 Playbooks](#94-playbooks)
   - [9.5 Detalle del playbook proxmox-vms-windows.yml](#95-detalle-del-playbook-proxmox-vms-windowsyml)
10. [Monitorización con Checkmk](#10-monitorización-con-checkmk)
11. [Servicios](#11-servicios)
    - [11.1 Instalación de Windows Server 2025](#111-instalación-de-windows-server-2025)
    - [11.2 Preparación de DC01 y creación del dominio (16/11)](#112-preparación-de-dc01-y-creación-del-dominio-1611)
    - [11.3 DC02, estructura de AD y DHCP con failover (19/11)](#113-dc02-estructura-de-ad-y-dhcp-con-failover-1911)
    - [11.4 Alta de usuarios, grupos y permisos (24/11)](#114-alta-de-usuarios-grupos-y-permisos-2411)
    - [11.5 Ficheros con DFS, cuotas y puesto cliente PC01 (27/11)](#115-ficheros-con-dfs-cuotas-y-puesto-cliente-pc01-2711)
    - [11.6 Copias de seguridad de FILES01 en BACKUP (30/11)](#116-copias-de-seguridad-de-files01-en-backup-3011)
    - [11.7 Pruebas del Anexo I (01/12)](#117-pruebas-del-anexo-i-0112)
    - [11.8 Revisión final de los servicios (02/12)](#118-revisión-final-de-los-servicios-0212)
    - [11.9 Pruebas de redundancia, GPO de inicio de sesión y movimientos de personal (03/12)](#119-pruebas-de-redundancia-gpo-de-inicio-de-sesión-y-movimientos-de-personal-0312)
    - [11.10 Cierre de la Fase 1 (04/12)](#1110-cierre-de-la-fase-1-0412)
12. [Problemas encontrados y soluciones](#12-problemas-encontrados-y-soluciones)
13. [Redundancia y puntos únicos de fallo](#13-redundancia-y-puntos-únicos-de-fallo)
14. [Plan para lo que queda de trimestre](#14-plan-para-lo-que-queda-de-trimestre)
    - [14.1 Qué es cada tarea del plan y por qué está ahí](#141-qué-es-cada-tarea-del-plan-y-por-qué-está-ahí)
    - [14.2 Reparto y entregas semanales](#142-reparto-y-entregas-semanales)
15. [Anexos](#15-anexos)
16. [Aprendizajes, pendientes y riesgos](#16-aprendizajes-pendientes-y-riesgos)
    - [16.1 Aprendizajes](#161-aprendizajes)
    - [16.2 Pendientes al cierre de la Fase 1](#162-pendientes-al-cierre-de-la-fase-1)
    - [16.3 Riesgos y mejoras para las Fases 2 y 3](#163-riesgos-y-mejoras-para-las-fases-2-y-3)

## 1. Introducción y alcance

**Qué se nos pedía**

En esta primera fase teníamos que partir de un servidor vacío y construir sobre él toda la infraestructura de CiberNova: identidades, DNS, DHCP, web, SFTP, base de datos, ficheros con DFS, usuarios y grupos con sus permisos, y copias de seguridad. Todo tenía que estar duplicado para que no hubiera puntos únicos de fallo, cada decisión técnica debía quedar justificada por escrito y la documentación tenía que vivir en Git, actualizándose a medida que avanzábamos.

**Qué hicimos**

Instalamos Proxmox sobre un RAID 10 y montamos encima la red, con cuatro VLAN (la 40 de servidores, la 50 de clientes, la 99 de sincronización entre firewalls y la 100 de DMZ, donde está la web) y dos firewalls en alta disponibilidad. Después levantamos el dominio cibernova.local en dos controladores, el DHCP con failover y las 101 cuentas del Anexo I con sus grupos. Desde muy pronto automatizamos con Ansible y vigilamos las máquinas con Checkmk. La web con SFTP y la réplica de la base de datos ya están montadas, y los ficheros con DFS ya replican entre los dos servidores. El 30/11 hicimos una primera copia de los ficheros y recuperamos con ella un fichero borrado, y el 01/12 pasamos las 15 pruebas del Anexo I con los usuarios del dominio. El 02/12 cerramos la parte práctica con una revisión final: los servicios mínimos responden, los agentes de Checkmk envían los datos cifrados con TLS y quedan resueltos los pendientes del alta de usuarios ([apartado 11.8](#118-revisión-final-de-los-servicios-0212)). El 03/12 comprobamos que los servicios duplicados aguantan la caída del servidor principal y cerramos los apartados 5 y 11 del Anexo I (apartado 11.9). El 04/12 cerramos la Fase 1: web publicada por SFTP, restauración de ficheros cronometrada con las copias cifradas, matriz P-01 a P-44 comprobada contra el servidor, administración de los Linux con una cuenta local y repositorio etiquetado (apartado 11.10). Siguen abiertos programar las copias y guardarlas fuera del host ([secciones 13](#13-redundancia-y-puntos-únicos-de-fallo) y [16.3](#163-riesgos-y-mejoras-para-las-fases-2-y-3)).

CiberNova Solutions es una consultora tecnológica ficticia de 89 empleados, con oficina central en Barcelona, delegaciones en Madrid y Valencia y clientes en sectores regulados (sanitario y financiero). Tras crecer un 300 % en tres años, Dirección pide sustituir sus servidores físicos aislados, los backups manuales y la falta de monitorización por una infraestructura virtualizada, redundante y documentada. Esta Fase 1 la monta sobre un único servidor con Proxmox: identidades y DNS (Active Directory), DHCP, web, SFTP, ficheros con DFS, base de datos, usuarios y grupos con sus permisos (Anexo I) y backups, más Ansible y Checkmk como base para las Fases 2 (IA) y 3 (seguridad y auditoría).

- **Equipo:**&#32;
  - Grupo 7, Berta Sipek y Alex Gutiérrez , servidor proxmoxAB (192.168.202.7).&#32;
  - Alex ejecuta la automatización y los servicios Linux (Ansible, Checkmk, web, BBDD y script del CSV);&#32;
  - Berta ejecuta Windows y el Anexo I (DC, DHCP, red de clientes, OU y permisos, GPO, DFS y copias).&#32;
  - En cada tarea, quien no ejecuta la documenta en la misma sesión ([sección 14.2](#142-reparto-y-entregas-semanales)).
- **Criterios de éxito:** las 15 pruebas de verificación del Anexo I y los servicios mínimos del enunciado funcionando.

## 2. Calendario original

**Qué se nos pedía**

Al empezar el trimestre, cada grupo tenía que preparar su propio calendario, repartiendo las tareas de la fase según su criterio, entregarlo al profesorado y guardarlo en Git. Ese calendario es la referencia con la que después se miden los desfases.

**Qué hicimos**

Este es el calendario que planteamos el 22/09, organizado por los 5 hitos del enunciado. Lo dejamos sin retocar para poder compararlo con lo que pasó después ([sección 4](#4-desfases-respecto-al-calendario)).

| # | Hito | Tareas previstas | Fecha prevista inicio | Fecha prevista fin | Responsable |
| --- | --- | --- | --- | --- | --- |
| C1 | 1. Análisis y diseño | Necesidades, plan de IPs, VLANs, elección de SO | 22/09/2026 | 01/10/2026 | Berta y Alex |
| C2 | 2. Hipervisor | RAID, instalación Proxmox, red (bridges/VLANs) | 06/10/2026 | 15/10/2026 | Berta y Alex |
| C3 | 3. Servicios core | AD/DNS, DHCP, web, SFTP, BBDD, ficheros/DFS, usuarios, backups | 20/10/2026 | 29/10/2026 | Berta y Alex |
| C4 | 4. Redundancia y HA | DC02, DHCP failover, réplica BBDD, WEB02, DFS-R | 03/11/2026 | 12/11/2026 | Berta y Alex |
| C5 | 5. Documentación y demo | Memoria, manuales, pruebas de verificación | 17/11/2026 | 04/12/2026 | Berta y Alex |

**WBS (desglose del trabajo).** Cada hito del calendario se divide en las tareas que hacen falta para completarlo:

![WBS de la Fase 1 · 5 hitos y 29 tareas](../diagramas/wbs-fase1.png)

## 3. Diario de trabajo (bitácora)

**Qué se nos pedía**

Teníamos que llevar un cuaderno de bitácora al día, sesión a sesión, en el que quedaran el trabajo hecho, las decisiones, los problemas que nos encontrábamos y cómo los resolvíamos. La idea es que la documentación muestre cómo ha ido evolucionando el proyecto, no que se escriba todo al final.

**Qué hicimos**

Apuntamos una fila por cada sesión de clase, también las que no pudimos aprovechar por un festivo, la lluvia o una enfermedad, porque son las que después nos permiten justificar los desfases. En total registramos 28 sesiones ([B1](#3-diario-de-trabajo-bitácora) a [B28](#3-diario-de-trabajo-bitácora)). Debajo de la tabla hay un cronograma que compara el plan original con lo que hicimos realmente.

| # | Fecha | Trabajo realizado | Problemas / observaciones | Captura o información de más |
| --- | --- | --- | --- | --- |
| B1 | 17/09/2026 | Brainstorming: qué queremos hacer y cómo enfocarlo | — | — |
| B2 | 22/09/2026 | Diseño y planificación inicial | — | Calendario original ([sección 2](#2-calendario-original)) |
| B3 | 24/09/2026 | Sin clase (festivo) | Sesión perdida | — |
| B4 | 29/09/2026 | Clases canceladas por lluvia | Sesión perdida | — |
| B5 | 06/10/2026 | Preparación del servidor  e intento de instalación de Proxmox | Errores en la instalación, máquina muy lenta | —&#32; |
| B6 | 08/10/2026 | Intento de solucionar la instalación | Reinicios muy lentos; se cedió la pantalla a otro grupo | — |
| B7 | 13/10/2026 | Configuración del RAID 10 (espejo + bandas) | Elegimos RAID 10 (espejo) para tener más redundancia: si falla un disco, tenemos su copia en el espejo. Como el servidor tiene bastante espacio en disco, nos pareció viable perder la mitad de la capacidad. | Configuración RAID en la BIOS/controladora |
| B8 | 15/10/2026 | Instalación completa de Proxmox y primeras pruebas | Con el RAID bien configurado el 13/10, la instalación terminó sin errores | Sin capturas de esta fecha |
| B9 | 20/10/2026 | Creación de VMs Linux: WEB01, WEB02, DB01, DB02 | — | (esas VMs se recrearon el 05/11; el estado actual está en la fila del 12/11) |
| B10 | 22/10/2026 | Creación de VMs Windows: DC01, DC02, DHCP, DHCP02, FILES01, FILES02, BACKUP | Discos de 0 GB en DHCP y FILES02 | Hardware de DHCP mostrando el disco |
| B11 | 27/10/2026 | Sin avance (miembros enfermos) | Sesión perdida | — |
| B12 | 29/10/2026 | Instalación de Ansible | Ansible core 2.16.3 instalado. La VM no traía configuración de red: se creó /etc/netplan/01-netcfg.yaml a mano | `ansible --version` en la VM Ansible&#32; |
| B13 | 03/11/2026 | Configuración de Ansible (inventario, playbooks, plantilla) | config file = None hasta crear ansible.cfg e inventario.ini; Git no guarda carpetas vacías (se añadió .gitkeep); rama renombrada a main | Salida actual (con --ask-vault-pass) de `ansible all -m ping` |
| B14 | 05/11/2026 | Instalación y configuración de Checkmk | VLAN 40/100 con NAT en Proxmox; DNS del centro sin respuesta ([P5](#12-problemas-encontrados-y-soluciones)); plantilla 9000 y recreación de las 5 VMs Linux; playbook cortado al pegar ([P6](#12-problemas-encontrados-y-soluciones)); usuario automation inexistente, error 401 ([P7](#12-problemas-encontrados-y-soluciones)) | Panel de Checkmk con los hosts |
| B15 | 10/11/2026 | 1. Organizamos la documentación: explicamos el plan semanal (14.1), repartimos las tareas (14.2) y preparamos las guías de defensa individuales.<br>2. Decidimos usar Windows Server 2025 en las VMs Windows.<br>3. Revisamos las VMs Windows con `qm config`, sin cambiar nada, y encontramos tres fallos:<br>  • DHCP y FILES02 tienen disco, pero no está en el orden de arranque.<br>  • Ninguna Windows tiene la etiqueta de la VLAN 40 (`tag=40`).<br>  • La ISO montada es la de idiomas y características (LOF), no la del instalador.<br>4. Dejamos las correcciones para el jueves 12/11. | Nos comunican que la documentación se entregará y actualizará cada semana a partir de la próxima | qm config de las 7 Windows antes del cambio (hecha el 12/11) (captura: qm config de las VMs Windows antes del cambio) |
| B16 | 12/11/2026 | 1. Dimos a Ansible acceso por clave como root a Proxmox y añadimos el grupo `[proxmox]` al inventario.<br>2. Descargamos las ISO `WS2025_eval.iso` (es-ES) y `virtio-win.iso` 0.1.302.<br>3. Creamos el playbook [`proxmox-vms-windows.yml`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/proxmox-vms-windows.yml) (detalle en la [sección 9.5](#95-detalle-del-playbook-proxmox-vms-windowsyml)), que:<br>  • comprueba que están las ISO de WS2025 y virtio-win;<br>  • guarda la configuración antigua en `/root/qm-antes`;<br>  • borra las 7 VMs Windows vacías y las vuelve a crear con VirtIO, VLAN 40, el disco en el arranque y los dos CD.<br>4. Lo ejecutamos dos veces: la segunda no cambió nada, así que es idempotente.<br>5. Hicimos el commit `feat(proxmox)` 06aff21 en local. Conectamos el repositorio a GitHub, pero el push no se completó.<br>6. Empezamos a instalar Windows Server 2025 cargando el driver vioscsi (qué es y por qué hace falta: [sección 11.1](#111-instalación-de-windows-server-2025)).<br>7. Decidimos el dominio `cibernova.local`, las IP de los DC y la edición con Experiencia de escritorio.<br>8. Descargamos las ISO, instalamos Windows, diseñamos el Anexo I, documentamos y escribimos las instrucciones del playbook. | 1. Resolvimos [P2](#12-problemas-encontrados-y-soluciones): DHCP y FILES02 ya arrancan con su disco.<br>2. Apareció [P10](#12-problemas-encontrados-y-soluciones): Ansible no podía entrar como root en Proxmox porque su clave no estaba autorizada.<br>3. Apareció [P11](#12-problemas-encontrados-y-soluciones): el playbook no arrancaba por un error de sintaxis YAML (faltaban comillas en un `when:`).<br>4. Al revisar las VMs Windows vimos que tenían montada la ISO de idiomas (LOF), no llevaban la etiqueta de la VLAN y usaban tarjetas de red e1000. | Ese día hicimos capturas de: el qm list antes y después del cambio, el qm config antes del cambio, el hardware de DC01, la lista de ISOs, la segunda ejecución del playbook y el instalador cargando vioscsi. Aquí van tres de ellas: (captura: qm list después: 102 con 40 GB y 109 con 60 GB) (captura: Hardware de DC01 con tag=40 y los dos CD) (captura: Segunda ejecución del playbook: todo en skipping) |
| B17 | 16/11/2026 (lunes, sin clase) | 1. Preparamos 10 playbooks de Ansible para AD, DNS y DHCP. Todos pasan `--syntax-check` y `ansible-lint` (perfil production) y llevan comprobación previa, snapshots pre-ad y `any_errors_fatal`.<br>2. Preparamos DC01: instalamos los drivers VirtIO (`virtio-win-guest-tools.exe`), pusimos la IP fija 192.168.40.10/24 con SConfig y comprobamos WinRM con `Test-WSMan`.<br>3. Con Ansible lanzó `win-00`, `win-01` y [`ad-01-dc01-bosque.yml`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/ad-01-dc01-bosque.yml) solo en DC01 (`--limit cn-dc01`). Así se creó el bosque `cibernova.local` (NetBIOS CIBERNOVA): nivel Windows2025Domain, DC01 con los roles FSMO, DNS con reenviadores, zonas inversas 40, 50 y 100 y registros A/PTR de las Linux.<br>4. Comprobó el dominio con [`ad-99-verificar.yml`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/ad-99-verificar.yml): `failed=0`.<br>5. Apagó las 13 VMs de forma ordenada con `qm shutdown`.<br>6. Documentamos, añadimos el diagrama de red al README y decidimos el lenguaje de los scripts y cómo dar de alta a los usuarios. | 1. [P12](#12-problemas-encontrados-y-soluciones): DC01 no tenía tarjeta de red hasta que instalamos los drivers VirtIO.<br>2. [P13](#12-problemas-encontrados-y-soluciones): en la consola noVNC el teclado cambiaba algunos símbolos.<br>3. [P14](#12-problemas-encontrados-y-soluciones) y [P15](#12-problemas-encontrados-y-soluciones): `dcdiag` dio dos avisos (SYSVOL y SID duplicado). Quedan pendientes de revisar el 17/11.<br>4. [P16](#12-problemas-encontrados-y-soluciones): la VM Ansible no respondió al agente QEMU al apagarla.<br>5. Los playbooks nuevos todavía no están en GitHub. | Hicimos 23 capturas: la preparación de DC01, la creación del dominio y el apagado final. Las subimos el 17/11 a `docs/img/fase1/16-11` y las más importantes están en el [apartado 11.2](#112-preparación-de-dc01-y-creación-del-dominio-1611). |
| B18 | 17/11/2026 | 1. Escaneamos los anuncios CARP de la red del aula y elegimos el VHID 7, porque ya se usaban el 8 y el 34. 2. Guardó la red de Proxmox en /root/interfaces.pre-firewall, descargó OPNsense 26.7 y comprobó su SHA256. 3. Creó FW01 (113) y FW02 (114): 2 vCPU, 4 GB, 20 GB, arranque automático y 5 tarjetas (WAN en vmbr0 y las VLAN 40, 50, 100 y 99). 4. Instaló OPNsense (UFS) en los dos y configuró por consola la LAN y la WAN: FW01 con 192.168.40.2 y 192.168.202.84, FW02 con 192.168.40.3 y 192.168.202.85. 5. Por la web, con un túnel SSH, pasó el asistente en los dos, activó CLIENTES, DMZ y SYNC con IP fija y creó la regla SYNC. En FW01 añadió una regla flotante TEMPORAL que permite todo desde CLIENTES y DMZ. 6. La red de Proxmox no se tocó: Proxmox sigue siendo el gateway y los firewalls todavía no dan servicio. 7. El 18/11 actualizamos la documentación (bitácora, desfases, decisiones, red, inventario, playbooks, problemas, puntos únicos de fallo, aprendizajes, pendientes y riesgos) y organizamos las 27 capturas en el repositorio. | 1. [P17](#12-problemas-encontrados-y-soluciones) a [P21](#12-problemas-encontrados-y-soluciones): modo live con la LAN en la red del aula, ISO expulsada antes de tiempo, IP de LAN de FW02 sin guardar, dhclient antiguos y URL de reglas con 404. Todos resueltos. 2. No estaba en el plan: el 17/11 tocaba DC02 y las 6 Windows ([D9](#4-desfases-respecto-al-calendario)). 3. [P14](#12-problemas-encontrados-y-soluciones) y [P15](#12-problemas-encontrados-y-soluciones) siguen sin revisar. 4. La sesión web de FW01 caducó al final: hay que volver a entrar. | Hicimos 27 capturas de la instalación y la configuración de los firewalls. Están en docs/img/fase1/17-11/04-firewalls y las más importantes en el [apartado 6.4](#64-firewalls-opnsense-en-alta-disponibilidad-1711). |
| B19 | 19/11/2026 | 1. Firewalls: HA en FW01 (estados por SYNC y configuración hacia 192.168.99.2), VIP CARP (WAN con VHID 7; LAN, CLIENTES y DMZ con VHID 40, 50 y 100) y NAT de salida híbrido hacia la VIP 192.168.202.86. 2. Corte de red en Proxmox con un script para aplicar y otro para volver atrás: vmbr1.40 pasa a la .4, se quitan vmbr1.100 y las reglas MASQUERADE y se añaden rutas a las VLAN 50 y 100 por la .40.1. Inventario de Ansible actualizado y relay de Proxmox comentado en [cibernova-dominio.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/cibernova-dominio.yml). 3. Pruebas: ping desde Proxmox a todas las redes, Internet desde la VM Ansible y failover apagando FW01 sin perder ningún paquete; al encenderlo, FW01 recupera el MASTER. 4. DC02: drivers, IP .11, WinRM y nombre por qm guest exec desde Proxmox; SID distinto del de DC01; promovido con Ansible y replicando con 0 errores de 5. 5. DHCP01 (.12) y DHCP02 (.13) preparados igual; estructura de AD con ad-03, unión al dominio con ad-04 y DHCP con failover LoadBalance 50/50 en estado Normal (ámbito de la VLAN 50, de la .20 a la .250). 6. Redimensionado de RAM y CPU de 9 VMs, de una en una, y [proxmox-vms-windows.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/proxmox-vms-windows.yml) actualizado con los valores reales. 7. El 20/11 actualizamos la documentación y organizamos las 24 capturas nuevas en el repositorio. | 1. [P22](#12-problemas-encontrados-y-soluciones) a [P27](#12-problemas-encontrados-y-soluciones): cookie compartida en localhost, sincronización lanzada antes de cargar la página, avisos post-down, teclado de noVNC, playbook cortado al reconectar la consola y vault pedido en comprobaciones rápidas. 2. Falta el relay DHCP: todavía ningún cliente ha recibido IP. 3. [P15](#12-problemas-encontrados-y-soluciones) resuelto (los SID son distintos); [P14](#12-problemas-encontrados-y-soluciones) sigue sin revisar. | 24 capturas nuevas en docs/img/fase1/19-11. Las más importantes están en los apartados [6.4](#64-firewalls-opnsense-en-alta-disponibilidad-1711), [8.1](#81-redimensionado-de-ram-y-cpu-1911) y [11.3](#113-dc02-estructura-de-ad-y-dhcp-con-failover-1911). |
| B20 | 23/11/2026  | 1. Comprobaciones antes de tocar nada: que proxmoxAB llegaba a todas las redes, qué VMs tenían el arranque automático puesto y qué snapshots había. Así vimos que DHCP01 y DHCP02 estaban apagadas; al encenderlas, el failover del DHCP volvió a estado Normal. 2. Dominio verificado con qm guest exec: dcdiag /q y repadmin /replsummary sin errores en DC01 y DC02. 3. Relay DHCP de la VLAN 50 en OPNsense, en FW01 y sincronizado a FW02, dependiente de la VIP 192.168.50.1: el cliente de prueba (VM 120) recibió 192.168.50.20. 4. FILES01 (.30), FILES02 (.31) y BACKUP (.50) preparadas y unidas al dominio con unión offline (djoin), en OU=Servidores. 5. Checkmk: 16 hosts con agente, grupos por carpeta, umbrales, periodos 24X7 y Weekend\_backup, servicios de Windows vigilados y dos dashboards. DC01 pasa a sincronizar la hora con es.pool.ntp.org. 6. Arranque automático ordenado en Proxmox y copia de la configuración de FW01 y FW02, guardada fuera del repositorio. 7. Bloque Linux: agente QEMU en las seis, DNS de las Linux hacia los DC y segundos discos de WEB y DB con LVM. 8. Playbooks [web-01-nginx-sftp.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/web-01-nginx-sftp.yml) y [db-01-mariadb-replica.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/db-01-mariadb-replica.yml) escritos, pendientes de lanzar. | Siete incidencias, anotadas como [P28](#12-problemas-encontrados-y-soluciones) a [P34](#12-problemas-encontrados-y-soluciones) (F12 a F18 en el diario de la sesión). Se cierran [P3](#12-problemas-encontrados-y-soluciones), [P4](#12-problemas-encontrados-y-soluciones), [P14](#12-problemas-encontrados-y-soluciones) y [P16](#12-problemas-encontrados-y-soluciones).  | 6 capturas de la sesión (red del nodo, arranque de DC01, relay y su log, y los dos dashboards), en [`docs/img/fase1/23-11/`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/tree/main/docs/img/fase1/23-11). |
| B21 | 24/11/2026 | 1. Escribimos el script de alta scripts/alta-usuarios.ps1 con sus datos (el CSV del profesorado sin tocar, config-alta.psd1 con lo que el CSV no trae y grupos-dl.csv con los 62 DL\_) y el playbook ad-05-usuarios.yml, que lo copia a DC01 y lo ejecuta.<br>2. Antes de tocar el dominio real lo probamos en uno aislado: la VM 900 TEST-AD, clon de DC01 desde el snapshot pre-ad, en la VLAN 999 sin salida ni vecinos. Salió bien: 101 cuentas, 28 grupos G\_, 62 DL\_ y 0 errores; también probó los movimientos por CSV y las carpetas personales. La VM se eliminó al terminar.<br>3. Snapshots pre-usuarios en DC01 y DC02 antes de ejecutar en cibernova.local.<br>4. Alta en el dominio real: simulación (193 cambios), ejecución real (363 cambios, 101 cuentas creadas, 2 avisos, 0 errores) y segunda pasada sin ningún cambio, que es la prueba de que el script es idempotente.<br>5. Verificación con pertenencia efectiva (contando los grupos anidados): las pruebas 1 a 6, 11, 13 y 14 del Anexo I, la PSO de 15 caracteres solo en Dirección, Sistemas y las cuentas adm., auditor.ext y svc\_ia deshabilitadas, y la replicación a DC02 con 89 usuarios y 62 DL\_.<br>6. Repositorio de la VM Ansible unificado con GitHub: a partir de ahora se trabaja en \~/cibernova/repo, con cuatro commits del día y group\_vars junto al inventario.<br>7. `web-01-nginx-sftp.yml` lanzado en WEB01 y WEB02, dos veces, usuario SFTP `deploy` enjaulado en el grupo `sftpusers` y rsync de WEB01 a WEB02 cada 5 minutos. Comprobado en las máquinas: registro de las tareas en el mismo orden que el playbook, `60-sftp-cibernova.conf` con fecha del 24/11 a las 16:30, nginx respondiendo en las dos y el cron del rsync programado. | 1. [P35](#12-problemas-encontrados-y-soluciones) a [P40](#12-problemas-encontrados-y-soluciones): el objeto en memoria tras mover una cuenta de OU, group\_vars fuera del inventario, el repositorio de la VM sin remoto, los ficheros subidos en la carpeta equivocada, el token de GitHub de solo lectura y el agente QEMU durante el snapshot. 2. Quedan 2 avisos en cada ejecución: faltan por decidir el equipo de recepción y la fecha de fin de la Fase 3 en config-alta.psd1. 3. Las pruebas 7 a 10, 12 y 15 del Anexo I dependen de las carpetas, ABE, perfiles y cuotas, así que esperan a FILES01 ([S4](#14-plan-para-lo-que-queda-de-trimestre)). | 13 capturas nuevas en docs/img/fase1/24-11/11-alta-usuarios. Están en el [apartado 11.4](#114-alta-de-usuarios-grupos-y-permisos-2411). |
| B22 | 26/11/2026 | 1. Creamos el puesto cliente PC01 (VM 115) para probar el dominio desde la VLAN 50 con Windows 11 Enterprise. La cuenta de equipo CN-PC01 se creó antes en OU=Puestos,OU=Equipos,OU=CiberNova. 2. Directivas de grupo (GPO) con ad-06-gpo.yml y scripts/gpo-cibernova.ps1: CN-U-Unidades, CN-U-Redireccion (Documentos y Escritorio van a \\\\cibernova.local\\empresa\\Personales\\%USERNAME%) y CN-C-Puestos (configuración de los equipos). La segunda ejecución da 0 cambios y GPMC (consola de directivas de grupo) no muestra errores. 3. Perfiles en FILES01: recurso Perfiles$ en F:\\Perfiles con ABE, fuera de la carpeta replicada por DFS-R. Creamos el perfil obligatorio de recepcion.bcn a partir del perfil Default y pusimos el ProfilePath de Dirección, Comercial y recepcion.bcn en AD. 4. Con linux-01-dominio.yml unimos DB01, DB02 y CMK a cibernova.local con realmd y SSSD (los servicios de Linux que permiten iniciar sesión con cuentas del dominio), en OU=Servidores. Las cuentas de equipo se crean en DC01 sin guardar credenciales de administrador en el Linux. Solo G\_Adm\_Sistemas (cuentas adm.) puede iniciar sesión y usar sudo; alex sigue entrando solo con clave. WEB01 y WEB02 quedan fuera del dominio a propósito, porque están en la DMZ. 5. Con files-01-dfs.yml creamos el espacio de nombres \\\\cibernova.local\\empresa con sus carpetas DFS y el grupo de replicación DFS-R CN-Empresa; FILES02 terminó la replicación inicial. | 1. Cinco incidencias, anotadas como [P41](#12-problemas-encontrados-y-soluciones) a [P45](#12-problemas-encontrados-y-soluciones): una variable de PowerShell que pisaba a otra, DFSR sin su proveedor WMI, las rutas UNC en -e, /run/sshd y el ProfilePath de las cuentas especiales. 2. Antes de cambiar el dominio hicimos el snapshot pre\_dominio en CMK, DB01 y DB02. La réplica de MariaDB sigue sin retraso. 3. Almacenamiento local-lvm: 243 GiB usados de 1.523 GiB (16 %); hay unos 1.121 GiB asignados a discos de VMs y quedan unos 400 GiB sin repartir. Los 19 snapshots suman 1.000 GiB nominales, pero solo ocupan los bloques que cambian. 4. La unidad H: no sale de una GPO, sino del atributo HomeDirectory que pone alta-usuarios.ps1. | No hay capturas de ese dia |
| B23 | 27/11/2026 | 1. Relanzamos files-01-dfs.yml completo, ya con la variable corregida. Quedaron aplicados los permisos NTFS por grupos DL\_, el espacio de nombres \\\\cibernova.local\\empresa, la replicación DFS-R CN-Empresa y una cuota automática de 2 GB en Personales. La comprobación final fue igual en FILES01 y FILES02: 132 carpetas (43 de estructura y 89 personales), ABE activo, DFSR en ejecución, espacio DFS accesible y 99 GB libres en F:. 2. Lanzamos ad-05-usuarios.yml con ruta\_personales y ruta\_perfiles en JSON: terminó con 0 Errores. Se crearon las 89 carpetas personales en \\\\cibernova.local\\empresa\\Personales, replicadas en los dos servidores (el usuario con Modificar; G\_Adm\_Sistemas y SYSTEM con Control total), y en AD quedaron correctos HomeDirectory y HomeDrive H:, el ProfilePath de los perfiles móviles de Dirección y Comercial y el del perfil obligatorio de recepcion.bcn. 3. Cuotas FSRM (límites de espacio por carpeta), con aviso al 90 %: 500 MB en 4 carpetas (Becarios), 5 GB en 20 (Desarrollo y Sistemas) y 2 GB en 65 (el resto), igual en FILES01 y FILES02. 4. PC01: instalamos los drivers VirtIO y el agente de QEMU (virtio-win-guest-tools) y comprobamos el DHCP por relay (IP 192.168.50.135, puerta de enlace 192.168.50.1, DNS 192.168.40.10 y .11, concesión activa en DHCP01). Lo unimos al dominio como CN-PC01 con unión offline (djoin): en DC01 generamos el fichero reutilizando la cuenta de equipo de OU=Puestos, en PC01 lo aplicamos con djoin /requestODJ y reiniciamos, y después borramos el fichero de los dos equipos. Desde DC01 comprobamos que CN-PC01 inició sesión y que está en el DNS como CN-PC01.cibernova.local (192.168.50.135). En el reinicio Windows instaló actualizaciones durante unos 25 minutos, y dejamos el arranque de la VM con el disco primero (scsi0) y después los CD. | 1. [P46](#12-problemas-encontrados-y-soluciones) y [P47](#12-problemas-encontrados-y-soluciones): las cuotas especiales que no se aplicaban y el agente de QEMU de PC01 que no arranca tras la actualización. 2. Las pruebas con usuarios del dominio no se llegaron a hacer: PC01 quedó en la pantalla de inicio de sesión. 3. Las contraseñas iniciales de las cuentas de prueba siguen en C:\\CiberNova\\credenciales de DC01, hasta acabar las pruebas. | 8 capturas del día: 01 a 06, drivers VirtIO y agente de QEMU en PC01; 07, la actualización de Windows; 08, PC01 tras unirse al dominio.&#32; |
| B24 | 30/11/2026 (lunes, sin clase) | 1. Arrancamos las máquinas en orden y comprobamos el dominio, las cuotas y los 16 hosts de Checkmk. 2. Hicimos la primera copia de seguridad de los datos de FILES01 en un disco nuevo de BACKUP y recuperamos con ella un fichero borrado ([apartado 11.6](#116-copias-de-seguridad-de-files01-en-backup-3011)). | 1. P48: acceso denegado al examinar la copia, resuelto. 2. El token de GitHub de la VM Ansible había caducado y el cambio del vault quedó sin subir. 3. Las pruebas del Anexo I desde PC01 siguen pendientes. | Figuras [11.6.1](#116-copias-de-seguridad-de-files01-en-backup-3011) a [11.6.44](#116-copias-de-seguridad-de-files01-en-backup-3011) |
| B25 | 01/12/2026 | 1. Pasamos las 15 pruebas del Anexo I y todas dieron el resultado esperado ([apartado 11.7](#117-pruebas-del-anexo-i-0112)). Las de horario y perfiles, iniciando sesión en CN-PC01; las de permisos, cuota y auditoría, en FILES01 con la identidad de cada usuario, y las confirmamos con Acceso efectivo, el Administrador de recursos del servidor de archivos y el Visor de eventos. 2. Pusimos a auditor.ext la cuenta del auditor externo, caduca sola el 1/7/2027 (fin de la Fase 3); sigue deshabilitada (se explica en el [apartado 11.4](#114-alta-de-usuarios-grupos-y-permisos-2411) y en la [sección 16.3](#163-riesgos-y-mejoras-para-las-fases-2-y-3)). En CN-PC01 deshabilitamos la cuenta local que quedaba de la instalación. 3. Subimos a GitHub el cambio del vault con la contraseña de svc\_backup, después de dar al token de la VM Ansible el permiso Contents (lectura y escritura). | 1. P49 a P51: el horario de los becarios también bloquea el cambio de contraseña, algunos símbolos de las contraseñas iniciales no pasan por la consola de Proxmox y New-Item -Force falla en la prueba 8. 2. Restablecimos las contraseñas de izan.moreno, nerea.ruiz, javier.lozano y recepcion.bcn; a izan y nerea les volvimos a activar el cambio obligatorio. 3. Quedan ficheros de prueba en FILES01 para enseñarlos en la demostración. | 24 capturas en docs/img/fase1/01-12/pruebas-anexo-i: figuras [11.7.1](#117-pruebas-del-anexo-i-0112) a [11.7.24](#117-pruebas-del-anexo-i-0112) |
| B26 | 02/12/2026 | 1. Revisión de los servicios mínimos antes de la entrega: web y SFTP en WEB01 y WEB02 y réplica de MariaDB, todo correcto ([apartado 11.8](#118-revisión-final-de-los-servicios-0212)). 2. Linux del dominio (DB01, DB02 y CMK): hora sincronizada con los DC (RootDistanceMaxSec=30) y sockets de SSSD desactivados, los dos cambios añadidos a linux-01-dominio.yml. 3. Checkmk: playbook nuevo checkmk-02-registro-tls.yml para registrar los agentes con TLS, reglas de estrato y de jitter, servicios nuevos descubiertos y mensajes antiguos acusados. Al final del día, revisado también desde la web: 16 equipos en UP, 463 servicios en OK, 3 avisos conocidos y ningún CRIT ([sección 10](#10-monitorización-con-checkmk)). 4. DC01: recepcion.bcn limitada a CN-PC01 y caducidad de auditor.ext en config-alta.psd1; segunda pasada del alta con 0 cambios, 0 avisos y 0 errores; contraseña nueva para recepcion.bcn y borrado el CSV de contraseñas iniciales. 5. Prueba 10 repetida con recepcion.bcn en CN-PC01: superada. 6. Verificación completa, solo de lectura, de todos los servidores frente a los requisitos de la Fase 1: todo correcto, con dos avisos menores de dcdiag que no afectan ([apartado 11.8](#118-revisión-final-de-los-servicios-0212)). | 1. P52 a P57: teclado de noVNC en la VM Ansible, hora de timesyncd, sockets de SSSD, nombre del conjunto de reglas del jitter, livestatus durante la recarga de Checkmk y el fichero config de SSH del PC del aula. 2. CRIT de DotNet Memory Management en DC01: no es un problema del servidor; reconocido en Checkmk ([sección 10](#10-monitorización-con-checkmk)). Por la tarde volvió solo a OK. 3. Temperatura del servidor en 70-71 °C, con el crítico a 80 °C. 4. Aviso de hora en DC01 frente a es.pool.ntp.org (desfase de 0,2-0,3 s), pendiente de decidir cómo resolverlo (16.2).  | 38 capturas en docs/img/fase1/02-12: [figuras 10.1](#10-monitorización-con-checkmk) a [10.14](#10-monitorización-con-checkmk) y [11.8.1](#118-revisión-final-de-los-servicios-0212) a [11.8.21](#118-revisión-final-de-los-servicios-0212). |
| B27 | 03/12/2026 | 1. Prueba de redundancia (A1): con WEB01, DB01 y FILES01 apagadas de una en una, WEB02, DB02 (solo lectura) y FILES02 siguen dando servicio; al encenderlas todo vuelve solo (apartado 11.9). 2. Conmutación del DHCP por el relay (A4): con el DHCP de DHCP01 parado, la VM 120 recibe IP de DHCP02 a través de OPNsense; al arrancarlo, el failover vuelve a Normal. 3. Anexo I, ap. 5: grupo G\_Cuentas\_Servicio y GPO CN-C-Puestos-Sin-Admin y CN-C-Servicio-Sin-Inicio; comprobado en PC01 (una cuenta adm. no puede entrar, javier.lozano sí) y en DC01 (DT43). 4. Anexo I, ap. 11: script de movimientos de personal (commit 649d69f) copiado a DC01 y simulado con M1 a M4: 16 cambios, 0 avisos y 0 errores. Sin aplicar hasta que lo indique el profesorado (DT44). 5. Anexo I: diagramas de OU y de anidamiento de grupos hechos con Graphviz desde el estado real de AD; repaso del Anexo I punto por punto; nerea.ruiz e izan.moreno vuelven a tener el cambio de contraseña obligatorio. 6. Capturas pendientes (A5): pveversion, qm config 115 (PC01: 2 vCPU y 8 GB), configuración SFTP de deploy y permisos del fichero restaurado. Escritorio remoto activado en DC01 (DT47). 7. Pruebas 7 y 12 del Anexo I con nueva evidencia, copia diaria de MariaDB desde DB02 con restauración comprobada e informes HTML de las dos GPO. | 1. P58 a P64: consulta de read\_only en DB02, timeouts del agente QEMU, bucle de espera colgado, módulo DhcpServer lento, VM 120 sin agente, RDP desactivado en DC01 y doble salto al lanzar los movimientos en remoto. 2. Faltan la conexión SFTP real y la consola DFS (necesitan contraseña o sesión iniciada). 3. Aviso de hora de DC01 en Checkmk: se deja como está (secundario). | 46 capturas en docs/img/fase1/03-12: figuras 11.9.1 a 11.9.46. |
| B28 | 04/12/2026 | 1. Web corporativa estática publicada por SFTP en WEB01 con deploy, enjaulado en /var/www y sin shell; WEB02 la recibe por rsync en 5 minutos y los md5 coinciden. 2. DSRM: una sola variable en el vault y la misma contraseña fijada con ntdsutil en DC01 y DC02. 3. La carpeta C:\\CiberNova\\credenciales ya no existe en DC01. 4. Cuenta local cnadmin para administrar los Linux (DT49): Ansible entra con ella en WEB01, WEB02, DB01, DB02 y CMK, y la cuenta alex queda bloqueada en esos cinco servidores. 5. Manual de operación con el apartado 7 «Acceso y credenciales» y vault completo. 6. Copia de MariaDB gestionada con Ansible (db-02-copia-mariadb.yml), con segunda pasada sin cambios. 7. BACKUP: cifrado SMB en el recurso copias y restauración de F:\\Empresa medida en 37,8 s; RTO y RPO por servicio. 8. Consola DFS: espacio de nombres en FILES01 y FILES02 y replicación en los dos sentidos. 9. Matriz P-01 a P-44 comparada con las ACL reales de FILES01. 10. Limpieza de la prueba 12 y VMs en marcha en Proxmox. 11. Repositorio sin contraseñas en claro, PR #29 a #33 y etiqueta fase1-entrega-2026-12-04 (apartado 11.10). | 1. El PC del aula sigue rechazando el fichero .ssh\\config por sus permisos (P57): se usa -F NUL también con sftp. 2. Había dos líneas vault\_dsrm\_password en el vault y Ansible usa la última, que podía no ser la de los DC; se dejó una sola y se fijó en los dos DC (P65). 3. Faltan en FILES01 cinco carpetas del diseño (Actas, Contabilidad, Clientes, Diseno y Privado), porque files-01-dfs.yml no las crea. 4. La restauración medida es de una copia casi vacía (un fichero): demuestra el procedimiento, no el RTO real. 5. Queda por decidir la retención de las copias de ficheros. | 31 capturas en docs/img/fase1/04-12 y 03-12/anexo-i: figuras 11.10.1 a 11.10.31. |

**Cronograma: plan original frente a lo realizado.** Arriba, los 5 hitos del calendario original; abajo, lo que hicimos realmente según la bitácora; en azul el plan original, en verde lo realizado y en rojo las sesiones perdidas.

*Cómo leer los ID que van detrás de cada barra:* **C** = hito del calendario original ([sección 2](#2-calendario-original)) y **B** = sesión de la bitácora ([sección 3](#3-diario-de-trabajo-bitácora)). Por ejemplo, [B5](#3-diario-de-trabajo-bitácora)-[B8](#3-diario-de-trabajo-bitácora) son las sesiones del 06/10 al 15/10.

```mermaid
%%{init: {'theme': 'base', 'themeVariables': {'taskBkgColor': '#4c78a8', 'taskBorderColor': '#2f5d8a', 'taskTextLightColor': '#ffffff', 'taskTextColor': '#ffffff', 'taskTextOutsideColor': '#333333', 'doneTaskBkgColor': '#54a24b', 'doneTaskBorderColor': '#3b7a34', 'taskTextDarkColor': '#ffffff', 'critBkgColor': '#e45756', 'critBorderColor': '#b23b3a', 'sectionBkgColor': '#dbe9f7', 'altSectionBkgColor': '#dcf0d8', 'sectionBkgColor2': '#f9dcdc', 'titleColor': '#1f2937'}}}%%
gantt
    title Fase 1: plan original frente a lo realizado
    dateFormat YYYY-MM-DD
    axisFormat %d/%m
    section Plan original
    1. Análisis y diseño (C1)⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀      :p1, 2026-09-22, 2026-10-01
    2. Hipervisor (C2)⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀              :p2, 2026-10-06, 2026-10-15
    3. Servicios core (C3)⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀          :p3, 2026-10-20, 2026-10-29
    4. Redundancia y HA (C4)        :p4, 2026-11-03, 2026-11-12
    5. Documentación y demo (C5)    :p5, 2026-11-17, 2026-12-04
    section Realizado
    Diseño y planificación (B2)     :done, r1, 2026-09-22, 2026-10-01
    RAID 10 e instalación de Proxmox (B5-B8) :done, r2, 2026-10-06, 2026-10-15
    VMs Linux y Windows creadas (B9, B10) :done, r3, 2026-10-20, 2026-10-22
    Ansible (B12, B13)⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀               :done, r4, 2026-10-29, 2026-11-03
    VLAN, NAT y Checkmk (B14)        :done, r5, 2026-11-05, 1d
    Diagnóstico y recreación de las VMs Windows (B15, B16) :done, r6, 2026-11-10, 2026-11-12
    DC01 y bosque cibernova.local (B17) :done, r7, 2026-11-16, 1d
    Firewalls OPNsense FW01 y FW02 (B18) :done, r8, 2026-11-17, 1d
    HA de firewalls, DC02 y DHCP con failover (B19) :done, r9, 2026-11-19, 1d
    Clientes, ficheros y Checkmk (B20) :done, r10, 2026-11-23, 1d
    Alta de usuarios del CSV (B21)     :done, r11, 2026-11-24, 1d
    GPO, perfiles, dominio Linux y DFS (B22)     :done, r12, 2026-11-26, 1d
    Ficheros, cuotas y puesto cliente PC01 (B23)     :done, r13, 2026-11-27, 1d
    Copias de FILES01 y restauración (B24)     :done, r14, 2026-11-30, 1d
    Pruebas del Anexo I (B25)     :done, r15, 2026-12-01, 1d
    Revisión final y cierre de pendientes (B26)     :done, r16, 2026-12-02, 1d
    section Sesiones perdidas
    Festivo (B3)                    :crit, milestone, 2026-09-24, 0d
    Lluvia (B4)                     :crit, milestone, 2026-09-29, 0d
    Enfermedad (B11)                 :crit, milestone, 2026-10-27, 0d
    section Fechas clave
    Entrega completa (04/12)     :crit, milestone, 2026-12-04, 0d
    Presentación final (14/12)     :milestone, 2026-12-14, 0d
```

## 4. Desfases respecto al calendario

**Qué se nos pedía**

El enunciado da mucha importancia a la gestión del calendario: cuenta un 10 % de la nota de la fase y pide que cada desviación quede justificada, junto con las medidas que tomamos y su impacto en el resto del proyecto.

**Qué hicimos**

No todo salió según el calendario. En esta sección recogemos cada vez que nos desviamos del plan: qué teníamos previsto, qué pasó en realidad y por qué, cómo lo resolvimos y qué consecuencias tuvo. En total perdimos tres sesiones por motivos ajenos a nosotros (24/09, 29/09 y 27/10) y unas dos más por los problemas que dio la instalación de Proxmox. Hubo diez desfases, del [D1](#4-desfases-respecto-al-calendario) al [D10](#4-desfases-respecto-al-calendario). Los que más pesan son los que retrasaron el dominio ([D7](#4-desfases-respecto-al-calendario) y [D8](#4-desfases-respecto-al-calendario)), porque todo lo que viene después depende de él, pero también hay cambios a mejor, como adelantar Checkmk ([D5](#4-desfases-respecto-al-calendario)) o montar antes los firewalls en alta disponibilidad ([D9](#4-desfases-respecto-al-calendario)). Para absorber los retrasos rehicimos el plan el 10/11 y lo ajustamos el 12/11 ([sección 14](#14-plan-para-lo-que-queda-de-trimestre)).

**Propuesta inicial**

La primera propuesta de la Fase 1 se conserva en [`historico/propuesta-inicial.pdf`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/historico/propuesta-inicial.pdf) como punto de partida y ha quedado superada. Planteaba 4 servidores Windows y 2 Linux sin duplicar, 10 VLAN (de la 10 a la 100) y Proxmox en 192.168.10.10 con el dominio empresa.local. El diseño actual duplica los servicios para cumplir el requisito de redundancia, solo monta las VLAN 40 y 100, más la 99 de sincronización de los firewalls desde el 17/11 y la 50 de clientes (relay DHCP probado el 23/11), usa la IP asignada al grupo (192.168.202.7) y el dominio cibernova.local, y añade Ansible y Checkmk ([D5](#4-desfases-respecto-al-calendario) y [D6](#4-desfases-respecto-al-calendario)).

| # | Planificado | Qué ocurrió | Causa | Medida / replanificación | Impacto |
| --- | --- | --- | --- | --- | --- |
| D1 | Hito 1, análisis y diseño (22/09 a 01/10) | No hubo clase el 24/09 ni el 29/09 | Festivo y cancelación de las clases por lluvia | El calendario tenía margen, así que se terminó el diseño en las sesiones que quedaban sin cambiar el plan | Menos tiempo de diseño; el hipervisor empezó el 06/10, como estaba previsto |
| D2 | Hito 2, hipervisor: RAID, instalación de Proxmox y red (06/10 a 15/10) | La instalación falló el 06/10 y el 08/10; el 13/10 se configuró el RAID y el 15/10 se terminó la instalación | 1) No sabíamos entrar en la BIOS: no encontrábamos la tecla correcta y cada reinicio tardaba de 10 a 15 minutos.&#32; 2) La pantalla a la que entrábamos no era la BIOS; buscamos cómo hacerlo y cedimos la pantalla a otro grupo para ver si ellos lo sabían.&#32; 3) La instalación se reiniciaba sola por una mala configuración del RAID | Configurar el RAID en la controladora antes de reinstalar (13/10) y reinstalar (15/10). Para recuperar tiempo, buscamos agilizar la configuración de las máquinas: plantilla cloud-init y Ansible ([D6](#4-desfases-respecto-al-calendario)) | Proxmox listo el 15/10, en la fecha prevista, pero sin la red del hito: las VLAN se configuraron el 05/11 |
| D3 | Hito 3: instalación de Ansible el 27/10 | Sin avance el 27/10 | Enfermedad de los dos miembros | Ansible se instaló el 29/10 y se priorizó la automatización (Ansible y Checkmk) para ganar tiempo en el resto de servicios | Una sesión perdida; los servicios core no se empezaron en el hito 3 ([D4](#4-desfases-respecto-al-calendario)) |
| D4 | Hito 3: servicios Windows (AD, DHCP, ficheros) instalados entre el 20/10 y el 29/10 | VMs Windows creadas pero sin instalar a 05/11 | Se priorizaron Ansible y Checkmk | Nuevo plan semanal ([sección 14](#14-plan-para-lo-que-queda-de-trimestre)): Windows y Anexo I de la semana 1 a la 4, con el reparto de [14.1](#141-qué-es-cada-tarea-del-plan-y-por-qué-está-ahí) y [14.2](#142-reparto-y-entregas-semanales) | Retrasa AD, DHCP, ficheros y permisos del Anexo I |
| D5 | Monitorización no prevista en la Fase 1 | Se añadió Checkmk (VM 112) con agente y alta automática por Ansible el 05/11 | Cambio de alcance: la Fase 2 exige monitorización con alertas sobre datos reales | Se adelanta como base para la Fase 2 | Una sesión más dedicada a Linux; a cambio, las Windows quedarán monitorizadas al instalarlas |
| D6 | VMs Linux instaladas con ISO (creadas el 20/10) | Se borraron vacías y se recrearon desde la plantilla 9000 con el mismo ID el 05/11 | Instalar cada una con ISO costaba de 20 a 30 minutos por VM y daba IPs repetidas al clonar | Plantilla cloud-init y clones completos con su VLAN e IP | Positivo: las 5 VMs listas para Ansible en una sesión |
| D7 | Semana 1 del nuevo plan (10/11 y 12/11): DC01 y DC02 instalados y dominio promovido, con dcdiag sin errores | El 10/11 solo hubo diagnóstico; el 12/11 se recrearon las VMs Windows con Ansible y empezó la instalación | Las correcciones de las VMs Windows ([P2](#12-problemas-encontrados-y-soluciones), VLAN, ISO) se detectaron el 10/11 | Recreación automatizada con Ansible el 12/11; la promoción del dominio y dcdiag pasan al 17/11; el formateo de discos de WEB y DB ([P4](#12-problemas-encontrados-y-soluciones)) pasa a la semana 5 | Retraso de 1 sesión respecto al plan de la [sección 14](#14-plan-para-lo-que-queda-de-trimestre) |
| D8 | Promoción del dominio en DC01 y DC02 y dcdiag el 17/11 (medida de [D7](#4-desfases-respecto-al-calendario)) | El 16/11 (lunes, sin clase) creamos el bosque en DC01 con Ansible; DC02 y los servidores miembro siguen pendientes | Trabajo fuera del horario de clase para recuperar el retraso de [D7](#4-desfases-respecto-al-calendario) | El 17/11 se preparan las 6 Windows restantes y se lanza [cibernova-dominio.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/cibernova-dominio.yml) (DC02, OUs, unión al dominio y DHCP con failover) | Positivo: recupera parte del retraso de [D7](#4-desfases-respecto-al-calendario). Riesgo: si la preparación de las 6 Windows se alarga, DC02 y DHCP pasan al 19/11 |
| D9 | 17/11 (medida de [D8](#4-desfases-respecto-al-calendario)): preparar las 6 Windows restantes, promover DC02 y lanzar [cibernova-dominio.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/cibernova-dominio.yml) | Instalamos y dejamos con la configuración base los firewalls FW01 y FW02 (OPNsense). Las 6 Windows, DC02 y el DHCP siguen sin empezar | Trabajo no planificado: firewalls en HA con el rango 192.168.202.84 a 192.168.202.87 asignado por el profesor. Se hizo ese día porque fue entonces cuando el profesor nos asignó el rango 192.168.202.84-87 para la WAN de los firewalls. Los montamos en ese momento porque eran la base de la red de clientes (VLAN 50) y del relay DHCP, que el DHCP con failover necesitaba para tener clientes que atender | El 19/11 se hizo todo en una sesión: HA y corte de red de los firewalls, DC02, DHCP01, DHCP02 y DHCP con failover. FILES01, FILES02 y BACKUP pasan a la próxima sesión (hechas el 23/11, [B20](#3-diario-de-trabajo-bitácora)) | Recuperado el 19/11: DC02 y el DHCP con failover quedan hechos en la semana 2, como pedía el plan, y además se adelanta la alta disponibilidad de la red. El relay DHCP y el cliente de prueba, que faltaban de la semana 2, se completaron el 23/11 ([B20](#3-diario-de-trabajo-bitácora)) |
| D10 | Semana 4 del plan: DFS (sistema de archivos distribuido), permisos, cuotas, perfiles, GPO y réplica de MariaDB, con las pruebas desde un puesto cliente al final | El 26/11 y el 27/11 hicimos DFS, permisos, cuotas, perfiles, GPO y la réplica de MariaDB, y unimos PC01 al dominio&#32; | Trabajo fuera del horario de clase&#32; | Trabajo adelantado, no retrasado: lo que quedaba de la semana 4 se hizo antes de lo previsto y las 15 pruebas del Anexo I se pasaron el 01/12 | Positivo: la semana 4 queda casi cerrada antes de tiempo. Las 15 pruebas del Anexo I ya están pasadas y el cierre de la Fase 1, documentación incluida, sigue fijado para el 4/12 |

**Ruta crítica hasta el 4/12.** Son las tareas que dependen unas de otras: sin dominio no hay usuarios, sin usuarios no hay permisos y sin permisos no se pueden hacer las pruebas. Si cualquiera de ellas se retrasa, se retrasa también el final. Las tareas "con holgura", en cambio, pueden moverse sin afectar a la fecha de entrega. Por eso los desfases [D7](#4-desfases-respecto-al-calendario) y [D8](#4-desfases-respecto-al-calendario), que retrasaron el dominio, son los que más nos preocupan.

**Dependencias entre tareas.** El diagrama muestra lo mismo que el cronograma de abajo, pero ordenado por dependencias en lugar de por fechas: cada flecha indica qué tarea tiene que estar hecha antes de empezar la siguiente. En verde, lo que ya está hecho; en blanco, lo pendiente; en rojo, la ruta crítica hasta la presentación final.

![dependencias entre tareas de la Fase 1 · 15 tareas](../diagramas/dependencias-fase1.png)

*Figura 4.1.* Dependencias entre las tareas de la Fase 1 y ruta crítica hasta la presentación del 14/12.

*Cómo leer los ID que van detrás de cada barra:*&#32;

- **S** = semana del plan semanal del apartado [sección 14](#14-plan-para-lo-que-queda-de-trimestre) ([S1](#14-plan-para-lo-que-queda-de-trimestre) es la semana del 10/11, [S5](#14-plan-para-lo-que-queda-de-trimestre) el cierre del 4/12 y [S6](#14-plan-para-lo-que-queda-de-trimestre) el margen hasta el 14/12) .
- &#32;**B** = sesión de la bitácora ya realizada ([sección 3](#3-diario-de-trabajo-bitácora)).&#32;
- Los desfases de la tabla de arriba usan **D**.

```mermaid
%%{init: {'theme': 'base', 'themeVariables': {'taskBkgColor': '#4c78a8', 'taskBorderColor': '#2f5d8a', 'taskTextLightColor': '#ffffff', 'taskTextColor': '#ffffff', 'taskTextOutsideColor': '#333333', 'doneTaskBkgColor': '#54a24b', 'doneTaskBorderColor': '#3b7a34', 'taskTextDarkColor': '#ffffff', 'critBkgColor': '#e45756', 'critBorderColor': '#b23b3a', 'sectionBkgColor': '#f9dcdc', 'altSectionBkgColor': '#dbe9f7', 'sectionBkgColor2': '#f9dcdc', 'titleColor': '#1f2937'}}}%%
gantt
    title Ruta crítica de la Fase 1 (plan de la sección 14)
    dateFormat YYYY-MM-DD
    axisFormat %d/%m
    section Ruta crítica
    DC01 y bosque (hecho) (B17)            :done, crit, a1, 2026-11-16, 1d
    DC02 y dcdiag (S1)                    :done, crit, a2, 2026-11-19, 1d
    DHCP con failover y red de clientes (S2) :done, crit, a3, 2026-11-19, 1d
    Alta de usuarios del CSV (S3)           :done, crit, a4, 2026-11-24, 1d
    Perfiles, web y MariaDB (S3)         :done, crit, a4b, 2026-11-26, 1d
    Pruebas 1 a 8 (hechas el 01/12) (S4)    :done, crit, a5, 2026-12-01, 1d
    Pruebas 9 a 15 (hechas el 01/12) y memoria cerrada (S5) :crit, a6, 2026-12-04, 1d
    Margen y ensayo de la defensa (S6)    :milestone, a7, 2026-12-08, 0d
    Presentación de la Fase 1 (14/12)    :milestone, a8, 2026-12-14, 0d
    section Con holgura
    DNS de las Linux y discos de WEB y DB (S2) :done, b1, 2026-11-23, 1d
    Web, MariaDB y backups (S4)           :b2, 2026-12-01, 2026-12-03
```

### Detalle de D2: preparación del servidor e instalación de Proxmox

Teníamos margen en el calendario, así que Proxmox quedó instalado el 15/10, justo en la fecha prevista. Lo que sí se retrasó fue la red de ese hito (las VLAN), que no quedó configurada hasta el 05/11. Por el camino nos encontramos con estas complicaciones:

1. Al principio no conseguíamos entrar en la BIOS: no dábamos con la tecla correcta y, como el servidor es muy lento, cada reinicio nos costaba entre 10 y 15 minutos.
2. Cuando por fin llegábamos a una pantalla de configuración, resultó que no era la BIOS. Buscamos cómo hacerlo y le prestamos la pantalla a otro grupo por si ellos sabían entrar.
3. Además, la instalación se reiniciaba sola porque el RAID estaba mal configurado. El 13/10 configuramos el RAID en la controladora y el 15/10 ya pudimos instalar Proxmox.

Para recuperar el tiempo perdido buscamos formas de configurar las máquinas más rápido, y así entraron en el proyecto Ansible (instalado el 29/10, [D3](#4-desfases-respecto-al-calendario)) y la plantilla cloud-init ([D6](#4-desfases-respecto-al-calendario)).

### Detalle de D7: Ansible sobre las VMs Windows

Conviene aclarar algo antes: Ansible no instala sistemas operativos, sino que configura máquinas que ya existen. El 12/11 lo lanzamos desde la VM Ansible contra Proxmox para rehacer las 7 VMs Windows con el playbook [proxmox-vms-windows.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/proxmox-vms-windows.yml) ([sección 9.5](#95-detalle-del-playbook-proxmox-vms-windowsyml)). Así les pusimos de una sola vez la ISO buena de Windows Server 2025 (antes tenían montada la de idiomas y características, la LOF), los drivers VirtIO y la VLAN 40. Windows lo instalamos después a mano, desde la consola ([sección 11.1](#111-instalación-de-windows-server-2025)).

Una vez instalado el sistema, Ansible nos sirve durante toda la vida del servidor: para configurar la red, instalar aplicaciones, actualizar o cambiar parámetros (en Windows, a través de WinRM).

### **Por qué adelantamos Checkmk (D5).**

Checkmk no estaba en el plan de la Fase 1: lo añadimos el 05/11, cuando ya íbamos con retraso. Nos costó una sesión y retrasó el inicio de Windows ([D4](#4-desfases-respecto-al-calendario)), pero decidimos incorporarlo igualmente por cuatro motivos:

- **Responde a un problema del enunciado:** Dirección cita la falta de monitorización como uno de los problemas de la infraestructura actual.
- **Hace visible la redundancia:** si cae DC01 o WEB01, Checkmk lo avisa. En la demo de «apagar el principal y el servicio sigue» servirá de evidencia.
- **Prepara la Fase 2:** la IA tiene que trabajar con datos reales de la infraestructura. Checkmk ya acumula métricas, así que llegaremos a la Fase 2 con semanas de historial.
- **Agiliza el trabajo:** el alta es automática con Ansible, así que cada VM nueva, incluidas las 7 Windows, quedará vigilada relanzando un playbook. Riesgos como la sobreasignación del disco thin se vigilan sin revisarlos a mano.

El impacto fue una sesión de retraso en ese momento. A cambio, en la semana 5 podremos comprobar la redundancia mucho más rápido, y la Fase 2 arrancará con datos ya recogidos.

## 5. Diseño: decisiones tecnológicas

**Qué se nos pedía**

El enunciado nos pedía escoger y justificar la plataforma de virtualización y el conjunto de sistemas operativos y servicios, y deja claro que toda decisión técnica tiene que quedar justificada por escrito. Es, además, lo que más pesa en la nota de la fase después de los servicios: el diseño y la justificación técnica suponen un 25 %.

**Qué hicimos**

Hemos recogido en una tabla las 49 decisiones que tomamos, cada una con lo que elegimos, las alternativas que valoramos y por qué nos quedamos con esa opción. Las que marcan el resto del proyecto son Proxmox como hipervisor, un entorno mixto con Windows Server 2025 y Ubuntu 24.04, el RAID 10, Ansible para automatizar y Checkmk para monitorizar. Debajo de la tabla hay un mapa que las ordena por capas, desde el hardware hasta la documentación.

| # | Capa | Decisión | Elegido | Descartado | Por qué | Riesgo y mejora |
| --- | --- | --- | --- | --- | --- | --- |
| DT1 | Hardware | Almacenamiento | RAID 10 en la controladora (4 × 900 GB) | ZFS, RAID 1, RAID 5 | Aguanta la caída de un disco por espejo y rinde bien con muchas VMs | Se pierde la mitad de la capacidad (\~1,8 TB útiles); el RAID no sustituye a los backups |
| DT2 | Virtualización | Hipervisor | Proxmox VE 9.2.2 | XCP-ng, VMware ESXi | Libre, interfaz web, VLAN y LVM-thin nativos, plantillas y cloud-init | — |
| DT3 | Virtualización | Despliegue Linux | Plantilla cloud-init 9000 | Instalar cada VM con ISO | Clonado en minutos y configuración idéntica | — |
| DT4 | Virtualización | Corrección de las VMs Windows | Borrarlas y recrearlas con el playbook (etiqueta ws2025) | Modificar cada VM con qm set | Estaban vacías; quedan las 7 iguales y el playbook es idempotente | — |
| DT5 | Virtualización | Recursos de las VMs | Ajustados a la carga de cada servicio el 19/11: 36 vCPU y 78 GB asignados de 128 GB ([sección 8.1](#81-redimensionado-de-ram-y-cpu-1911)) | El mismo tamaño para todas; dejar los valores iniciales | Con 2 GB los DHCP paginaban, FILES necesita más CPU por DFS-R y SMB, y DB iba sobrada. Quedan unos 50 GB libres para la Fase 2 | Unos 1,5 vCPU por hilo: vigilar la CPU del host con Checkmk |
| DT6 | Red | Router entre VLAN y NAT | Proxmox (vmbr1.40, vmbr1.100, ip\_forward y MASQUERADE), hasta el corte del 19/11 | OPNsense, pfSense | No hay firewall físico y es lo más rápido de montar | Punto único de fallo; sustituido el 19/11 por FW01 y FW02 en HA |
| DT7 | Red | Firewall y router entre VLAN (desde el 19/11) | OPNsense 26.7 en dos VMs (FW01 y FW02) con CARP, pfsync y sincronización XMLRPC por una VLAN dedicada (99) | pfSense; un solo firewall; seguir con Proxmox | Libre, con interfaz web, reglas por interfaz, NAT, relay DHCP y HA nativa. Con CARP los equipos usan siempre la misma puerta de enlace (la VIP): si cae FW01, FW02 la asume en segundos | Los dos firewalls corren en el mismo Proxmox: protegen de la caída de una VM, no del host. Sincronización con root y regla TEMPORAL que lo permite todo: usuario dedicado y reglas mínimas en la Fase 3 |
| DT8 | Red | Routing y NAT | En FW01/FW02 (OPNsense en HA con CARP) desde el 19/11 | Dejar el routing y el NAT en Proxmox, que era la configuración inicial | Proxmox enrutando era un punto único de fallo reconocido y mezclaba el hipervisor con la función de red; en los firewalls hay redundancia, reglas y registro del tráfico | Un error en las reglas corta todas las VLAN a la vez. Mitigación: exportar y versionar la configuración de OPNsense antes de cada cambio |
| DT9 | Red | Identificador del grupo CARP | VHID 7 en la WAN; en las VLAN internas, el número de la VLAN (40, 50 y 100) | VHID 8 y 34 | Con tcpdump vimos que en la red del aula ya se usan el 8 (192.168.202.38) y el 34 (192.168.202.35). Dos grupos con el mismo VHID harían chocar sus VIP. El 7 coincide con nuestro número de grupo. Las VLAN internas no salen del servidor, así que ahí usamos el número de cada VLAN, que es fácil de recordar | — |
| DT10 | Red | Red de clientes | VLAN 50 (192.168.50.0/24), puerta de enlace en la VIP 192.168.50.1 y relay DHCP en OPNsense apuntando a DHCP01 y DHCP02 | Relay DHCP en Proxmox; meter los clientes en la VLAN 40 de servidores | El relay vive en el firewall, que ya tiene la VIP CARP: si cae FW01, el secundario sigue reenviando las peticiones DHCP. Separar clientes de servidores permite filtrar el tráfico entre las dos redes | El relay depende de la VIP: si CARP no conmuta bien, los clientes se quedan sin IP. Pendiente de probar la conmutación con un cliente real pidiendo dirección |
| DT11 | Red | Relay DHCP de la VLAN 50 | En OPNsense, hacia DHCP01 (.12) y DHCP02 (.13) | dnsmasq en Proxmox ([proxmox-vlan50-relay.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/proxmox-vlan50-relay.yml)) | El relay lo hace quien será el gateway de esa VLAN, y no hay que cambiar la red de Proxmox | Solo reenvía desde el firewall que está MASTER: falta probar la conmutación con un cliente pidiendo IP |
| DT12 | Red | Opciones del asistente de OPNsense | Sin servidor DHCP en la LAN y sin bloquear las redes RFC1918 («las direcciones IP privadas: 10.0.0.0/8, 172.16.0.0/12 y 192.168.0.0/16, que no deben llegar desde Internet») en la WAN | DHCP de OPNsense; bloqueo RFC1918 (opción por defecto) | El DHCP lo dan DHCP01 y DHCP02 con failover, como pide el enunciado. La WAN está en la red privada del aula (192.168.200.0/22): con el bloqueo no saldría nada | En producción, con una WAN pública, se activaría el bloqueo RFC1918 |
| DT13 | Red | Sistema de ficheros de OPNsense | UFS, el sistema de ficheros clásico de FreeBSD: sencillo y ligero | ZFS: comprueba la integridad de los datos, permite instantáneas y espejo entre discos, pero usa bastante RAM como caché | Cada firewall tiene 4 GB de RAM y 20 GB de disco: mejor que la memoria la use el firewall. Lo que aporta ZFS ya lo dan el RAID 10 del servidor y las instantáneas y copias de Proxmox. Si un firewall se estropea, FW02 sigue dando servicio y la configuración está copiada por XMLRPC: basta con reinstalar y sincronizar | Sin comprobación de integridad dentro de la VM. Si los firewalls tuvieran más RAM o discos propios, ZFS sería la opción más robusta |
| DT14 | Red | Acceso de administración | SSH con ProxyJump por Proxmox y túneles SSH | Rutas estáticas, VPN Tailscale, redirección de puertos | No requiere administrador en el PC ni abre puertos | — |
| DT15 | Red | IP de los DC | Fija: DC01 .10 y DC02 .11 | IP por DHCP con reserva | Son el DNS del dominio y el DHCP depende de ellos | — |
| DT16 | Red | IP del resto de Windows | Bloques por función: .12/.13, .30/.31, .50 | IPs consecutivas .12 a .16 | La IP indica la función y deja sitio para crecer | — |
| DT17 | Sistemas operativos | Ecosistema | Mixto: Windows + Linux | Solo Linux con Samba AD | GPO, perfiles, ABE y DFS nativos en Windows; Linux donde es más ligero | — |
| DT18 | Sistemas operativos | SO Linux | Ubuntu Server 24.04 LTS | Debian 12 | LTS, imagen cloud oficial y paquete oficial de Checkmk | — |
| DT19 | Sistemas operativos | SO Windows | Windows Server 2025 (evaluación) | Windows Server 2022 | Soporte estándar hasta 2029 y extendido hasta 2034 | Evaluación de 180 días: caduca hacia el 11/05/2027; ampliable con slmgr /rearm&#32; |
| DT20 | Sistemas operativos | Edición | Experiencia de escritorio | Server Core | Consolas gráficas para demostrar los conceptos y hacer capturas | Más superficie de ataque y consumo; Server Core en la Fase 3 |
| DT21 | Dominio y servicios | Nombre del dominio | cibernova.local (NetBIOS CIBERNOVA) | cibernova.internal, ad.cibernova.es | Nombre clásico y fácil de reconocer | .local también lo usa mDNS y puede fallar en clientes Linux ([P3](#12-problemas-encontrados-y-soluciones)) |
| DT22 | Dominio y servicios | Estructura de OUs | OU=CiberNova y OU Servidores; equipos nuevos a Equipos\\Puestos | Contenedor Computers por defecto | Permite aplicar GPO solo a servidores o solo a puestos | — |
| DT23 | Dominio y servicios | Failover DHCP (dos servidores DHCP comparten el mismo rango de IPs; si uno cae, el otro sigue dando IPs) | Equilibrio de carga 50/50 (load balance: cada servidor atiende a la mitad de los equipos que piden IP), MCLT (Maximum Client Lead Time: margen de tiempo que un servidor puede alargar una IP prestada sin que su compañero lo sepa; también es lo que espera antes de quedarse con todo el rango si el otro cae) de 1 h (aplicado el 19/11, estado Normal: los dos servidores se ven y se sincronizan) | Espera activa (hot standby: uno da todas las IPs y el otro solo entra si el primero cae); ámbito dividido 80/20 (split scope: cada servidor tiene su propio trozo del rango, 80 % y 20 %, sin sincronizarse entre ellos) | Los dos servidores reparten IPs y comparten las concesiones (leases: el registro de qué IP se ha prestado a qué equipo y hasta cuándo) | — |
| DT24 | Dominio y servicios | Reenviadores DNS | 8.8.8.8 y 1.1.1.1 | DNS del centro; sugerencias de raíz | El DNS del centro no responde desde el laboratorio ([P5](#12-problemas-encontrados-y-soluciones)) | Las consultas externas salen a servidores públicos; en producción, DNS corporativo |
| DT25 | Automatización | Herramienta | Ansible 2.16 | Scripts Bash sueltos | Idempotencia y playbooks versionados en Git | — |
| DT26 | Automatización | Configuración de las VMs en Proxmox | Ansible contra proxmoxAB por SSH como root | Bucle de bash; API de Proxmox con token | Automatiza también el hipervisor y queda versionado | Quien controle la VM Ansible controla Proxmox; en la Fase 3, token con permisos mínimos |
| DT27 | Automatización | Lenguajes | PowerShell (túneles) + Ansible (despliegue) | Solo PowerShell; solo Ansible | PowerShell no necesita administrador; Ansible centraliza y es idempotente | La VM Ansible y Proxmox son puntos únicos de acceso; se reconstruyen desde GitHub |
| DT28 | Automatización | Conexión con Windows | WinRM por HTTP (5985) con NTLM y become runas | HTTPS con certificado; Kerberos; OpenSSH | Funciona solo con Enable-PSRemoting; runas evita el doble salto | No verifica la identidad del servidor; HTTPS en la Fase 3 |
| DT29 | Automatización | Configuración inicial de las Windows (IP, DNS, WinRM, nombre) | qm guest exec desde el shell de Proxmox, una vez instalado el agente QEMU (desde el 19/11) | Teclear en la consola noVNC; SConfig | El teclado de noVNC cambia símbolos ([P13](#12-problemas-encontrados-y-soluciones) y [P25](#12-problemas-encontrados-y-soluciones)). Los comandos quedan escritos, se repiten igual en cada servidor y no dependen de la consola | Necesita el agente QEMU en cada VM, y root en Proxmox puede ejecutar comandos dentro de las VMs: proteger el acceso a Proxmox (Fase 3) |
| DT30 | Automatización | Alta de usuarios del Anexo I | Script de PowerShell (alta-usuarios.ps1) que se ejecuta en DC01 y lee el CSV, lanzado desde Ansible con ad-05-usuarios.yml | Hacerlo solo con Ansible (colección microsoft.ad); hacerlo en Python | El módulo ActiveDirectory ya viene con Windows y hace de una vez grupos, anidamientos, horarios y PSO; además el Anexo pide un script que lea el CSV y así se puede ejecutar a mano en el DC. Con Ansible solo, lo mismo queda repartido en muchas tareas y cuesta leerlo | Las contraseñas iniciales quedan en un CSV dentro de DC01: hay que borrarlo al acabar las pruebas. Mejora para la Fase 3: entregarlas por otro medio y no dejar fichero |
| DT31 | Secretos y cuentas | Gestión de secretos | Ansible Vault (AES256) | Variables en texto plano | Ningún secreto en claro en Git | — |
| DT32 | Secretos y cuentas | Contraseña del vault | En /dev/shm durante la sesión | --ask-vault-pass; fichero en disco | No se escribe en cada playbook ni queda en disco | Legible mientras dura la sesión; permisos 600 y borrarla al cerrar |
| DT33 | Secretos y cuentas | Cuenta para la API de Checkmk | Cuenta de servicio automation | Usar cmkadmin | Separa los cambios automáticos de los humanos | Pendiente: rol con menos permisos que Administrator |
| DT34 | Monitorización | Monitorización | Checkmk 2.5 Community | Zabbix; Prometheus + Grafana | Gratis, descubrimiento automático y alta de hosts por API con Ansible | — |
| DT35 | Pruebas | Dónde probar el alta antes de lanzarla | Dominio de prueba aislado: la VM 900, clon de DC01 desde el snapshot pre-ad, en la VLAN 999 sin nadie más | Probar directamente en cibernova.local confiando en los snapshots | 101 cuentas, 62 grupos DL\_ y una PSO no se estrenan en el dominio bueno. En la VLAN 999 se comprobó que no se llega ni a DC02 ni a la puerta de enlace, así que un error no podía tocar nada real | Cuesta una VM y un rato de clase, y hay que acordarse de borrarla: la VM 900 se eliminó el mismo día |
| DT37 | Documentación | Repositorio de la VM Ansible | Un único clon de GitHub en \~/cibernova/repo, con git pull al empezar y git push al acabar | Seguir con la carpeta local \~/cibernova/ansible y subir los ficheros a mano por la web | Había dos copias que ya no coincidían y el trabajo desde el 12/11 estaba sin subir. Con una sola copia hay historial, respaldo fuera del servidor y los dos vemos lo mismo | Hay que acordarse del git pull antes de tocar nada, y el token de la VM caduca a los 30 días; cuando deje de hacer falta hay que revocarlo |
| DT38 | Pruebas | Cómo comprobar las pruebas del Anexo I | Para el horario de conexión, los perfiles y el cambio de contraseña, iniciamos sesión real en el PC de pruebas (CN-PC01) con cada usuario. Para los permisos, la cuota de disco y la auditoría, usamos el script pruebas-permisos.ps1 en FILES01, que simula la identidad de cada usuario con una sesión S4U (ver [apartado 9](#9-automatización-con-ansible)) y cuyo resultado comprobamos con Acceso efectivo (ver [apartado 11.7](#117-pruebas-del-anexo-i-0112)). | Iniciar sesión en PC01 con cada usuario para las 15 pruebas, como preveía el guion | Con este método, Windows evalúa cada prueba como si el usuario hubiera iniciado sesión real: comprueba sus grupos (modelo AGDLP, [apartado 5](#5-diseño-decisiones-tecnológicas)), los permisos NTFS de las carpetas y las cuotas de disco (FSRM), sin que tengamos que conocer ni cambiar las diez contraseñas y sin depender del horario de cada usuario. Las pruebas que solo tenían sentido iniciando sesión de verdad (horario, perfiles, contraseña) se hicieron con el otro método. | El script comprueba los permisos por la ruta local del disco (F:), no por el recurso compartido ni por DFS: no tiene en cuenta los permisos del recurso compartido, ni se puede ver si funciona ABE, el filtro que oculta en el Explorador las carpetas sin permiso (Acceso efectivo sí los tiene en cuenta). Mejora para la demostración: repetir dos o tres pruebas desde PC01 usando la unidad de red G: en vez de F:. |
| DT39 | Dominio y servicios | Hora de las Linux del dominio (DB01, DB02 y CMK) | systemd-timesyncd sincronizando contra DC01 y DC02, con el límite RootDistanceMaxSec subido a 30 segundos (detalle en el [apartado 11.8](#118-revisión-final-de-los-servicios-0212)), aplicado con el playbook linux-01-dominio.yml. | Dejar el límite por defecto de 5 s; sincronizar las Linux con un NTP externo | Con el límite de fábrica (5 s), timesyncd rechazaba a los controladores de dominio y las Linux se quedaban sin sincronizar (incidencia P53, [apartado 12](#12-problemas-encontrados-y-soluciones)). Es un problema porque, en un dominio, la hora de cada equipo tiene que coincidir con la de los controladores para que funcione Kerberos. Al subir el límite a 30 segundos, las tres máquinas sincronizan con dc01, en el nivel 3 de la jerarquía de hora (estrato 3). | Aceptamos una fuente de hora con más margen de error del habitual: la variación (jitter) ronda los 220-240 ms, por debajo del umbral de aviso que fijamos en Checkmk, 500 ms (ver [DT41](#5-diseño-decisiones-tecnológicas)). |
| DT40 | Monitorización | Cifrado de la salida del agente de Checkmk | Registrar el Agent Controller de Checkmk (detalle en el [apartado 10](#10-monitorización-con-checkmk)) con el playbook checkmk-02-registro-tls.yml, usando la cuenta automation y su secreto guardado en el vault. | Dejar el agente sin TLS; registrar cada equipo a mano | Sin registrar, la comunicación del agente viajaba sin cifrar y los 16 equipos aparecían en aviso (WARN) en Checkmk. Con un solo playbook cubrimos todas las Linux, la VM Ansible, Proxmox y los 7 Windows, y es idempotente: se puede volver a ejecutar sin problema, porque si un equipo ya está registrado no hace nada. | Depende de la cuenta automation, que todavía tiene el rol de Administrador completo (ver [DT33](#5-diseño-decisiones-tecnológicas)), más permisos de los que necesita solo para esto. Mejora pendiente para la Fase 3: darle un rol con solo los permisos justos. |
| DT41 | Monitorización | Umbrales de hora en Checkmk | Reglas propias de Checkmk: en las Windows (regla w32time\_status) avisamos si el nivel de la jerarquía de hora (estrato, ver [DT39](#5-diseño-decisiones-tecnológicas)) llega a 7 y es crítico a partir de 8; en las Linux (regla timesyncd\_time) avisamos si la variación (jitter) supera 500 ms y es crítico a partir de 1 segundo. | Los valores por defecto (CRIT con estrato 5 y aviso a partir de 200 ms de jitter) | En nuestro dominio, DC01 está en el estrato 3, DC02 en el 4 y el resto de equipos en el 4-5: con el umbral por defecto (crítico a partir de estrato 5), Checkmk marcaba como crítico un equipo que en realidad estaba bien (FILES02). Además, la variación real de hora contra los controladores de dominio es de 220-240 ms, por encima del umbral de aviso por defecto (200 ms). | Umbrales más permisivos: si la hora se degradara poco a poco, el aviso llegaría más tarde |
| DT42 | Secretos y cuentas | Límites de las cuentas especiales recepcion.bcn y auditor.ext | recepcion.bcn solo puede iniciar sesión en el equipo CN-PC01 (restricción LogonWorkstations de Active Directory), y auditor.ext caduca el 01/07/2027, cuando acaba la Fase 3; los dos valores están en config-alta.psd1 (ver [apartado 11.4](#114-alta-de-usuarios-grupos-y-permisos-2411)). | Dejarlas sin límite de equipo ni fecha de caducidad, como estaban hasta el 02/12 | recepcion.bcn es una cuenta que usan varias personas (compartida): limitarla al ordenador de recepción reduce desde dónde se puede usar, aunque alguien llegara a saber la contraseña. auditor.ext es una cuenta externa, de alguien ajeno a la empresa: si nadie se acuerda de desactivarla al acabar la auditoría, con esta fecha de caducidad deja de funcionar sola. Como los dos valores están en config-alta.psd1, el script de alta los vuelve a aplicar cada vez que se ejecuta. | recepcion.bcn sigue siendo una cuenta compartida entre varias personas, y además no puede cambiar su propia contraseña. CN-PC01 es el PC del laboratorio de clase: en una implantación real sería el ordenador físico de recepción. |
| DT43 | Secretos y cuentas | Inicio de sesión de las cuentas adm. y svc\_ (Anexo I, ap. 5) | Grupo G\_Cuentas\_Servicio con las 4 cuentas svc\_ y dos GPO: CN-C-Puestos-Sin-Admin (OU Equipos) deniega inicio local y RDP a G\_Cuentas\_Servicio y G\_Adm\_Sistemas; CN-C-Servicio-Sin-Inicio (OU Servidores y Domain Controllers) solo a G\_Cuentas\_Servicio | Poner las cuentas una a una en la directiva; una sola GPO para todo el dominio | Con un grupo, una cuenta de servicio nueva (la de la Fase 2) solo hay que meterla en él. Dos GPO porque las cuentas adm. no deben entrar en los puestos pero sí en los servidores, que es donde trabajan. Se mantiene Invitados en «Denegar el inicio de sesión local» porque la directiva sustituye la lista completa | Los puestos se administran en remoto (WinRM, MMC) o con el Administrador local. CIBERNOVA\\Administrador queda fuera de los grupos como acceso de emergencia: hay que protegerlo en la Fase 3. No afecta a svc\_backup (accede por red) ni a Ansible (WinRM) |
| DT44 | Dominio y servicios | Movimientos de personal (Anexo I, ap. 11) | Script aparte scripts/movimientos-personal.ps1 con scripts/datos/movimientos.csv (M1 a M4), que llama a alta-usuarios.ps1 y marca cada movimiento hecho con \[Mx\] en Notas. Se lanza desde el escritorio de DC01, uno a uno, primero con -WhatIf, y solo cuando lo indique el profesorado | Solo editar el CSV y volver a lanzar el alta (lo previsto el 24/11); lanzarlo desde Ansible | La baja (deshabilitar, mover a Bajas, acceso temporal de jorge.prieto a la carpeta) y el cambio de cuotas en FILES01 y FILES02 no caben en el alta. Desde Ansible falla la conexión a FILES01 por el doble salto (P64) | Depende de que alguien lo lance a mano en DC01. Mejora: delegación Kerberos restringida (o CredSSP controlado) para poder lanzarlo desde Ansible |
| DT45 | Dominio y servicios | Conmutación de la base de datos | DB02 no se promociona automáticamente: con DB01 caída, los datos siguen disponibles para consulta y la promoción, si hace falta, es manual | Promoción automática (MaxScale, Orchestrator o Galera) | En la Fase 1 la web no escribe en MariaDB, así que basta con que los datos sigan accesibles. Probado el 03/12: la réplica se reanuda sola al volver DB01 sin perder nada | Las escrituras se paran mientras DB01 está caída; promover DB02 a mano obliga a rehacer la réplica. Mejora para cuando la web use la base de datos |
| DT46 | Dominio y servicios | Contenido web de la Fase 1 | Página corporativa estática subida por SFTP con el usuario deploy; sin conexión con MariaDB | Web dinámica conectada a MariaDB ya en la Fase 1 | Demuestra el flujo de publicación (SFTP enjaulado, rsync a WEB02) sin añadir una aplicación que mantener antes de la entrega | El usuario cibernova\_web de MariaDB queda sin uso. Conectar la web a la base de datos queda como mejora |
| DT47 | Red | Escritorio remoto en DC01 | Activado con NLA y accesible solo por túnel SSH a través de Proxmox (ssh -F NUL -N -L 33891:192.168.40.10:3389 root@192.168.202.7) | Seguir trabajando solo por la consola noVNC de Proxmox | noVNC no transmite bien mayúsculas ni símbolos (P13, P52). Por RDP se trabaja con el teclado del PC del aula y se pueden copiar textos | Abre el 3389 en el DC. Mitigación: NLA y sin exponerlo fuera de la VLAN 40. En la Fase 3, limitar el 3389 a la IP de gestión |
| DT48 | Pruebas | Cliente de pruebas de la VLAN 50 | Mantener la VM 120 (cliente-prueba, Ubuntu), normalmente apagada | Borrarla tras probar el relay (lo previsto el 23/11); usar solo CN-PC01 | Permite repetir la prueba del relay y de la conmutación del DHCP en la demostración sin depender de CN-PC01, cuyo agente QEMU no arranca (P47) | Una VM más que mantener; ocupa poco (1 GB de RAM, apagada) |
| DT49 | Secretos y cuentas | Cuenta de administración de los Linux | Cuenta local cnadmin, con clave SSH y sudo, para Ansible y para entrar por consola en una emergencia; la cuenta personal alex queda bloqueada y caducada en WEB01, WEB02, DB01, DB02 y CMK (04/12) | Seguir con alex, la cuenta personal de un integrante, creada por cloud-init en la plantilla 9000 | Separa la automatización de las personas: la cuenta no depende de un integrante ni del dominio (las DMZ no están unidas), y las personas administran con su cuenta adm. del dominio | La comparten los dos integrantes y tiene sudo. Fase 3: rotar su contraseña y su clave, auditar su uso y quitar alex también de la VM Ansible |
| DT50 | Dominio y servicios | Permisos de la cuenta de copias | svc\_backup, en G\_Svc\_Backup, solo con Modificar en F:\\copias de BACKUP; la copia la lanza FILES01 por volumen (VSS) con Copias de seguridad de Windows Server | Consulta de G\_Svc\_Backup en toda la estructura de F:\\Empresa, o el grupo Operadores de copia de seguridad | La copia por volumen no necesita leer carpeta a carpeta, así que la cuenta solo puede escribir en el destino (mínimo privilegio). Resuelve lo que el Anexo I tenía como pendiente | Si un día se copia carpeta a carpeta, habrá que darle lectura. Mejora: cuenta de servicio administrada (gMSA) |

**Mapa de decisiones por capa.** Las 41 decisiones de la tabla, ordenadas desde el hardware hasta la documentación. En verde, lo elegido; en naranja, las decisiones con un riesgo aceptado que mejoraremos en la Fase 3; debajo de cada una, las alternativas descartadas. El mapa está dibujado en este documento y se edita aquí; la versión anterior en draw.io ([`decisiones-tecnicas-fase1.drawio`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/diagramas/decisiones-tecnicas-fase1.drawio)) tiene 32 decisiones y está pendiente de actualizar.

![decisiones técnicas por capa · 41 decisiones, 9 capas](../diagramas/decisiones-tecnicas-fase1.png)

*Figura 5.1.* Mapa de las 41 decisiones técnicas de la Fase 1 por capa, del hardware a la documentación: en verde lo elegido y en naranja las decisiones con un riesgo aceptado. Dibujado en este documento; la versión en diagrams.net ([`docs/diagramas/decisiones-tecnicas-fase1.drawio`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/diagramas/decisiones-tecnicas-fase1.drawio)) está pendiente de actualizar.

## 6. Diseño de red: VLANs, IPs y diagrama

**Qué se nos pedía**

CiberNova necesitaba una red en la que los servidores no compartieran espacio con los ordenadores de los empleados, y en la que la web pudiera estar abierta al exterior sin que eso pusiera en peligro el resto de la empresa. También tenía que haber dos servidores DHCP trabajando a la vez, de forma que si uno cae los equipos sigan recibiendo dirección.

**Qué hicimos**

Separamos la red en tres zonas: una para los servidores, otra para los puestos de trabajo y una DMZ solo para la web. Al principio era el propio Proxmox el que conectaba estas zonas entre sí y con Internet. A partir del 19/11 pasamos esa tarea a dos firewalls que se cubren el uno al otro, para que la red no dependa de un único punto. En los apartados siguientes se explica cómo está montada cada parte.

Dividimos la red en zonas para que cada tipo de equipo tenga su sitio: los servidores internos en la VLAN 40, los puestos de trabajo en la VLAN 50 y la web aparte, en una DMZ (VLAN 100). La idea de la DMZ es que, si alguien llegara a comprometer WEB01, no tuviera un camino directo hacia los controladores de dominio ni hacia los ficheros. Quienes conectan estas zonas entre sí y con la red del aula son dos firewalls OPNsense en alta disponibilidad, FW01 y FW02 ([apartado 6.4](#64-firewalls-opnsense-en-alta-disponibilidad-1711)). A Proxmox solo le dejamos una IP de gestión, la 192.168.40.4. De momento, una regla temporal deja pasar todo el tráfico entre VLAN; filtrarlo queda pendiente (ver [16.3](#163-riesgos-y-mejoras-para-las-fases-2-y-3)).

**Conceptos de red de la Fase 1.** Un recordatorio de conceptos importantes que aunque algunos se hayan visto en clase,  pueden confundir. Estos aparecen desde la [sección 5](#5-diseño-decisiones-tecnológicas), así que los explicamos aquí, antes del diagrama y de los apartados que los usan ([6.1](#61-redes) a [6.4](#64-firewalls-opnsense-en-alta-disponibilidad-1711)):

| Término | Qué es | En CiberNova |
| --- | --- | --- |
| OPNsense | Sistema operativo de firewall de código abierto basado en FreeBSD, que se gestiona por web. Hace de router, firewall con reglas por interfaz, NAT, relay DHCP y VPN | FW01 y FW02 son dos VMs con OPNsense 26.7 que sustituyen a Proxmox como router y NAT |
| WAN y LAN | Nombres de las interfaces de un firewall. La WAN es la que da al exterior, por donde se sale a Internet. La LAN es la que da a la red interna que protege | La WAN de FW01 y FW02 está en la red del aula (vmbr0). Su VIP, 192.168.202.86 con VHID 7, es la IP con la que salen a Internet todas las VLAN internas gracias al NAT de salida ([figura 6.4.14](#64-firewalls-opnsense-en-alta-disponibilidad-1711)), y sigue siendo la misma aunque caiga FW01. La LAN es la VLAN 40; además, los firewalls tienen las interfaces CLIENTES (50), DMZ (100) y SYNC (99) |
| NAT de salida (PAT) | PAT (Port Address Translation), también llamado NAT con sobrecarga o MASQUERADE: muchas IP privadas salen a Internet con una sola IP, y el router distingue cada conexión por el puerto | Las VLAN 40, 50 y 100 salen con la VIP de la WAN 192.168.202.86. Lo hacen los firewalls desde el 19/11; antes lo hacía Proxmox con MASQUERADE ([sección 6.3](#63-configuración-en-proxmox)). En OPNsense, el NAT de salida está en **modo híbrido**: mantiene las reglas automáticas, que traducen a la IP real de cada firewall, y añade nuestra regla manual, que traduce a la VIP para que la IP de salida no cambie si cae FW01 |
| HA (alta disponibilidad, *High Availability*) | Montar un servicio en dos (o más) máquinas para que, si una cae, la otra siga dando el servicio sin que los usuarios tengan que cambiar nada. Se consigue con una IP compartida (CARP), copiando las conexiones (pfsync) y copiando la configuración (XMLRPC) | FW01 y FW02 forman una pareja HA: si se apaga FW01, FW02 sigue haciendo de router, firewall y NAT, como se probó en el failover (figuras [6.4.17](#64-firewalls-opnsense-en-alta-disponibilidad-1711) a [6.4.19](#64-firewalls-opnsense-en-alta-disponibilidad-1711)) |
| CARP (*Common Address Redundancy Protocol*) | Protocolo de redundancia de la puerta de enlace, equivalente libre a VRRP o a HSRP de Cisco. Varios equipos comparten una misma IP; el que la tiene (MASTER) envía anuncios periódicos y, si deja de enviarlos, otro (BACKUP) se queda con la IP | FW01 es MASTER y FW02 BACKUP; si FW01 cae, FW02 asume las IP en segundos |
| VIP (IP virtual) | La IP compartida por CARP. No pertenece a ninguna máquina concreta, sino al grupo | 192.168.40.1 es la puerta de enlace de los servidores aunque las IP reales de los firewalls sean la .2 y la .3 |
| VHID (*Virtual Host ID*) | Es el número que identifica a cada pareja CARP, del 1 al 255. Los dos firewalls que comparten una VIP usan el mismo número en sus anuncios, y así saben que hablan de la misma IP. El número también forma la MAC de la VIP: termina en el VHID en hexadecimal (con VHID 7, 00:00:5e:00:01:07). Si otro equipo del aula usara el mismo VHID en la misma red, sus firewalls y los nuestros se tomarían por la misma pareja y las VIP chocarían: por eso cada grupo usa un número distinto. | Tenemos cuatro VIP, cada una con su VHID. En la WAN (red del aula) usamos el 7: antes de elegirlo vimos con tcpdump que otros equipos del aula ya usaban el 8 y el 34 ([figura 6.4.1](#641-montaje-de-los-firewalls-1711-paso-a-paso)), y el 7 estaba libre. En las VLAN internas (40, 50 y 100) no hay nadie más, porque no salen del servidor, así que usamos como VHID el mismo número de la VLAN para recordarlo fácilmente. |
| pfsync | Protocolo que copia de un firewall al otro la tabla de estados: las conexiones abiertas en cada momento | Al apagar FW01, el ping no se cortó porque FW02 ya conocía esa conexión |
| XMLRPC | Forma de ejecutar órdenes en otro equipo por HTTPS con mensajes en XML. OPNsense la usa para copiar la configuración | Las reglas, el NAT, los alias y las VIP se crean solo en FW01 y se copian a FW02 |

Dicho de forma sencilla: CARP decide cuál de los dos firewalls tiene la IP en cada momento, pfsync copia las conexiones abiertas y XMLRPC copia la configuración. Estos dos últimos viajan por la VLAN 99 (SYNC), un enlace que solo une los dos firewalls.

**La WAN y los VHID 7, 8 y 34, paso a paso.**

1. **Qué es la WAN aquí.** Cada firewall tiene una interfaz en la red del aula (192.168.200.0/22), que es por donde sale a Internet: es su WAN. Esa red no es solo nuestra; la comparten todos los equipos del aula.
2. **Qué hace CARP en la WAN.** Para que la salida a Internet no dependa de un solo firewall, FW01 y FW02 comparten la VIP 192.168.202.86. El MASTER (FW01) envía cada segundo, más o menos, un anuncio a la dirección multicast 224.0.0.18 que viene a decir «la IP del VHID 7 la tengo yo». Al ser multicast, el anuncio llega a todos los equipos de la red del aula, no solo a FW02.
3. **Qué es el VHID y de dónde sale.** No se genera solo: lo elige el administrador al crear la VIP en OPNsense (Interfaces > Virtual IPs > Settings), entre 1 y 255. Sirve para distinguir una pareja CARP de otra en la misma red. FW01 y FW02 usan el mismo, el 7, porque son la misma pareja.
4. **Por qué no vale cualquier número.** Si otro equipo del aula usara también el 7, nuestros firewalls tomarían sus anuncios por los de nuestra pareja y las VIP chocarían: podría haber dos MASTER a la vez o una VIP que salta de un servidor a otro.
5. **De dónde salen el 8 y el 34.** Son los VHID que ya usaban otros equipos del aula. Los vimos el 17/11 escuchando la red con `tcpdump` en proxmoxAB ([figura 6.4.1](#641-montaje-de-los-firewalls-1711-paso-a-paso), en el [apartado 6.4](#64-firewalls-opnsense-en-alta-disponibilidad-1711)): llegaban anuncios con VHID 8 desde 192.168.202.38 y con VHID 34 desde 192.168.202.35. De esos equipos solo sabemos la IP y el VHID que anunciaban: no hemos identificado qué son. Como el 7 no aparecía, lo elegimos porque la IP de proxmoxAB (192.168.202.7) termina en 7.
6. **Y en las VLAN internas.** Las VLAN 40, 50 y 100 solo existen dentro de nuestro servidor, así que ahí no puede chocar nadie. Usamos como VHID el número de la VLAN para recordarlo fácilmente.

**F****uncionamiento lógico de la HA** (CARP, pfsync, XMLRPC)

![Diagrama que junta los conceptos de red de los firewalls: WAN y LAN, VIP, VHID, CARP, SYNC, pfsync, XMLRPC y HA](../diagramas/conceptos-ha-firewalls-fase1.png)

*Figura 6.0.1.* Cómo encajan WAN y LAN, CARP, VIP, VHID, pfsync, XMLRPC y HA en FW01 y FW02. El original editable en diagrams.net está en [`docs/diagramas/conceptos-ha-firewalls-fase1.drawio`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/diagramas/conceptos-ha-firewalls-fase1.drawio).

**Diagrama de red de la Fase 1.**&#32;

Se lee de *izquierda *a derecha, siguiendo el camino del tráfico:&#32;

red del aula → `vmbr0` → VIP de la WAN → FW01 (activo) o FW02 (relevo) → VIP internas → `vmbr1` → cada VLAN con sus VMs.&#32;

`vmbr1` no tiene tarjeta física, así que para salir al aula todo pasa por los firewalls. FW01 y FW02 están uno encima del otro porque hacen lo mismo; la VLAN 99 entre ellos es solo su enlace de sincronización, no un paso del tráfico. Proxmox solo tiene `vmbr1.40` (.4) para gestión.&#32;

![Diagrama de red de la Fase 1: red del aula, vmbr0, firewalls FW01 y FW02 en HA con sus VIP, vmbr1 y las VLAN 40, 50 y 100 con cada VM](../diagramas/red-fase1.svg)

*Figura 6.0.2.* Diagrama de red de la Fase 1: la red del aula, `vmbr0`, FW01 y FW02 en alta disponibilidad con sus VIP, `vmbr1` y las VLAN 40, 50 y 100 con sus VMs. El original está en [`docs/diagramas/red-fase1.dot`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/diagramas/red-fase1.dot).

**Cómo leer el diagrama.** Términos de Proxmox que aparecen en él (la configuración detallada está en la [sección 6.3](#63-configuración-en-proxmox)):

| Término | Qué es | En CiberNova |
| --- | --- | --- |
| Bridge (`vmbr`) | Un switch virtual dentro de Proxmox. Las tarjetas de red de las VMs se «enchufan» a un bridge, y si este tiene una tarjeta física, sale por ella a la red real | Hay dos: `vmbr0` y `vmbr1` |
| `vmbr0` | Bridge unido a la tarjeta física `nic1` del servidor, es decir, a la red del aula | La IP de Proxmox (192.168.202.7) y la WAN de FW01 y FW02 |
| `vmbr1` | Bridge interno sin tarjeta física: lo que hay en él no sale del servidor si no pasa por los firewalls. Es VLAN-aware: separa el tráfico por VLAN | Todas las VMs internas y la LAN, CLIENTES, DMZ y SYNC de los firewalls |
| Etiqueta (`tag`) | Número de VLAN que Proxmox pone a la tarjeta de una VM en `vmbr1`. Decide en qué red está la VM | `tag=40` servidores, `tag=50` clientes, `tag=100` DMZ, `tag=99` SYNC |
| `vmbr1.40` | Subinterfaz de Proxmox en la VLAN 40: la IP con la que Proxmox está dentro de esa red | 192.168.40.4, solo para gestionarlo desde la VM Ansible |

### 6.1 Redes

| Red | VLAN | Rango | Gateway | Máquinas |
| --- | --- | --- | --- | --- |
| Servidores | 40 | 192.168.40.0/24 | 192.168.40.1 (VIP CARP de FW01 y FW02) | Ansible, CMK, DB01, DB02, Windows |
| DMZ | 100 | 192.168.100.0/24 | 192.168.100.1 (VIP CARP de FW01 y FW02) | WEB01, WEB02 |
| Aula | — | 192.168.200.0/22 | 192.168.200.254 | proxmoxAB (192.168.202.7); WAN de FW01 (.202.84) y FW02 (.202.85), VIP .202.86 y la .202.87 de reserva |
| Clientes | 50 | 192.168.50.0/24 | 192.168.50.1 (VIP CARP) | Equipos de usuario para las pruebas del Anexo I |
| SYNC (enlace de alta disponibilidad) | 99 | 192.168.99.0/24 | — (sin gateway) | FW01 (.1) y FW02 (.2): solo pfsync y XMLRPC |

Los puestos de trabajo van en la VLAN 50 (192.168.50.0/24). La necesitábamos por dos motivos: para que el DHCP tuviera equipos a los que dar dirección y para poder hacer las pruebas 9 a 11 del Anexo I, que piden iniciar sesión desde un cliente, lo cuál ya funciona. La puerta de enlace es la VIP .50.1 de los firewalls y el ámbito está creado en DHCP01 y DHCP02. El relay de OPNsense les pasa las peticiones a los dos, siempre desde el firewall que esté como MASTER. Lo probamos con una VM cliente (la 120), que recibió la 192.168.50.20 y salió a internet a través de los firewalls. También unimos un cliente Windows al dominio sin problemas.

### 6.2 Plan de direccionamiento

Una tabla y una figura por red: qué IP tiene cada máquina y qué rangos quedan libres para crecer. La tabla de [la 6.1](#61-redes) es el resumen; aquí está el detalle.

#### 6.2.1 VLAN 40 · Servidores (192.168.40.0/24)

| Rango / IP | Uso |
| --- | --- |
| .1 | Gateway: VIP CARP de FW01 y FW02 (desde el 19/11; antes, Proxmox) |
| .2 / .3 | FW01 / FW02 (IP real de cada firewall) |
| .4 | Proxmox (vmbr1.40) solo para gestión, desde el 19/11 |
| .5 | Ansible |
| .10 / .11 | DC01 / DC02 |
| .12 / .13 | DHCP01 / DHCP02 |
| .20 | CMK |
| .30 / .31 | FILES01 / FILES02 |
| .40 / .41 | DB01 / DB02 |
| .50 | BACKUP |

Libres y reservadas para crecer dentro de cada bloque: de la .6 a la .9, de la .14 a la .19, de la .21 a la .29, de la .32 a la .39, de la .42 a la .49 y de la .51 a la .254. Poner la VIP en la .1 permitió hacer el corte sin tocar ninguna VM, porque todas ya tenían la .1 como puerta de enlace.

![Plan de direccionamiento de la VLAN 40 por bloques de función, con las IPs usadas y las libres](../diagramas/direccionamiento-vlan40-fase1.png)

*Figura 6.2.1.* Plan de direccionamiento de la VLAN 40: una decena por función (red y gestión, identidad y DHCP, monitorización, ficheros, bases de datos y copias), con las IPs en uso y las libres de cada bloque. El original editable en diagrams.net está en [`docs/diagramas/direccionamiento-vlan40-fase1.drawio`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/diagramas/direccionamiento-vlan40-fase1.drawio).

---

#### 6.2.2 VLAN 50 · Clientes (192.168.50.0/24)

| Rango / IP | Uso |
| --- | --- |
| .1 | Gateway: VIP CARP de FW01 y FW02 |
| .2 / .3 | FW01 / FW02 (IP real de cada firewall) |
| .4 a .19 | IPs fijas para equipos que las necesiten (sin uso todavía) |
| .20 a .250 | Ámbito DHCP: concesión de 8 días, servido por DHCP01 y DHCP02 en failover |
| .251 a .254 | Sin asignar |

El ámbito tiene 231 direcciones: cubre a los 89 empleados y deja margen para crecer. El broadcast de DHCP no pasa de la VLAN 50 a los servidores DHCP de la VLAN 40, así que los firewalls llevan un agente de retransmisión (relay) DHCP hacia DHCP01 y DHCP02.

![Plan de direccionamiento de la VLAN 50 con los firewalls, las IPs fijas, el ámbito DHCP y las IPs sin asignar](../diagramas/direccionamiento-vlan50-fase1.png)

*Figura 6.2.2.* Plan de direccionamiento de la VLAN 50: firewalls, IPs fijas, ámbito DHCP y el relay. El original editable en diagrams.net está en [`docs/diagramas/direccionamiento-vlan50-fase1.drawio`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/diagramas/direccionamiento-vlan50-fase1.drawio).

---

#### 6.2.3 VLAN 100 · DMZ (192.168.100.0/24)

| Rango / IP | Uso |
| --- | --- |
| .1 | Gateway: VIP CARP de FW01 y FW02 |
| .2 / .3 | FW01 / FW02 (IP real de cada firewall) |
| .30 / .31 | WEB01 / WEB02 |

Libres y reservadas para crecer: de la .4 a la .29, de la .32 a la .39 y de la .40 a la .254. Hasta el 19/11 la .1 era Proxmox (`vmbr1.100`); en el corte pasó a ser la VIP de los firewalls, y WEB01 y WEB02 no se tocaron porque ya usaban la .1 como puerta de enlace.

![Plan de direccionamiento de la VLAN 100 con los firewalls y los servidores web WEB01 y WEB02](../diagramas/direccionamiento-vlan100-fase1.png)

*Figura 6.2.3.* Plan de direccionamiento de la VLAN 100 (DMZ): firewalls en la .1 a .3 y servidores web en el bloque .30. El original editable en diagrams.net está en [`docs/diagramas/direccionamiento-vlan100-fase1.drawio`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/diagramas/direccionamiento-vlan100-fase1.drawio).

---

### 6.3 Configuración en Proxmox

Proxmox tiene dos bridges y, desde que montamos los firewalls, ya no hace de router:

- **`vmbr0`, hacia la red del aula.** Está unido a la tarjeta física `nic1` y lleva la IP de Proxmox (192.168.202.7). No se ha tocado nunca, porque si se rompe perdemos el acceso a Proxmox.
- **`vmbr1`, la red interna.** No tiene tarjeta física y es VLAN-aware: por él van todas las VLAN (40, 50, 100 y 99).
- **Qué hace Proxmox en `vmbr1`.** Solo tiene una IP, la 192.168.40.4, en `vmbr1.40`, para gestionarlo desde la VM Ansible. Para llegar a las VLAN 50 y 100 usa dos rutas estáticas que pasan por los firewalls (192.168.40.1). El enrutamiento entre VLAN y la salida a Internet los hacen FW01 y FW02.
- **VLAN 99 (SYNC).** Solo la usan FW01 (.1) y FW02 (.2) para sincronizarse (pfsync y XMLRPC, [apartado 6.4](#64-firewalls-opnsense-en-alta-disponibilidad-1711)). Proxmox no tiene IP en ella.

![bridges de Proxmox, firewalls y VLAN · 2 bridges, 2 firewalls, 4 VLAN](../diagramas/bridges-vlan-fase1.png)

*Figura 6.3.1.* Bridges de Proxmox, firewalls y VLAN: la red del aula entra por `vmbr0`, pasa por FW01 y FW02 y llega a `vmbr1`, que reparte el tráfico a las VLAN 40, 50, 99 y 100. El original editable en diagrams.net está en docs/diagramas/bridges-vlan-fase1.drawio.

**Qué es el fichero **`/etc/network/interfaces`** y por qué importa.**&#32;

Es el fichero de configuración de red de Linux. En Proxmox define cómo se conecta el servidor físico, proxmoxAB, a las redes: los bridges (switches virtuales dentro del servidor), la tarjeta de red física que usa cada uno y las IP del propio Proxmox. Importa porque de él depende que podamos entrar a Proxmox por SSH y que las máquinas virtuales, que se conectan a esos bridges, tengan red: un error aquí puede dejarnos sin acceso al servidor. Debajo está su contenido tal cual está en el servidor; las líneas que empiezan por `#` son comentarios que no cambian nada.

**Qué hay que mirar en este fichero.** **Lo importante es la ausencia**: el `/etc/network/interfaces` actual no contiene `ip_forward` (permite reenviar paquetes entre redes) ni reglas MASQUERADE (el NAT, que hacía salir a las VLAN con la IP de Proxmox). Son lo que convierte a un Linux en router. Es lo esperado: ahora enrutan los firewalls FW01 y FW02, no Proxmox. El kernel también lo tiene desactivado: lo confirma, con el valor 0, el comando sysctl net.ipv4.ip\_forward.

```
# network interface settings; autogenerated
# Please do NOT modify this file directly, unless you know what
# you're doing.
#
# If you want to manage parts of the network configuration manually,
# please utilize the 'source' or 'source-directory' directives to do
# so.
# PVE will preserve these directives, but will NOT read its network
# configuration from sourced files, so do not attempt to move any of
# the PVE managed interfaces into external files!

auto lo
iface lo inet loopback

iface nic1 inet manual

iface nic0 inet manual

iface nic2 inet manual

iface nic3 inet manual

auto vmbr0
iface vmbr0 inet static
        address 192.168.202.7/22
        gateway 192.168.200.254
        bridge-ports nic1
        bridge-stp off
        bridge-fd 0

auto vmbr1
iface vmbr1 inet manual
    bridge-ports none
    bridge-stp off
    bridge-fd 0
    bridge-vlan-aware yes
    bridge-vids 2-4094

auto vmbr1.40
iface vmbr1.40 inet static
    address 192.168.40.4/24
    # Desde 19/11/2026 la puerta de enlace de las VLAN es la VIP CARP de los firewalls (.1)
    post-up ip route replace 192.168.50.0/24 via 192.168.40.1
    post-up ip route replace 192.168.100.0/24 via 192.168.40.1

source /etc/network/interfaces.d/*
```

**Cómo leer el fichero, bloque a bloque:**

- `lo`: la interfaz de loopback, con la que el servidor se habla a sí mismo.
- `nic0`, `nic1`, `nic2` y `nic3`: las tarjetas de red físicas. Están declaradas sin IP (`manual`); en este fichero solo se usa `nic1`, dentro de `vmbr0`.
- `vmbr0`: el bridge unido a la tarjeta `nic1` (`bridge-ports nic1`). Tiene la IP de Proxmox en la red del aula (`192.168.202.7/22`) y su puerta de enlace, el equipo por el que sale el tráfico hacia otras redes (`gateway 192.168.200.254`).
- `vmbr1`: el bridge sin tarjeta física (`bridge-ports none`), así que solo conecta máquinas virtuales entre sí. Es VLAN-aware (`bridge-vlan-aware yes`) y admite las VLAN de la 2 a la 4094 (`bridge-vids 2-4094`).
- `vmbr1.40`: la IP de Proxmox dentro de la VLAN 40 (`192.168.40.4/24`), que sirve para gestionarlo desde la VM Ansible. Las dos líneas `post-up ip route replace` (`post-up` = se ejecutan al activar la interfaz) le dicen que, para llegar a las VLAN 50 y 100, vaya por `192.168.40.1`, la IP compartida de los firewalls.
- `source /etc/network/interfaces.d/*`: carga también los ficheros de esa carpeta, si los hubiera.

**Por qué son necesarias las rutas estáticas.** La ruta por defecto de Proxmox sale por `vmbr0` hacia 192.168.200.254. Sin estas dos rutas, Proxmox enviaría a la red del aula el tráfico hacia la VLAN 50 y la DMZ, y las respuestas a quien le hable desde esas redes: la ida y la vuelta irían por caminos distintos (enrutamiento asimétrico) y las conexiones fallarían. Con ellas, todo pasa por los firewalls.

#### 6.3.1 Corte de red: de Proxmox a los firewalls (19/11)

**Cómo estaba la red antes del 19/11.** Hasta el corte, Proxmox hacía de router: era la puerta de enlace (.1) de la VLAN 40 y de la DMZ, y les daba salida a Internet con NAT. Este era el trozo de `vmbr1` de su `/etc/network/interfaces`. Las líneas que empiezan por `#` las hemos añadido para explicar cada parte; en el fichero real no están. Aviso: esta configuración ya no está en uso y no hay que aplicarla. Desde el 19/11, Proxmox no enruta ni hace NAT: la puerta de enlace y la salida a Internet son FW01 y FW02, y lo que se cambió ese día se explica a continuación.

```
# vmbr1: bridge interno
auto vmbr1
iface vmbr1 inet manual
    # sin tarjeta física: este bridge no sale del servidor
    bridge-ports none
    bridge-stp off
    bridge-fd 0
    # VLAN-aware: separa el tráfico por VLAN (se admiten de la 2 a la 4094)
    bridge-vlan-aware yes
    bridge-vids 2-4094

# vmbr1.40: Proxmox dentro de la VLAN 40, como puerta de enlace
auto vmbr1.40
iface vmbr1.40 inet static
    address 192.168.40.1/24
    # activa el reenvío de paquetes: Proxmox pasa tráfico de una red a otra
    post-up echo 1 > /proc/sys/net/ipv4/ip_forward
    # NAT: lo que sale de la VLAN 40 hacia el aula (vmbr0) lleva la IP de Proxmox
    post-up iptables -t nat -A POSTROUTING -s 192.168.40.0/24 -o vmbr0 -j MASQUERADE
    # al apagar la interfaz se borra esa regla
    post-down iptables -t nat -D POSTROUTING -s 192.168.40.0/24 -o vmbr0 -j MASQUERADE

# vmbr1.100: lo mismo para la DMZ
auto vmbr1.100
iface vmbr1.100 inet static
    address 192.168.100.1/24
    post-up iptables -t nat -A POSTROUTING -s 192.168.100.0/24 -o vmbr0 -j MASQUERADE
    post-down iptables -t nat -D POSTROUTING -s 192.168.100.0/24 -o vmbr0 -j MASQUERADE
```

En resumen, el fichero hacía tres cosas:

- **Un switch virtual por VLAN:** `vmbr1` lleva todas las VLAN por dentro del servidor.
- **Proxmox como gateway:** `vmbr1.40` y `vmbr1.100` le dan la .1 de cada red, y `ip_forward` le deja enrutar entre ellas.
- **Salida a Internet:** las reglas `MASQUERADE` cambian la IP de origen por la de Proxmox al salir por `vmbr0`.

Cada VM lleva la etiqueta de su VLAN en la tarjeta de red (`tag=40` o `tag=100`). Si no la lleva, no llega a su gateway, porque `vmbr1.40` y `vmbr1.100` solo atienden tramas etiquetadas con su VLAN.

**Qué cambió con los firewalls.**

1. **17/11, se crean FW01 y FW02.** Cada uno tiene `net0` en `vmbr0` (WAN) y de `net1` a `net4` en `vmbr1`, con las etiquetas 40, 50, 100 y 99. Proxmox sigue siendo el router.
2. **19/11, corte.** La puerta de enlace y el NAT pasan de Proxmox a los firewalls: `vmbr1.40` pasa de la .1 a la .4, se quita la IP de `vmbr1.100` y se borran las reglas `MASQUERADE`.

**Cómo se hizo el corte (19/11).** Antes de tocar nada se prepararon tres ficheros en Proxmox:

- `/root/interfaces.nuevo-firewall`: la configuración nueva, comparada con la actual con `diff`.
- `/root/corte-firewall.sh`: el script que la aplica.
- `/root/volver-red.sh`: el script para volver a la configuración anterior si algo fallaba.

Después, por este orden:

1. **FW01:** se guardaron las VIP de LAN, CLIENTES y DMZ sin aplicarlas, porque habrían chocado con las IP que todavía tenía Proxmox.
2. **Proxmox:** el script pasó `vmbr1.40` a la .4, quitó `vmbr1.100` y las reglas `MASQUERADE`, y añadió las rutas estáticas a 192.168.50.0/24 y 192.168.100.0/24 por la 192.168.40.1.
3. **FW01:** se aplicaron las VIP y se sincronizó con FW02.

Resultado: las VMs internas estuvieron unos segundos sin red y el acceso a Proxmox por `vmbr0` no se tocó.

**Copias de la configuración de red de Proxmox.** Antes de cada cambio grande se guardó una copia de `/etc/network/interfaces`, para poder volver atrás:

| Copia | Fecha | Qué guarda |
| --- | --- | --- |
| `/root/interfaces.bak` | 05/11 | La red original, antes de crear las VLAN |
| `/root/interfaces.pre-firewall` | 17/11 | La red antes de crear los firewalls |
| `/root/interfaces.pre-corte-1911` | 19/11 | La red justo antes del corte |

### 6.4 Firewalls OPNsense en alta disponibilidad (17/11)

FW01 y FW02 dan servicio: HA, VIP CARP y NAT de salida configurados, corte de la red de Proxmox hecho y failover probado sin perder paquetes. Las capturas de la instalación (17/11) están en `docs/img/fase1/17-11/04-firewalls`; las de la HA, el corte de red y el failover (19/11), en `docs/img/fase1/19-11/04-firewalls`. Lo que muestra cada una está en [`docs/img/fase1/README.md`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/README.md), y abajo, en la figura 6.4.16, se ve FW01 como MASTER de la VIP de la WAN, que es el estado normal.

![Firewalls FW01 y FW02: interfaces e IP de cada uno, VIP compartidas y las redes 40, 50 y 100 con sus máquinas](../diagramas/firewalls-ha-fase1.png)

*Figura 6.4.0.* Firewalls FW01 y FW02: la IP de cada interfaz, las VIP que comparten y las tres redes internas que protegen, con sus máquinas. Cómo funcionan CARP, VHID, pfsync y XMLRPC está en la figura 6.0.1. El original editable en diagrams.net está en [`docs/diagramas/firewalls-ha-fase1.drawio`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/diagramas/firewalls-ha-fase1.drawio).

**Cómo leer la figura 6.4.0:**

- **IP de dentro de FW01 y FW02:** son las IP propias de cada firewall, una por interfaz: WAN en la red del aula, LAN en la VLAN 40, CLIENTES en la 50, DMZ en la 100 y SYNC en la 99. FW01 acaba en .2 (o .84 en la WAN) y FW02 en .3 (o .85). Sirven para gestionar cada firewall y para que se hablen entre ellos, pero los equipos de las redes no las usan como puerta de enlace.
- **VIP CARP:** son las puertas de enlace que usan los equipos de cada red (.40.1, .50.1 y .100.1). No son de ningún firewall en concreto: las tiene el que es MASTER y, si cae, pasan al otro sin que los equipos tengan que cambiar nada.
- **NAT de salida (PAT):** cuando un equipo interno sale a Internet, el firewall cambia su IP privada por la VIP de la WAN (192.168.202.86). Como esa VIP también pasa al firewall que queda activo, después de un failover se sigue saliendo con la misma IP.

*Si algún término no te suena, está explicado al principio de la [sección 6](#6-diseño-de-red-vlans-ips-y-diagrama), en la tabla de conceptos y en la [figura 6.0.1](#6-diseño-de-red-vlans-ips-y-diagrama).*

**Por qué dos firewalls con CARP.** CARP comparte una IP virtual (VIP) entre los dos: FW01 es el MASTER y responde en la VIP; si cae, FW02 (BACKUP) la asume en segundos. Los equipos usan siempre la VIP como puerta de enlace, nunca la IP real de un firewall. pfsync copia el estado de las conexiones y XMLRPC copia la configuración de FW01 a FW02. Elegimos el VHID 7 para la WAN porque en el aula ya se usaban el 8 y el 34; en las VLAN internas el VHID es el número de la VLAN.

| Red | Interfaz | FW01 (real) | FW02 (real) | VIP CARP |
| --- | --- | --- | --- | --- |
| WAN (aula, vmbr0) | vtnet0 | 192.168.202.84/22 | 192.168.202.85/22 | 192.168.202.86 |
| LAN servidores (VLAN 40) | vtnet1 | 192.168.40.2 | 192.168.40.3 | 192.168.40.1 |
| CLIENTES (VLAN 50) | vtnet2 | 192.168.50.2 | 192.168.50.3 | 192.168.50.1 |
| DMZ (VLAN 100) | vtnet3 | 192.168.100.2 | 192.168.100.3 | 192.168.100.1 |
| SYNC (VLAN 99) | vtnet4 | 192.168.99.1 | 192.168.99.2 | — (enlace dedicado) |

La puerta de enlace de la WAN es 192.168.200.254 y la 192.168.202.87 queda de reserva. Las VIP se crearon el 19/11 con los VHID 7 (WAN), 40 (LAN), 50 (CLIENTES) y 100 (DMZ). FW01 anuncia con advskew 0 (MASTER) y FW02 con advskew 100 (BACKUP); todas comparten una contraseña CARP guardada fuera del repositorio.

#### **6.4.1 Montaje de los firewalls (17/11), paso a paso**

**1. Proxmox, antes de empezar.** Con `tcpdump` se escucharon los anuncios CARP de la red del aula para elegir un VHID libre: otros equipos ya usaban el 8 (desde 192.168.202.38) y el 34 (desde 192.168.202.35), así que elegimos el 7. Se guardó una copia de la red de Proxmox (`/root/interfaces.pre-firewall`) por si había que volver atrás, y se descargó la ISO de OPNsense 26.7, comprobando con su SHA256 que no estaba dañada.

![tcpdump en proxmoxAB con anuncios VRRP/CARP de los vrid 8 y 34 en la red del aula](../img/fase1/17-11/04-firewalls/01-proxmox-escaneo-vhid-carp-aula.jpg)

*Figura 6.4.1.* tcpdump en proxmoxAB: anuncios CARP con VHID 8 y 34 de otros equipos del aula (tcpdump los muestra como «vrid» porque los lee con el formato de VRRP). Archivo: [`01-proxmox-escaneo-vhid-carp-aula.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/17-11/04-firewalls/01-proxmox-escaneo-vhid-carp-aula.jpg)

---

![Descarga de la ISO de OPNsense 26.7 y comprobación de su SHA256](../img/fase1/17-11/04-firewalls/03-proxmox-iso-opnsense-checksum-ok.png)

*Figura 6.4.2.* Descarga de `OPNsense-26.7-dvd-amd64.iso.bz2` (471 MB) en Proxmox y su SHA256, que coincide con el publicado. Archivo: [`03-proxmox-iso-opnsense-checksum-ok.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/17-11/04-firewalls/03-proxmox-iso-opnsense-checksum-ok.png)

---

**2. Proxmox, crear las VMs.** FW01 (VM 113) y FW02 (VM 114), con 5 tarjetas de red cada una (2 vCPU, 4 GB de RAM, disco de 20 GB, arranque automático y etiqueta firewall; figura 6.4.3). Mientras se instalaba OPNsense, la tarjeta de la WAN estuvo desconectada (`link_down=1`). El motivo es que el modo live de OPNsense pone por defecto la LAN en `vtnet0`, que es la tarjeta conectada a la red del aula, y su servidor DHCP podría haber repartido IPs a los equipos de clase ([P17](#12-problemas-encontrados-y-soluciones)).

![Creación de las VMs 113 (FW01) y 114 (FW02) y qm config de FW01 con sus cinco tarjetas VirtIO](../img/fase1/17-11/04-firewalls/04-proxmox-vms-fw01-fw02-creadas.png)

*Figura 6.4.3.* Creación de las VMs 113 y 114 y qm config de FW01: 2 núcleos, 4 GB, disco de 20 GB, ISO de OPNsense, arranque automático y cinco tarjetas VirtIO. Archivo: [`04-proxmox-vms-fw01-fw02-creadas.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/17-11/04-firewalls/04-proxmox-vms-fw01-fw02-creadas.png)

---

![qm set de las VMs 113 y 114 con la WAN en link_down=1](../img/fase1/17-11/04-firewalls/06-proxmox-link-down-wan-durante-instalacion.png)

*Figura 6.4.4.* `qm set` de las VMs 113 y 114 con la tarjeta de la WAN (`net0`) desconectada (`link_down=1`) mientras se instala OPNsense. Archivo: [`06-proxmox-link-down-wan-durante-instalacion.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/17-11/04-firewalls/06-proxmox-link-down-wan-durante-instalacion.png)

---

![Modo live de OPNsense en FW01 asignando WAN a vtnet1 y LAN a vtnet0](../img/fase1/17-11/04-firewalls/05-fw01-modo-live-lan-en-vtnet0-riesgo-dhcp.jpg)

*Figura 6.4.5.* Modo live de OPNsense en FW01: por defecto asigna la LAN a `vtnet0`, la red del aula ([P17](#12-problemas-encontrados-y-soluciones)). Archivo: [`05-fw01-modo-live-lan-en-vtnet0-riesgo-dhcp.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/17-11/04-firewalls/05-fw01-modo-live-lan-en-vtnet0-riesgo-dhcp.jpg)

---

**3. Consola de cada firewall.** Se instaló OPNsense en el disco (con el sistema de ficheros UFS) y se puso la contraseña de root, que no está en la documentación. Después se indicó qué tarjeta es cada interfaz (WAN, LAN, etc.), se pusieron las IP fijas de la LAN y la WAN y se comprobó con un ping a Internet que los dos ya salían.

Se instaló con UFS y no con ZFS. Qué es cada uno y por qué elegimos UFS está en las decisiones técnicas ([sección 5](#5-diseño-decisiones-tecnológicas), fila «Sistema de ficheros de OPNsense»).

![Ping a 8.8.8.8 desde la consola de FW01 sin pérdidas](../img/fase1/17-11/04-firewalls/14-fw01-ping-internet-ok.jpg)

*Figura 6.4.6.* Opción 7 (*Ping host*) de la consola de FW01 a `8.8.8.8`: 3 paquetes y 0 % perdidos. Archivo: [`14-fw01-ping-internet-ok.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/17-11/04-firewalls/14-fw01-ping-internet-ok.jpg)

---

**4. Proxmox, comprobación.** Ping a los dos firewalls y prueba de que su web responde (código HTTP 200, es decir, la página carga bien).

![Desde Proxmox, ping a los dos firewalls y web con HTTP 200](../img/fase1/17-11/04-firewalls/19-proxmox-ping-y-web-gui-ambos-fw-ok.png)

*Figura 6.4.7.* Desde proxmoxAB, ping a 192.168.40.2 (FW01) y 192.168.40.3 (FW02) y web de los dos con respuesta **HTTP 200**. Archivo: [`19-proxmox-ping-y-web-gui-ambos-fw-ok.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/17-11/04-firewalls/19-proxmox-ping-y-web-gui-ambos-fw-ok.png)

---

**5. Web de cada firewall, por túnel SSH.** La web está en la red interna (192.168.40.x), que no se ve desde el PC del aula, así que se abrió a través de Proxmox:

- Túnel desde el PC del aula: `ssh -L 8441:192.168.40.2:443 -L 8442:192.168.40.3:443 root@192.168.202.7`. FW01 se abre en `https://localhost:8441` y FW02 en `https://localhost:8442`.
- Asistente inicial: hostname `fw01` / `fw02`, dominio `cibernova.local`, zona Europe/Madrid y DNS 8.8.8.8 y 1.1.1.1.
- WAN con IP fija y puerta de enlace 192.168.200.254, sin bloqueo RFC1918, porque la WAN es la red privada del aula.
- Sin DHCP en la LAN, porque lo dan DHCP01 y DHCP02.
- Interfaces CLIENTES, DMZ y SYNC activadas con IP fija. FW02 queda con WAN .202.85, LAN .40.3, CLIENTES .50.3, DMZ .100.3 y SYNC .99.2.

![Asistente web de FW01: WAN estática, puerta de enlace y bloqueo RFC1918 desmarcado](../img/fase1/17-11/04-firewalls/21-fw01-asistente-wan-gateway.png)

*Figura 6.4.8.* Asistente web de FW01, apartado de la WAN: IP fija `192.168.202.84/22`, puerta de enlace `192.168.200.254` y *Block RFC1918 Private Networks* desmarcado. Archivo: [`21-fw01-asistente-wan-gateway.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/17-11/04-firewalls/21-fw01-asistente-wan-gateway.png)

---

![Interfaces: Overview de FW02 con WAN, LAN, CLIENTES, DMZ y SYNC configuradas](../img/fase1/17-11/04-firewalls/26-fw02-interfaces-configuradas.jpg)

*Figura 6.4.9.* Interfaces: Overview de FW02 con las cinco interfaces y su IP real. Archivo: [`26-fw02-interfaces-configuradas.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/17-11/04-firewalls/26-fw02-interfaces-configuradas.jpg)

---

**6. Reglas.** Se crearon dos reglas:

- **TEMPORAL (solo en FW01):** regla flotante (se aplica a varias interfaces a la vez) que permite todo el tráfico desde CLIENTES y DMZ, para no cortar nada mientras se monta la red. Llega a FW02 con la sincronización y en la Fase 3 se cambiará por reglas restrictivas.
- **SYNC (en los dos):** OPNsense bloquea por defecto todo el tráfico que entra por una interfaz nueva, también por SYNC (VLAN 99). Sin esta regla, FW01 y FW02 no podrían intercambiar ni el estado de las conexiones (pfsync) ni la configuración (XMLRPC), y la alta disponibilidad no funcionaría. Se crea a mano en los dos, porque FW02 la necesita antes de la primera sincronización: el resto de reglas le llegan desde FW01 precisamente por esa red. Ahora permite todo el tráfico entre los dos; la mejora prevista es limitarla a pfsync y HTTPS ([sección 16.3](#163-riesgos-y-mejoras-para-las-fases-2-y-3)).

![Firewall: Rules de FW01 con la regla flotante TEMPORAL, las reglas de la LAN y la regla SYNC](../img/fase1/17-11/04-firewalls/23-fw01-reglas-sync-clientes-dmz.jpg)

*Figura 6.4.10.* Firewall: Rules de FW01: regla flotante TEMPORAL, reglas por defecto de la LAN y regla SYNC. Archivo: [`23-fw01-reglas-sync-clientes-dmz.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/17-11/04-firewalls/23-fw01-reglas-sync-clientes-dmz.jpg)

---

![Diagrama de las reglas de los firewalls: LAN, TEMPORAL, SYNC y WAN bloqueada](../diagramas/reglas-firewalls-fase1.png)

*Figura 6.4.11.* Las reglas de los firewalls en la Fase 1: qué tráfico se permite desde cada red (LAN por las reglas por defecto; CLIENTES y DMZ por la regla TEMPORAL), lo que se bloquea desde la red del aula y, abajo, cómo funciona la regla SYNC entre FW01 y FW02. El original editable en diagrams.net está en [`docs/diagramas/reglas-firewalls-fase1.drawio`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/diagramas/reglas-firewalls-fase1.drawio).

---

#### 6.4.2 Alta disponibilidad, NAT, corte de red y pruebas (19/11)

La configuración se hace solo en FW01 y FW02 la recibe por XMLRPC. Para tener abiertas las dos webs a la vez, FW01 se abre en `https://127.0.0.1:8441` y FW02 en `https://localhost:8442` ([P22](#12-problemas-encontrados-y-soluciones)).

Estos son los ajustes de alta disponibilidad que se pusieron en FW01. Con ellos, FW01 copia a FW02 las conexiones abiertas y toda su configuración:

| Ajuste en FW01 (System → High Availability → Settings) | Valor | Para qué sirve |
| --- | --- | --- |
| Synchronize all states via | SYNC (vtnet4) | Por qué interfaz se envía el estado de las conexiones: por la red privada entre los dos firewalls (VLAN 99) |
| Synchronize Peer IP (pfsync) | 192.168.99.2 | A quién se envía ese estado: a FW02. Si FW01 cae, FW02 ya conoce las conexiones abiertas y no se cortan |
| Synchronize Config to (XMLRPC) | 192.168.99.2 | A quién se copia la configuración: a FW02. Así solo hay que configurar FW01 |
| Remote System Username | root (la contraseña no se documenta) | Usuario con el que FW01 entra en FW02 para copiarle la configuración |
| Services to synchronize | Todos | Qué partes de la configuración se copian (reglas, NAT, alias, VIP, etc.). Con «Todos», FW02 queda igual que FW01 |

![High Availability Settings de FW01 con la sincronización hacia 192.168.99.2](../img/fase1/19-11/04-firewalls/28-fw01-ha-ajustes.jpg)

*Figura 6.4.12.* System: High Availability: Settings en FW01: estados por SYNC, pfsync y XMLRPC hacia 192.168.99.2, usuario root y todos los servicios seleccionados. Archivo: [`28-fw01-ha-ajustes.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/19-11/04-firewalls/28-fw01-ha-ajustes.jpg)

Para comprobar que la sincronización funciona, en *System: High Availability: Status* FW01 tiene que poder leer los datos de FW02. Si los muestra, la conexión por XMLRPC está bien. Desde esa misma página se lanza *Synchronize and reconfigure all*, que copia la configuración de FW01 a FW02 (la primera vez no se lanzó bien, [P23](#12-problemas-encontrados-y-soluciones)).

![High Availability Status de FW01 con las versiones de FW02 y la lista de servicios sincronizados](../img/fase1/19-11/04-firewalls/29-fw01-ha-conectado-con-fw02.jpg)

*Figura 6.4.13.* System: High Availability: Status en FW01: arriba, las versiones de FW02 (firmware, base y kernel 26.7), que FW01 consigue leer por XMLRPC; debajo, los servicios que se sincronizan y el botón *Synchronize and reconfigure all*. Archivo: [`29-fw01-ha-conectado-con-fw02.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/19-11/04-firewalls/29-fw01-ha-conectado-con-fw02.jpg)

---

**NAT de salida (PAT).** Firewall → NAT → Source NAT en modo híbrido, con el alias `REDES_INTERNAS` (VLAN 40, 50 y 100) traducido a la VIP `192.168.202.86`. Así, si cae FW01, las conexiones salen por FW02 con la misma IP del aula.

![Source NAT híbrido de FW01 con REDES_INTERNAS traducido a 192.168.202.86](../img/fase1/19-11/04-firewalls/32-fw01-nat-salida-vip.jpg)

*Figura 6.4.14.* Firewall: NAT: Source NAT en modo Hybrid: regla en la WAN que traduce `REDES_INTERNAS` a la VIP 192.168.202.86. Archivo: [`32-fw01-nat-salida-vip.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/19-11/04-firewalls/32-fw01-nat-salida-vip.jpg)

---

**Corte de red.** El 19/11 Proxmox dejó de ser el router: la puerta de enlace (.1) y el NAT pasaron a los firewalls, y Proxmox se quedó solo con la 192.168.40.4 para gestión y dos rutas hacia las VLAN 50 y 100. El paso a paso está en el [apartado 6.3.1](#631-corte-de-red-de-proxmox-a-los-firewalls-1911).

![Rutas de proxmoxAB tras el corte y pings correctos a las VLAN 40 y 100](../img/fase1/19-11/04-firewalls/35-proxmox-tras-corte-rutas-y-pings-ok.jpg)

*Figura 6.4.15.* proxmoxAB tras el corte: rutas a 192.168.50.0/24 y 192.168.100.0/24 por la 192.168.40.1 y ping correcto a .40.1, .40.2, .40.3, Ansible, CMK, WEB01 y DB01. Archivo: [`35-proxmox-tras-corte-rutas-y-pings-ok.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/19-11/04-firewalls/35-proxmox-tras-corte-rutas-y-pings-ok.jpg)

---

| Prueba | Resultado |
| --- | --- |
| Ping desde Proxmox a .40.1, .40.2, .40.3, Ansible, CMK, DB01 y WEB01 (DMZ) | Correcto |
| Internet desde la VM Ansible (8.8.8.8 y google.com) | Correcto, sale por los firewalls |
| Failover: `qm shutdown 113` (FW01) con un ping continuo en marcha | FW02 pasa a MASTER en las cuatro VIP sin perder ningún paquete |
| Failback: `qm start 113` | FW01 recupera el MASTER y FW02 vuelve a BACKUP |

![FW01 como MASTER de la VIP de la WAN 192.168.202.86 con VHID 7](../img/fase1/19-11/04-firewalls/30-fw01-carp-wan-master.jpg)

*Figura 6.4.16.* Virtual IPs: Status en FW01: la VIP de la WAN 192.168.202.86 con VHID 7 en MASTER (freq. 1/0, la prioridad más alta). Es el estado normal de la pareja, con FW01 activo, antes de la prueba de failover. Archivo: [`30-fw01-carp-wan-master.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/19-11/04-firewalls/30-fw01-carp-wan-master.jpg)

---

![FW02 con las cuatro VIP en BACKUP antes del failover](../img/fase1/19-11/04-firewalls/34-fw02-todas-vip-backup.jpg)

*Figura 6.4.17.* Virtual IPs: Status en FW02 antes de la prueba: las cuatro VIP (VHID 7, 40, 50 y 100) en BACKUP. Archivo: [`34-fw02-todas-vip-backup.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/19-11/04-firewalls/34-fw02-todas-vip-backup.jpg)

---

![Ping continuo desde la VM Ansible sin cortes mientras se apaga FW01](../img/fase1/19-11/04-firewalls/37-failover-ping-sin-cortes-fw01-apagado.jpg)

*Figura 6.4.18.* Ping continuo a 8.8.8.8 desde la VM Ansible mientras se apaga FW01: las respuestas siguen sin saltos en `icmp_seq`. Archivo: [`37-failover-ping-sin-cortes-fw01-apagado.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/19-11/04-firewalls/37-failover-ping-sin-cortes-fw01-apagado.jpg)

---

![FW02 con las cuatro VIP en MASTER durante el failover](../img/fase1/19-11/04-firewalls/38-failover-fw02-master.jpg)

*Figura 6.4.19.* Virtual IPs: Status en FW02 durante el failover, con FW01 apagado: sus cuatro VIP pasan de BACKUP a MASTER y FW02 hace de puerta de enlace y de NAT para todas las redes. Archivo: [`38-failover-fw02-master.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/19-11/04-firewalls/38-failover-fw02-master.jpg)

Después se volvió a encender FW01 (`qm start 113`, el *failback*): recuperó las cuatro VIP en MASTER y FW02 volvió a BACKUP, es decir, otra vez el estado de las figuras [6.4.16](#64-firewalls-opnsense-en-alta-disponibilidad-1711) y [6.4.17](#64-firewalls-opnsense-en-alta-disponibilidad-1711). De este momento no hay captura; está apuntado como pendiente en la [sección 16.2](#162-pendientes-al-cierre-de-la-fase-1).

El relay DHCP de la VLAN 50 ya está probado: un cliente de prueba recibió IP y se unió al dominio. **Lo que falta:** en la Fase 3, reglas restrictivas en lugar de la TEMPORAL ([sección 16.2](#162-pendientes-al-cierre-de-la-fase-1)).

## 7. Hipervisor Proxmox: guía de instalación reproducible

**Qué se nos pedía**

Uno de los entregables de la fase es una guía de instalación del hipervisor que se pueda reproducir: alguien que no haya estado con nosotros tendría que poder volver a montar el servidor solo con ella.

**Qué hicimos**

Para que alguien pueda volver a montar proxmoxAB, explicamos abajo cómo lo instalamos, desde el RAID de los discos hasta el primer acceso por web, con el DNS, la red y el almacenamiento. La instalación no está en el Manual de operación, que solo trata el arranque, la parada y la restauración.

1. **Preparar el servidor y el RAID (13/10).** Partimos de un servidor físico Dell con dos procesadores Intel Xeon E5-2620 v2 (modelos pensados para servidores, que entre los dos ofrecen 24 hilos de ejecución) y 128 GB de memoria RAM, de sobra para alojar todas las máquinas virtuales del proyecto. Los discos no los ve el sistema directamente: cuelgan de una controladora (la tarjeta que los agrupa y los gestiona, una PERC H710 Mini) y son 4 discos de 900 GB. Por eso lo primero es decidir cómo se combinan esos 4 discos, y eso se configura en la propia controladora antes de instalar nada.&#32;
   - Al arrancar pulsamos Ctrl+R para entrar en la utilidad de la controladora.
   - Creamos un disco virtual RAID 10 con los 4 discos (unos 1,8 TB útiles), lo inicializamos y salimos.
   - Elegimos RAID 10 por el equilibrio entre rendimiento y tolerancia a fallos; como lo gestiona la controladora, Proxmox ve un único disco.
   - Los intentos del 06/10 y del 08/10 fallaron porque el RAID no estaba bien configurado en la BIOS; con el RAID 10 hecho el 13/10, el 15/10 se instaló sin problemas.
   - Al principio no dábamos con la tecla para entrar y, como el servidor es muy lento, cada reinicio costaba entre 10 y 15 minutos; además, la primera pantalla de configuración a la que llegamos no era la BIOS.
2. **Preparar el USB de instalación.** Descargamos la ISO de Proxmox VE 9.2 (proxmox-ve\_9.2-1.iso) desde proxmox.com/downloads, comprobamos su SHA256 (una huella que confirma que el fichero no está corrupto) y la grabamos en un USB con Rufus.
3. **Arrancar el instalador.** Con el USB puesto pulsamos F11 (Boot Manager, el menú de arranque) y lo elegimos. El servidor arrancó en modo UEFI. En el menú elegimos *Install Proxmox VE (Graphical)*.

4) **Rellenar el asistente del instalador.**
   - Aceptamos la licencia (EULA).
   - Disco de destino: `/dev/sda`, el disco virtual de 1,8 TB de la controladora, con sistema de archivos ext4. Así el instalador crea el grupo LVM `pve` con el thin pool `data`, que es el `local-lvm` de 1,49 TiB. No usamos ZFS porque no debe ir encima de un RAID por hardware.
   - Ubicación: Spain, zona horaria Europe/Madrid y teclado Spanish.
   - Contraseña de root y correo del administrador (la contraseña no se incluye en esta memoria).
   - Red de gestión: interfaz `nic1` (de las cuatro tarjetas del servidor, nic0 a nic3, es la única conectada a la red del aula y las otras tres no se usan; en Proxmox 9 el instalador nombra las tarjetas como nicX), FQDN `proxmoxAB.cev`, IP 192.168.202.7/22 y gateway 192.168.200.254. El instalador solo admite un servidor DNS: pusimos 8.8.8.8, y los otros dos se añadieron después (paso 6).
   - Revisamos el resumen, pulsamos *Install*, quitamos el USB y reiniciamos.

5. **Primer acceso y repositorios (15/10).** Entramos en `https://192.168.202.7:8006` como root . En Nodo → Updates → Repositories desactivamos pve-enterprise y Ceph enterprise, que exigen suscripción, y activamos no-subscription; en la versión 9 son ficheros `.sources` dentro de `/etc/apt/sources.list.d/`. Después ejecutamos `apt update && apt full-upgrade` y reiniciamos si se actualizó el kernel.
6. **DNS.** En Nodo → System → DNS pusimos 8.8.8.8, 1.1.1.1 y 192.168.200.254 (queda reflejado en `/etc/resolv.conf`), porque el DNS del centro no respondía ([P5](#12-problemas-encontrados-y-soluciones)).
7. **Red.** `vmbr0` cuelga de `nic1` hacia la red del aula y no se ha modificado. `vmbr1` es interno, VLAN-aware (2–4094) y sin tarjeta física; desde el 19/11 solo se usa para gestión en `vmbr1.40` = 192.168.40.4, y el enrutamiento lo hacen FW01 y FW02 (detalle en la [sección 6.3](#63-configuración-en-proxmox)).
8. **Almacenamiento y comprobación final.** `local` (`/var/lib/vz`) guarda las ISO, en `/var/lib/vz/template/iso/`; `local-lvm` (LVM-thin `pve/data`) guarda los discos de las VM. Para comprobar la instalación abrimos el acceso web `https://192.168.202.7:8006` y ejecutamos `pveversion` en la consola del nodo; es el comando que muestra la versión de Proxmox instalada, y sirve para confirmar que el nodo tiene la versión que documentamos. Devuelve pve-manager/9.2.2/b9984c6d90a4bd80, con el núcleo 7.0.2-6-pve ([figura 11.8.14](#118-revisión-final-de-los-servicios-0212)).
   - *Captura:* salida de `pveversion` en la verificación del 02/12 ([figura 11.8.14](#118-revisión-final-de-los-servicios-0212)).

ISOs disponibles en Proxmox el 12/11:

![ls -lh de las cuatro ISO en /var/lib/vz/template/iso](../img/fase1/12-11/07-proxmox-isos.png)

*Figura 7.1.* Las cuatro ISO de `/var/lib/vz/template/iso` en proxmoxAB el 12/11: la de idiomas y características (LOF), Ubuntu Server 24.04.4, `virtio-win.iso` y `WS2025_eval.iso`. Archivo: [`07-proxmox-isos.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/12-11/07-proxmox-isos.png)

## 8. Inventario de máquinas y servicios

**Qué se nos pedía**

El enunciado pide un inventario de servicios, usuarios y grupos, para saber en todo momento qué máquinas hay, qué hace cada una y en qué estado está.

**Qué hicimos**

A día de hoy, esto es lo que tenemos montado:

- **Linux:** 6 VMs desplegadas (Ansible, CMK, WEB01, WEB02, DB01 y DB02). WEB y DB tienen el segundo disco montado con LVM.
- **Windows:** 7 VMs con Windows Server 2025, creadas con [proxmox-vms-windows.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/proxmox-vms-windows.yml) (detalle en la [sección 9.5](#95-detalle-del-playbook-proxmox-vms-windowsyml)) y todas en el dominio cibernova.local.
- **Active Directory:** DC01 y DC02 replicando entre sí, con 101 cuentas (89 empleados, 6 de administración y 6 especiales), 28 grupos globales, 62 grupos locales de dominio y la PSO de 15 caracteres.
- **DHCP:** DHCP01 y DHCP02 en failover. Reparten el ámbito de la VLAN 50 a través del relay de los firewalls.
- **Ficheros y copias:** FILES01, FILES02 y BACKUP en el dominio; los dos FILES con DFS-N, DFS-R, permisos y cuotas, y BACKUP como destino de la primera copia de FILES01 .
- **Firewalls:** FW01 y FW02 (OPNsense) en alta disponibilidad.
- **Monitorización:** 16 hosts vigilados desde Checkmk.
- **Plantilla:** ubuntu-2404-tpl (9000), base de las VMs Linux.

Todas las IP de los servidores son fijas: en las Linux se ponen con cloud-init o netplan y en las Windows con SConfig. El único reparto por DHCP es el ámbito de la VLAN 50 (de la .20 a la .250), que es para los clientes: de ahí recibe la suya PC01, el puesto de pruebas.

| ID | Nombre | SO | vCPU | RAM | Discos | VLAN | IP | Función | Estado |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 111 | Ansible | Ubuntu 24.04 (ISO, UEFI) | 2 | 4 GB | 30 GB | 40 | 192.168.40.5 | Nodo de control Ansible + repo Git | Operativa |
| 112 | CMK | Ubuntu 24.04 (plantilla) | 4 | 6 GB | 40 GB | 40 | 192.168.40.20 | Checkmk 2.5.0p18, sitio `cibernova` | Operativa (en el dominio desde el 26/11, en OU=Servidores) |
| 103 | WEB01 | Ubuntu 24.04 (plantilla) | 2 | 2 GB | 30 + 50 GB (el segundo, con LVM vg\_web/lv\_www en /var/www desde el 23/11: [P4](#12-problemas-encontrados-y-soluciones)) | 100 | 192.168.100.30 | Web + SFTP | Nginx y SFTP desplegados con web-01-nginx-sftp.yml; DNS hacia los DC y /var/www montado |
| 105 | WEB02 | Ubuntu 24.04 (plantilla) | 2 | 2 GB | 30 + 50 GB (el segundo, con LVM vg\_web/lv\_www en /var/www desde el 23/11: [P4](#12-problemas-encontrados-y-soluciones)) | 100 | 192.168.100.31 | Web redundante | Nginx y SFTP desplegados con web-01-nginx-sftp.yml; recibe el rsync de WEB01 cada 5 minutos; DNS hacia los DC y /var/www montado |
| 106 | DB01 | Ubuntu 24.04 (plantilla) | 2 | 4 GB | 40 + 60 GB (el segundo, con LVM vg\_db/lv\_mysql en /var/lib/mysql desde el 23/11: [P4](#12-problemas-encontrados-y-soluciones)) | 40 | 192.168.40.40 | MariaDB principal | DNS hacia los DC y /var/lib/mysql montado; MariaDB como principal de la réplica hacia DB02, sin retraso; en el dominio desde el 26/11 (OU=Servidores, realmd + SSSD) |
| 107 | DB02 | Ubuntu 24.04 (plantilla) | 2 | 4 GB | 40 + 60 GB (el segundo, con LVM vg\_db/lv\_mysql en /var/lib/mysql desde el 23/11: [P4](#12-problemas-encontrados-y-soluciones)) | 40 | 192.168.40.41 | Réplica MariaDB | DNS hacia los DC y /var/lib/mysql montado; MariaDB como réplica de DB01, sin retraso; en el dominio desde el 26/11 (OU=Servidores, realmd + SSSD) |
| 100 | DC01 | Windows Server 2025 (evaluación, Experiencia de escritorio) | 2 | 8 GB | 60 GB | 40 | 192.168.40.10 | AD + DNS | Operativa: primer DC del bosque cibernova.local (16/11) con DNS y los roles FSMO; desde el 19/11 replica con DC02; snapshots pre-dc02 y pre-usuarios (24/11); Escritorio remoto activado el 03/12, con NLA, accesible por túnel SSH (P63) |
| 101 | DC02 | Windows Server 2025 (evaluación, Experiencia de escritorio) | 2 | 8 GB | 60 GB | 40 | 192.168.40.11 | AD + DNS redundante | Operativa (19/11): segundo DC con DNS, replicando con DC01 sin errores; snapshots pre-promocion y pre-usuarios (24/11) |
| 102 | DHCP01 | Windows Server 2025 (evaluación, Experiencia de escritorio) | 2 | 4 GB | 40 GB | 40 | 192.168.40.12 | DHCP | Operativa (19/11): en el dominio (OU=Servidores), DHCP autorizado con failover en estado Normal; snapshot pre-dominio |
| 104 | DHCP02 | Windows Server 2025 (evaluación, Experiencia de escritorio) | 2 | 4 GB | 40 GB | 40 | 192.168.40.13 | DHCP failover | Operativa (19/11): en el dominio (OU=Servidores), socio del failover con el ámbito replicado; snapshot pre-dominio |
| 108 | FILES01 | Windows Server 2025 (evaluación, Experiencia de escritorio) | 4 | 8 GB | 60 GB | 40 | 192.168.40.30 fija | Ficheros + DFS | En el dominio desde el 23/11, en OU=Servidores; con el recurso Perfiles$, el espacio de nombres DFS \\\\cibernova.local\\empresa, los permisos NTFS por grupos DL\_ y las cuotas FSRM aplicados el 27/11 (132 carpetas y 99 GB libres en F:); desde el 30/11, con la característica Copias de seguridad de Windows Server |
| 109 | FILES02 | Windows Server 2025 (evaluación, Experiencia de escritorio) | 4 | 8 GB | 60 GB | 40 | 192.168.40.31 fija | Ficheros redundante | En el dominio desde el 23/11, en OU=Servidores; con DFS-R CN-Empresa replicando con FILES01 y las mismas 132 carpetas, permisos y cuotas desde el 27/11 |
| 110 | BACKUP | Windows Server 2025 (evaluación, Experiencia de escritorio) | 2 | 8 GB | 60 GB + 100 GB | 40 | 192.168.40.50 fija | Copias de seguridad | En el dominio desde el 23/11, en OU=Servidores; con un disco F: de 100 GB compartido como \\\\BACKUP\\copias y una primera copia de FILES01 el 30/11, todavía sin programar |
| 113 | FW01 | OPNsense 26.7 (FreeBSD) | 2 | 4 GB | 20 GB | WAN + 40, 50, 100 y 99 | • 192.168.202.84 (WAN, red del aula)<br>• 192.168.40.2 (servidores)<br>• 192.168.50.2 (clientes)<br>• 192.168.100.2 (DMZ)<br>• 192.168.99.1 (SYNC)<br>• VIP compartidas con FW02: .202.86, .40.1, .50.1 y .100.1 | Firewall principal (CARP MASTER) | En servicio (19/11): HA con FW02, MASTER en las cuatro VIP y NAT de salida |
| 114 | FW02 | OPNsense 26.7 (FreeBSD) | 2 | 4 GB | 20 GB | WAN + 40, 50, 100 y 99 | • 192.168.202.85 (WAN)<br>• 192.168.40.3 (servidores)<br>• 192.168.50.3 (clientes)<br>• 192.168.100.3 (DMZ)<br>• 192.168.99.2 (SYNC)<br>• VIP compartidas con FW01: .202.86, .40.1, .50.1 y .100.1 | Firewall secundario (CARP BACKUP) | En servicio (19/11): BACKUP en las cuatro VIP; failover probado |
| 115 | PC01 | Windows 11 Enterprise 25H2 (evaluación, es-es, UEFI con Secure Boot y TPM 2.0) | 2 (1 socket × 2 núcleos) | 8 GB (fija, sin ballooning) | 64 GB (VirtIO SCSI, thin) | 50 | 192.168.50.135 por DHCP (concesión en DHCP01) | Cliente de pruebas del Anexo I | En el dominio como CN-PC01 desde el 27/11 (OU=Puestos); el agente de QEMU no arranca tras la actualización ([P47](#12-problemas-encontrados-y-soluciones)). La cuenta local que quedaba de la instalación está deshabilitada |
| 120 | cliente-prueba | Ubuntu (clon enlazado de la plantilla 9000), sin agente QEMU | 2 (1 socket × 2 núcleos) | 1 GB | 3,5 GB (3584 MB, local-lvm) | 50 | Por DHCP (MAC BC:24:11:3C:7A:1A) | Cliente de pruebas de la red de clientes (relay DHCP) | Se mantiene, normalmente apagada y sin arranque automático. Usada el 23/11 y el 03/12 para probar el relay y la conmutación del DHCP (apartado 11.9) |
| 9000 | ubuntu-2404-tpl | Ubuntu 24.04 cloud image | — | — | — | — | — | Plantilla cloud-init | Plantilla |

**Notas de la tabla:**

- **Usuarios, grupos y permisos:** el diseño del Anexo I está en un documento aparte, [Anexo I — Usuarios, grupos y permisos](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/fase1/anexos/anexo-i-usuarios-grupos-permisos.md).

### 8.1 Redimensionado de RAM y CPU (19/11)

El 19/11 ajustamos los recursos de cada VM a lo que de verdad necesita su servicio. El host tiene 2 Xeon E5-2620 v2 (24 hilos) y 128 GB de RAM. Después del cambio quedan asignados 36 vCPU y 78 GB, unos 1,5 vCPU por hilo, aunque el uso real ronda los 43 GB.

| VM | Antes | Ahora | Motivo |
| --- | --- | --- | --- |
| 102/104 DHCP01-02 | 2 vCPU / 2 GB | 2 vCPU / 4 GB | Windows Server 2025 con escritorio paginaba continuamente con 2 GB |
| 108/109 FILES01-02 | 2 vCPU / 8 GB | 4 vCPU / 8 GB | DFS-R, ABE y SMB tiran más de CPU que de RAM |
| 110 BACKUP | 2 vCPU / 4 GB | 2 vCPU / 8 GB | Caché para copias y restauraciones |
| 106/107 DB01-02 | 4 vCPU / 8 GB | 2 vCPU / 4 GB | MariaDB con pocos datos: estaban sobredimensionadas |
| 112 CMK | 2 vCPU / 4 GB | 4 vCPU / 6 GB | Monitoriza unos 15 hosts y crecerá en la Fase 2 |
| 111 Ansible | 2 vCPU / 2 GB | 2 vCPU / 4 GB | WinRM en paralelo contra todas las Windows |
| 100/101 DC01-02 | 2 vCPU / 8 GB | Sin cambios | Ya tenían 8 GB; no se reinicia el dominio sin necesidad |
| 103/105 WEB01-02 y 113/114 FW01-02 | — | Sin cambios | Van sobrados |

![Núcleos y memoria de cada VM y memoria del host tras el cambio](../img/fase1/19-11/09-redimensionado/01-proxmox-recursos-vms-tras-cambio.png)

*Figura 8.1.1.* Núcleos, memoria y tipo de CPU de cada VM tras el cambio y memoria del host: 125 GB en total y 43 GB usados. Archivo: [`01-proxmox-recursos-vms-tras-cambio.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/19-11/09-redimensionado/01-proxmox-recursos-vms-tras-cambio.png)

## 9. Automatización con Ansible

**Qué se nos pedía**

El enunciado no nos obligaba a usar Ansible, pero sí pedía guardar en el repositorio Git los scripts y playbooks (Ansible, Bash o PowerShell) y dejar registrada y versionada toda configuración relevante. La guía de instalación del hipervisor, además, tenía que ser reproducible.

**Qué hicimos**

Para no montar cada servidor a mano, toda la automatización sale de la VM Ansible (VM 111), con Ansible core 2.16.3. Desde ella creamos las VMs Linux a partir de la [plantilla 9000](#91-plantilla-cloud-init-vm-9000), así que ya nacen con el usuario `alex` y el acceso SSH por clave. También lanzamos desde ella los playbooks contra Linux, Windows y Proxmox. Eso sí, Ansible no instala sistemas: necesita una máquina que ya tenga sistema operativo, red, SSH y su clave autorizada, y eso es justo lo que aporta la plantilla cloud-init. La tabla de la [sección 9.4](#94-playbooks) recoge 13 playbooks; de momento faltan en ella los de web, base de datos y DFS, que ya están en el repositorio.

### 9.1 Plantilla cloud-init (VM 9000)

La plantilla es como un molde. No la arrancamos nunca: la clonamos cada vez que necesitamos un servidor Linux nuevo. Así WEB01, DB01 o CMK salen ya con Ubuntu instalado, con el usuario `alex` y con la clave SSH de Ansible, y nos ahorramos pasar por el instalador en cada uno.

Para hacerla no instalamos Ubuntu desde una ISO. Partimos de la imagen cloud oficial de Ubuntu 24.04, que es un disco con el sistema ya instalado que Canonical prepara para máquinas virtuales. Esa imagen lleva cloud-init, un programa que se ejecuta una sola vez, en el primer arranque de la VM. Proxmox le deja preparados el usuario, la clave SSH, la IP y el DNS elegidos para esa máquina, y cloud-init los aplica por dentro. Así la VM nace ya configurada y accesible, sin tener que entrar a mano.

No hay ningún fichero de esto en GitHub porque no es un script: son comandos `qm` de Proxmox que escribimos a mano en la consola de proxmoxAB. Seguimos los pasos que da la documentación de Proxmox para crear plantillas cloud-init y cambiamos los valores por los nuestros. Fueron estos:

```bash
wget https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img
qm create 9000 --name ubuntu-2404-tpl --memory 2048 --cores 2 \
  --net0 virtio,bridge=vmbr1,firewall=1 --scsihw virtio-scsi-single --ostype l26
qm set 9000 --scsi0 local-lvm:0,import-from=/root/noble-server-cloudimg-amd64.img,iothread=1,discard=on
qm set 9000 --ide2 local-lvm:cloudinit
qm set 9000 --boot order=scsi0
qm set 9000 --serial0 socket --vga serial0
qm set 9000 --ciuser alex --sshkeys /root/ansible.pub
qm set 9000 --nameserver 8.8.8.8
qm template 9000
```

Qué hace cada línea:

| Comando | Qué hace |
| --- | --- |
| `wget …noble-server-cloudimg-amd64.img` | Baja la imagen de Ubuntu 24.04 (*noble*) al servidor. |
| `qm create 9000 …` | Crea la VM 9000, de momento sin disco, con 2 GB de RAM, 2 núcleos y la tarjeta de red en `vmbr1`. |
| `qm set 9000 --scsi0 …import-from=…` | Usa la imagen que hemos bajado como disco de la VM. |
| `qm set 9000 --ide2 local-lvm:cloudinit` | Le añade la unidad de cloud-init, que es por donde Proxmox le pasa la configuración. |
| `qm set 9000 --boot order=scsi0` | Hace que arranque desde ese disco. |
| `qm set 9000 --serial0 socket --vga serial0` | Le pone consola por puerto serie, que es lo que piden las imágenes cloud. |
| `qm set 9000 --ciuser alex --sshkeys /root/ansible.pub` | Crea el usuario `alex` con la clave pública de Ansible, para que Ansible pueda entrar sin contraseña. |
| `qm set 9000 --nameserver 8.8.8.8` | Le pone como DNS 8.8.8.8. Es provisional: cambiarlo a DC01 y DC02 es el problema [P3](#12-problemas-encontrados-y-soluciones). |
| `qm template 9000` | La convierte en plantilla. A partir de aquí ya no se arranca, solo se clona. |

Clonar una VM es hacer una copia de la plantilla 9000 (la VM base, ya preparada) para crear un servidor nuevo. Hay dos tipos: el clon enlazado sigue dependiendo del disco de la plantilla, y el clon completo copia el disco entero. Usamos clones completos para que cada VM sea independiente: si un día cambiamos o borramos la plantilla, los servidores que ya existen siguen igual. Cada VM Linux se crea como clon completo (`qm clone 9000 <id> --full`) y recibe su VLAN e IP con `qm set --net0 … tag=<vlan> --ipconfig0 ip=…,gw=…`.

### 9.2 Proyecto y control de acceso

Para controlarlo todo desde un único sitio, la VM Ansible (192.168.40.5) hace de centro de mando: desde ella se lanzan todos los playbooks contra Linux (por SSH), Windows (por WinRM) y Proxmox. El proyecto vive en `~/cibernova/repo/ansible`, dentro de un clon del repositorio de GitHub. Así, lo que hay en la VM y la carpeta [`ansible/`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/tree/main/ansible) de GitHub son lo mismo, y cada fichero está explicado en su [README](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/README.md).

- **Qué contiene.** [`ansible.cfg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/ansible.cfg) (configuración: dónde está el inventario), [`inventory/inventario.ini`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/inventory/inventario.ini) (máquinas y grupos, ver 9.3), [`playbooks/`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/tree/main/ansible/playbooks) (las «recetas» de tareas) y [`inventory/group_vars/`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/tree/main/ansible/inventory/group_vars) (variables por grupo de máquinas).
- **Cómo entra en las Linux sin contraseña.** Ansible usa un par de claves SSH ed25519. La privada (`~/.ssh/id_ed25519`) se queda en la VM Ansible y nunca sale de ahí (está excluida en el [`.gitignore`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/.gitignore)). La pública se metió en la plantilla 9000, así que cada Linux clonado ya la acepta y el usuario `alex` entra sin contraseña. Desde el 04/12 Ansible entra en los Linux con la cuenta local cnadmin, y alex está bloqueada en los servidores (DT49, apartado 11.10).
- **Variables y secretos.** Los valores comunes (versión de Checkmk, sitio y servidor) están en [`inventory/group_vars/all/vars.yml`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/inventory/group_vars/all/vars.yml). Las contraseñas van en `group_vars/all/vault.yml`, cifrado con Ansible Vault: por eso puede estar en GitHub, porque sin la clave del vault nadie puede leerlo.

Commit del playbook que crea las VMs Windows (12/11):

![Commit feat(proxmox) 06aff21 en la VM Ansible](../img/fase1/12-11/09-git-commit-playbook-proxmox.png)

*Figura 9.2.1.* Commit `feat(proxmox)` `06aff21` en la VM Ansible, con `inventario.ini` y `playbooks/proxmox-vms-windows.yml`. Archivo: [`09-git-commit-playbook-proxmox.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/12-11/09-git-commit-playbook-proxmox.png)

### 9.3 Inventario

El inventario de Ansible es la lista de las máquinas que gestiona, agrupadas para poder lanzar un playbook ([apartado 9.4](#94-playbooks)) contra un grupo entero sin nombrar cada máquina. Estos son nuestros grupos:

| Grupo | Hosts | Para qué |
| --- | --- | --- |
| `control` | localhost | La propia VM de Ansible |
| `web` | cn-web01 (192.168.100.30), cn-web02 (192.168.100.31) | Servidores de la DMZ |
| `db` | cn-db01 (192.168.40.40), cn-db02 (192.168.40.41) | Bases de datos |
| `mon` | cn-cmk (192.168.40.20) | Servidor Checkmk |
| `linux` | web + db + mon | Todo lo Linux, con `ansible_user=cnadmin` (alex hasta el 04/12) |
| `proxmox` | proxmoxab (192.168.40.4 desde el 19/11, antes la .40.1; usuario root) | Configuración de las VMs en el hipervisor |
| `dc` | cn-dc01 (192.168.40.10), cn-dc02 (192.168.40.11) | Controladores de dominio con DNS |
| `dhcp` | cn-dhcp01 (192.168.40.12), cn-dhcp02 (192.168.40.13) | DHCP con failover |
| `files` | cn-files01 (192.168.40.30), cn-files02 (192.168.40.31) | Servidores de ficheros (DFS) |
| `backup` | cn-backup (192.168.40.50) | Copias de seguridad |
| `miembros` | dhcp + files + backup | Servidores que se unen al dominio sin ser DC |
| `windows` | dc + miembros | Las 7 Windows, por WinRM con la cuenta Administrador ([group\_vars/windows.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/inventory/group_vars/windows.yml)) |

**Por qué cambió el inventario el 19/11.** Ese día hicimos el corte de red ([sección 6.3.1](#631-corte-de-red-de-proxmox-a-los-firewalls-1911)): la 192.168.40.1, que hasta entonces era Proxmox, pasó a ser la VIP de los firewalls, y Proxmox se quedó con la 192.168.40.4. Ansible entra en Proxmox por SSH con la IP que pone el inventario, así que tuvimos que cambiarla; si no, habría intentado entrar en un firewall. De paso desactivamos el paso 7 de `cibernova-dominio.yml` (`proxmox-vlan50-relay.yml`), que volvía a crear la .50.1 en Proxmox y chocaba con los firewalls. La [figura 9.3.1](#93-inventario) es la captura de esos dos cambios en la VM Ansible.

![VM Ansible: cibernova-dominio.yml con el relay de Proxmox comentado y conexión a proxmoxAB por la 192.168.40.4](../img/fase1/19-11/04-firewalls/39-ansible-inventario-proxmox-40-4.png)

*Figura 9.3.1.* VM Ansible el 19/11: [`cibernova-dominio.yml`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/cibernova-dominio.yml) con el paso 7 ([`proxmox-vlan50-relay.yml`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/proxmox-vlan50-relay.yml)) comentado como obsoleto, y conexión a proxmoxAB por la 192.168.40.4 (`vmbr1.40` con 192.168.40.4/24). Desde el 19/11 la .40.1 es la VIP de los firewalls, así que con la IP antigua Ansible intentaría entrar por SSH en un firewall. Archivo: [`39-ansible-inventario-proxmox-40-4.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/19-11/04-firewalls/39-ansible-inventario-proxmox-40-4.png)

---

### 9.4 Playbooks

Un playbook es un fichero de texto (en formato YAML, que usa sangrías para ordenar los datos) donde describimos cómo debe quedar una máquina: instalar un paquete, crear un usuario, unir un servidor al dominio. Cada paso es una tarea, y el playbook indica contra qué grupos del inventario (el [apartado 9.3](#93-inventario)) se lanza. La tabla recoge los que tenemos:

| Playbook | Qué hace | Hosts |
| --- | --- | --- |
| [checkmk-servidor.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/checkmk-servidor.yml) | Descarga e instala Checkmk 2.5.0p18 Community, crea el sitio `cibernova` si no existe y lo arranca | `mon` |
| [checkmk-agente.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/checkmk-agente.yml) | Instala el agente desde el servidor Checkmk, da de alta cada host por la API REST (`checkmk.general`), descubre sus servicios y activa los cambios | `linux` |
| [checkmk-02-registro-tls.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/checkmk-02-registro-tls.yml) | Registra el Agent Controller de cada equipo en el sitio de Checkmk para que la salida del agente viaje cifrada con TLS. Si el equipo ya está conectado al sitio, no hace nada (ver 10) | `linux, control, proxmox, windows` |
| [proxmox-vms-windows.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/proxmox-vms-windows.yml) | Recrea las 7 VMs Windows (detalle en [9.5](#95-detalle-del-playbook-proxmox-vms-windowsyml)) | `proxmox` |
| [win-00-comprobaciones.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/win-00-comprobaciones.yml) | Comprueba los Windows sin cambiar nada (WinRM, IP, dominio, 10 GB libres) y hace un snapshot pre-ad de las 7 VMs Windows y una copia de la red de Proxmox | `windows, proxmox` |
| [win-01-base.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/win-01-base.yml) | IP definitiva (si se indica ip\_actual), nombre del equipo, zona horaria y ping permitido | `windows` |
| [ad-01-dc01-bosque.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/ad-01-dc01-bosque.yml) | Crea el bosque cibernova.local en DC01 con DNS, reenviadores, zonas inversas (40, 50, 100), registros A/PTR de las Linux y DC01 como fuente de hora. Ejecutado el 16/11 | `cn-dc01` |
| [ad-02-dc02-replica.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/ad-02-dc02-replica.yml) | Promueve DC02 como segundo DC con DNS, cruza el DNS entre los dos DC y espera a que replique sin errores | `cn-dc02, dc` |
| [ad-03-estructura.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/ad-03-estructura.yml) | Prepara Active Directory para el Anexo I, en tres pasos.&#32; 1) Crea las carpetas (OU) del dominio, con una por departamento dentro de Usuarios; la lista completa está en [vars/ad\_estructura.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/vars/ad_estructura.yml).&#32; 2) Aplica la directiva de contraseñas del Anexo I: 12 caracteres, caducidad a los 90 días y bloqueo tras 5 intentos (los 15 caracteres de Dirección y Sistemas irán en una PSO).&#32; 3) Con redircmp los equipos nuevos caen en Equipos\\Puestos y reciben sus GPO. Los usuarios los creará el script del CSV. | `cn-dc01` |
| [ad-04-unir-servidores.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/ad-04-unir-servidores.yml) | Ejecutado solo en DHCP01 y DHCP02. Mete en el dominio los Windows que no son DC, en tres pasos.&#32; 1) DNS a DC01 y DC02, para que encuentren el dominio.&#32; 2) Los une al dominio en la OU Servidores, para aplicarles sus GPO (cada uno se reinicia).&#32; 3) Comprueba el canal seguro con el dominio. FILES01, FILES02 y BACKUP no se unieron con este playbook: ese día estaban apagadas, y el 23/11 se unieron con unión offline (djoin). | `miembros` |
| [ad-05-usuarios.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/ad-05-usuarios.yml) | Da de alta los usuarios, los grupos G\_ y DL\_, las cuentas especiales y la PSO a partir del CSV del Anexo I. Copia el script alta-usuarios.ps1 a DC01 y lo ejecuta allí; admite una simulación sin cambios (ver 11.4) | `cn-dc01` |
| [files-01-dfs.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/files-01-dfs.yml) | Prepara FILES01 y FILES02: disco de datos F:, roles de ficheros, estructura \\\\cibernova.local\\empresa, permisos NTFS por grupos DL\_, DFS con ABE, replicación DFS-R, cuotas y auditoría (ver 11.5) | `proxmox, files, cn-files01` |
| [ad-06-gpo.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/ad-06-gpo.yml) | Crea el recurso Perfiles$ en FILES01 (perfiles móviles y perfil obligatorio de recepcion.bcn) y las GPO CN-U-Unidades, CN-U-Redireccion y CN-C-Puestos | `cn-files01, cn-dc01` |
| [dhcp-01-failover.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/dhcp-01-failover.yml) | Hace dos cosas.&#32;<br>1. En DHCP01 y DHCP02 instala el rol y lo autoriza en AD (sin eso no reparten IPs).<br>2. Desde DHCP01 crea el ámbito de la VLAN 50 (.50.20 a .50.250) y el failover 50/50 con DHCP02: si uno cae, el otro sigue. | `dhcp, cn-dhcp01` |
| [proxmox-vlan50-relay.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/proxmox-vlan50-relay.yml) | Creaba la VLAN 50 en Proxmox y reenviaba las peticiones DHCP de los clientes a DHCP01 y DHCP02. Ya no se usa: el 19/11 se desactivó en [cibernova-dominio.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/cibernova-dominio.yml), porque la .50.1 ahora es de los firewalls. El reenvío lo hará OPNsense. | `proxmox` |
| [ad-99-verificar.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/ad-99-verificar.yml) | Solo comprueba, no cambia nada: que el dominio, los DC, el DNS y el DHCP funcionan (dcdiag, repadmin, roles FSMO y ámbitos). | `dc, dhcp` |
| [linux-01-dominio.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/linux-01-dominio.yml) | Une al dominio cibernova.local los servidores Linux de la VLAN 40 con realmd y SSSD (WEB01 y WEB02 quedan fuera por estar en la DMZ); solo G\_Adm\_Sistemas puede iniciar sesión, con sudo | `db, mon` |
| [db-01-mariadb-replica.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/db-01-mariadb-replica.yml) | Instala MariaDB en DB01 (principal) y DB02 (réplica) con replicación por GTID, la base de datos cibernova, el usuario de la web y el de replicación | `db` |
| [web-01-nginx-sftp.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/web-01-nginx-sftp.yml) | Monta Nginx en WEB01 y WEB02 (DMZ), el usuario deploy solo por SFTP y enjaulado, y la sincronización de WEB01 a WEB02 con rsync cada 5 minutos | `web` |
| [cibernova-dominio.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/cibernova-dominio.yml) | Lanza en orden win-00, win-01, ad-01 a ad-04, dhcp-01 y ad-99 con un solo comando, para montar la base del dominio de una vez (usuarios, ficheros, GPO y servicios Linux se lanzan aparte) (tarda unos 30-40 minutos). | `Todos` |

Los playbooks se pueden lanzar varias veces sin estropear nada, porque son idempotentes: en una segunda ejecución las tareas salen en `ok` o `skipping`, no en `changed`.

Para que un playbook largo no se quede a medias si se reconecta la consola web de Proxmox, desde el 19/11 los lanzamos dentro de `tmux` (un programa que mantiene la sesión abierta aunque se corte la conexión) en la VM Ansible ([P26](#12-problemas-encontrados-y-soluciones)). Los logs se guardan en la propia VM Ansible, en `~/cibernova/ansible/logs/`que no están subidos a GitHub.

### 9.5 Detalle del playbook proxmox-vms-windows.yml

*Las capturas de este apartado son del 12/11, cuando se creó el playbook. El 19/11 solo cambiaron los valores de CPU y RAM de la lista de VMs ([sección 8.1](#81-redimensionado-de-ram-y-cpu-1911)), donde están los enlaces a las dos versiones; lo que hace el playbook no cambió.*

![09-proxmox-playbook-codigo.png](../img/fase1/12-11/09-proxmox-playbook-codigo.png)

*Figura 9.5.1.* Código del playbook en su versión del 12/11. Arriba, en `vars`, la lista de las 7 VMs con su CPU, RAM y disco (todavía con los valores antiguos y el nombre DHCP); debajo, las primeras tareas: comprobar las ISO, parar si falta alguna, ver qué VMs existen y preparar la carpeta `/root/qm-antes`. Archivo: [`09-proxmox-playbook-codigo.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/12-11/09-proxmox-playbook-codigo.png)

Para no crear a mano siete VMs Windows iguales, el playbook [`proxmox-vms-windows.yml`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/proxmox-vms-windows.yml) se lanza desde la VM Ansible contra Proxmox y las crea todas de una vez, con la misma configuración. Funciona así:

1. Al principio, en `vars`, están los datos comunes: almacenamiento `local-lvm`, bridge `vmbr1` con la VLAN 40, las dos ISO (Windows Server 2025 y drivers VirtIO) y la lista de VMs con su ID, nombre, CPU, RAM y disco.
2. Comprueba que las dos ISO están descargadas. Si falta alguna, se para antes de borrar nada.
3. Mira qué VMs existen ya (`qm config`) y guarda su configuración en `/root/qm-antes` como copia de seguridad.
4. Borra las VMs vacías y las vuelve a crear con disco y red VirtIO, VLAN 40, el disco primero en el arranque y las dos ISO montadas.
5. Les pone la etiqueta `ws2025`. En la siguiente ejecución, las VMs con esa etiqueta no se tocan: por eso es idempotente.

Primera y segunda ejecución. La segunda no cambia nada, lo que demuestra la idempotencia:

![Lanzamiento de proxmox-vms-windows.yml con --ask-vault-pass](../img/fase1/12-11/09-proxmox-playbook-inicio.png)

*Figura 9.5.2.* Lanzamiento del playbook desde la VM Ansible con `--ask-vault-pass` (pide la contraseña del vault porque `vault.yml` se carga para todos los hosts).

---

![09-proxmox-playbook-recap2-tareas.png](../img/fase1/12-11/09-proxmox-playbook-idempotencia.png)

*Figura 9.5.3.* Segunda ejecución: las tareas de borrar y crear salen en `skipping` para las 7 VMs porque ya tienen la etiqueta `ws2025`, así que no cambia nada. Es la prueba de que el playbook es idempotente. Al final, `qm list` muestra las VMs Windows paradas y listas para instalar. Archivo: [`09-proxmox-playbook-idempotencia.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/12-11/09-proxmox-playbook-idempotencia.png)

---

## 10. Monitorización con Checkmk

**Qué se nos pedía**

El enunciado no pide montar monitorización en la Fase 1, pero Dirección se quejaba precisamente de no tener ninguna. Además, el Anexo de necesidades de IA de esta fase nos pide identificar qué métricas genera la infraestructura, para usarlas en la Fase 2.

**Qué hicimos**

Como la Fase 2 va a necesitar métricas reales de la infraestructura, adelantamos la monitorización: Checkmk 2.5.0p18 Community está instalado en CMK (192.168.40.20) con el sitio `cibernova`, y vigila 16 equipos. El porqué, con más detalle, está en [Por qué adelantamos Checkmk (D5)](#por-qué-adelantamos-checkmk-d5); aquí contamos cómo está montado. Desde el 02/12, los agentes envían los datos cifrados con TLS (estado al cierre, más abajo).

- **Acceso web:** por túnel SSH a través de Proxmox, porque el PC del aula no llega a la VLAN 40. Con el túnel abierto, la web está en http://localhost:8080/cibernova/. Si el ssh del PC del aula se niega a leer su fichero config por los permisos, se lanza con -F NUL (P57).
- **Alta de hosts:** es automática, así que cualquier VM Linux que se añada al inventario queda monitorizada con solo relanzar [`checkmk-agente.yml`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/checkmk-agente.yml), sin tocar la web. Lo determina la [línea 2 del playbook](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/checkmk-agente.yml#L2) (`hosts: linux`): se aplica a todas las VMs del grupo `linux` del inventario ([líneas 15 a 18 de inventario.ini](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/inventory/inventario.ini#L15-L18)), y la tarea de la [línea 25](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/checkmk-agente.yml#L25) las da de alta en Checkmk.
- **Cuenta de la API:** `automation`, creada a mano porque en esta versión no existe por defecto ([P8](#12-problemas-encontrados-y-soluciones)); su secreto está en Ansible Vault.
- **Qué se monitoriza:** CPU, RAM, disco y servicios descubiertos automáticamente.&#32;
- **Alertas:** de momento no hay ninguna configurada; serán la base de la Fase 2.

**Estado al cierre de la Fase 1 (02/12). Revisión final de Checkmk: sobre todo la hora de los equipos (NTP) y el cifrado TLS de los agentes.**&#32;

Checkmk marca cada equipo como activo (UP) o caído, y cada servicio que vigila con un estado: OK (todo bien), WARN (aviso: funciona, pero conviene mirarlo), CRIT (crítico: algo falla o está fuera de lo normal) o UNKNOWN (no ha podido comprobarlo). Al cierre, los 16 equipos están en UP (activos), con 463 servicios en OK, 3 en WARN, 0 en CRIT y 0 en UNKNOWN. Los tres avisos son conocidos y se explican más abajo, en «Comprobación final desde la web».

- **Agentes con TLS. Cada equipo lleva un pequeño programa, el agente de Checkmk, que cuenta al servidor cómo está la máquina. Esa información puede viajar en claro o cifrada con TLS (el mismo cifrado de las páginas HTTPS), y debe ir cifrada para que nadie que mire el tráfico de la red pueda leerla.** Hasta el 02/12, el servicio Check\_MK Agent de los 16 equipos salía en WARN (*TLS is not activated on monitored host*): al agente le faltaba registrarse en el sitio de Checkmk (con el componente llamado Agent Controller) y, sin ese registro, la información viajaba sin cifrar. El playbook nuevo checkmk-02-registro-tls.yml lo registra con cmk-agent-ctl register, usando el usuario automation y el secreto del vault. Cubre las Linux, la VM Ansible, el nodo Proxmox y los 7 Windows, y es idempotente (se puede repetir sin riesgo): si el equipo ya está conectado al sitio, no hace nada. La primera ejecución registró 13 equipos; la segunda, con el nodo Proxmox añadido, solo cambió proxmoxab.
- **Servicios nuevos** que Checkmk encontró en BACKUP, FILES01, FILES02 y proxmoxab y que ahora vigila (el «descubrimiento de servicios» es la búsqueda automática de lo que hay que vigilar en cada equipo).
- **Mensajes antiguos de los registros** marcados como vistos («acusados», en Checkmk) para que dejen de dar aviso: los fallos de inicio de sesión de las pruebas del Anexo I, el aviso de DFS-R del 24/11 y el error de PowerShell del 01/12. Antes se guardó una copia en \~/tmp/logwatch-acuse-0212 del sitio.
- **Hora de los Windows miembros:** los equipos del dominio deben llevar la misma hora que los controladores, porque el inicio de sesión depende de ello. BACKUP y DC02 salían en CRIT porque su hora se desviaba entre 0,5 y 0,6 segundos. Se resincronizaron con w32tm /resync /force y todos quedaron sincronizados con DC01 o DC02.

**Reglas añadidas el 02/12:**

| Carpeta | Conjunto de reglas | Valor | Motivo |
| --- | --- | --- | --- |
| vm/windows | Windows time service (w32time\_status) | Estrato (la distancia a la fuente de hora de referencia): aviso (WARN) en 7 y crítico (CRIT) en 8 | FILES02 salía en CRIT porque Checkmk da por crítico, por defecto, el estrato 5, y en nuestro dominio es un valor normal. La regla de estrato que ya existía era de otro conjunto (ntp\_time) y no se aplicaba a este servicio, así que ajustamos los umbrales con la regla de la figura 10.12. La jerarquía del dominio es DC01 estrato 3, DC02 estrato 4 y miembros 4-5 |
| vm/linux | Systemd Timesyncd Time (timesyncd\_time) | Jitter (cuánto varía la hora de una consulta a otra): aviso (WARN) a partir de 500 ms y crítico (CRIT) a partir de 1 s | El jitter contra los DC ronda los 220-240 ms y el aviso por defecto salta a 200 ms |

**El CRIT de DotNet Memory Management en DC01, ya resuelto.** .NET es la plataforma sobre la que funcionan muchas herramientas de Windows, y Checkmk mide qué parte del tiempo dedican a limpiar memoria (lo que aparece como GC). La instancia *Global* marcaba un 15,94 % de tiempo en GC, siempre el mismo valor. Lo comprobamos sin tocar nada, solo mirando por WinRM (la conexión remota que usa Ansible con Windows): los únicos procesos .NET de DC01 eran los PowerShell de la propia sesión de WinRM y Microsoft.ActiveDirectory.WebServices (ADWS, 66 MB), que es el único permanente. Concluimos que ese valor lo dejan los PowerShell de corta duración (las ejecuciones de Ansible y de los scripts) y que no se actualiza al terminar, así que no es un problema del servidor. Lo marcamos como visto en Checkmk, anotando el motivo, y sin cambiar umbrales: si vuelve a subir, volverá a avisar. Unas horas después volvió solo a OK, con el tiempo en GC por debajo del 0,01 %, lo que confirma que era un valor residual.

Las capturas están en docs/img/fase1/02-12/10-checkmk y se ven al final de esta sección: registro TLS ([figuras 10.1](#10-monitorización-con-checkmk) y [10.2](#10-monitorización-con-checkmk)), estado tras el registro ([10.3](#10-monitorización-con-checkmk)), resincronización de la hora ([10.4](#10-monitorización-con-checkmk)), estado a mitad de la sesión ([10.5](#10-monitorización-con-checkmk)), procesos .NET de DC01 ([10.6](#10-monitorización-con-checkmk) y [10.7](#10-monitorización-con-checkmk)) y la revisión desde la web ([10.8](#10-monitorización-con-checkmk) a [10.14](#10-monitorización-con-checkmk)).

**Comprobación final desde la web.** Al terminar la sesión entramos en la web de Checkmk desde el PC del aula, con el túnel `ssh -F NUL -L 8080:192.168.40.20:80 root@192.168.202.7` (el -F NUL se explica en P57). Esto es lo que vimos:

- **Equipos y servicios.** Los 16 equipos en UP y 466 servicios. En ese momento solo había un aviso, el de la hora de DC01 (figuras [10.8](#10-monitorización-con-checkmk) a [10.10](#10-monitorización-con-checkmk)).
- **Agentes.** El servicio Check\_MK Agent está en OK en los 14 equipos que llevan agente, todos con la versión 2.5.0p18. FW01 y FW02 se vigilan sin agente, con un solo servicio cada uno ([figura 10.11](#10-monitorización-con-checkmk)).
- **Reglas nuevas.** Las dos reglas de hora del 02/12 se ven en sus carpetas: la de Windows Time service status en Windows Server y la de Systemd timesyncd en Linux (figuras [10.12](#10-monitorización-con-checkmk) y [10.13](#10-monitorización-con-checkmk)).
- **.NET de DC01.** Había vuelto solo a OK.

![Figura 10.1](../img/fase1/02-12/10-checkmk/05-checkmk-registro-tls-proxmoxab.png)

*Figura 10.1.* Segunda ejecución de checkmk-02-registro-tls.yml: los equipos ya registrados se saltan y solo cambia proxmoxab, el que faltaba. Archivo: [`05-checkmk-registro-tls-proxmoxab.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/10-checkmk/05-checkmk-registro-tls-proxmoxab.png)

![Figura 10.2](../img/fase1/02-12/10-checkmk/06-playbook-checkmk-02-registro-tls.png)

*Figura 10.2.* El playbook checkmk-02-registro-tls.yml: primero mira el estado del Agent Controller y solo registra el equipo si todavía no está conectado al sitio. El secreto sale del vault y no se muestra en la salida (no\_log). Archivo: [`06-playbook-checkmk-02-registro-tls.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/10-checkmk/06-playbook-checkmk-02-registro-tls.png)

![Figura 10.3](../img/fase1/02-12/10-checkmk/08-checkmk-estado-tls-registrado-16-equipos.png)

*Figura 10.3.* Estado tras el registro: los 16 equipos con TLS. En ese momento aún salían BACKUP y DC02 en CRIT por la hora y el .NET de DC01 en WARN. Archivo: [`08-checkmk-estado-tls-registrado-16-equipos.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/10-checkmk/08-checkmk-estado-tls-registrado-16-equipos.png)

![Figura 10.4](../img/fase1/02-12/10-checkmk/10-windows-resincronizacion-hora-w32tm.png)

*Figura 10.4.* w32tm /resync en los Windows miembros: todos vuelven a tomar la hora de DC01 o DC02. Archivo: [`10-windows-resincronizacion-hora-w32tm.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/10-checkmk/10-windows-resincronizacion-hora-w32tm.png)

![Figura 10.5](../img/fase1/02-12/10-checkmk/11-checkmk-estado-final-y-commits.png)

*Figura 10.5.* Estado a mitad de la sesión (465 servicios en OK y el CRIT de .NET) y los tres commits del día. Archivo: [`11-checkmk-estado-final-y-commits.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/10-checkmk/11-checkmk-estado-final-y-commits.png)

![Figura 10.6](../img/fase1/02-12/10-checkmk/15-dc01-procesos-dotnet.png)

*Figura 10.6.* Procesos .NET de DC01: solo los PowerShell de la sesión de WinRM y ADWS, que es el único permanente. Archivo: [`15-dc01-procesos-dotnet.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/10-checkmk/15-dc01-procesos-dotnet.png)

![Figura 10.7](../img/fase1/02-12/10-checkmk/16-checkmk-dotnet-dc01-reconocido.png)

*Figura 10.7.* El servicio DotNet Memory Management de DC01 marcado como visto en Checkmk, con un valor fijo del 15,94 % (la parte del tiempo que dedicaba a limpiar memoria, que nunca variaba). Archivo: [`16-checkmk-dotnet-dc01-reconocido.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/10-checkmk/16-checkmk-dotnet-dc01-reconocido.png)

![Figura 10.8](../img/fase1/02-12/10-checkmk/24-checkmk-web-dashboard-general.png)

*Figura 10.8.* Web de Checkmk, Dashboard General: 16 equipos en UP, 466 servicios y la nota con las IP y el orden de arranque. Archivo: [`24-checkmk-web-dashboard-general.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/10-checkmk/24-checkmk-web-dashboard-general.png)

![Figura 10.9](../img/fase1/02-12/10-checkmk/25-checkmk-web-main-dashboard.jpg)

*Figura 10.9.* Main dashboard: el único aviso es la hora de DC01. En los eventos se ve que entra y sale del WARN y que el .NET de DC01 volvió a OK. Archivo: [`25-checkmk-web-main-dashboard.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/10-checkmk/25-checkmk-web-main-dashboard.jpg)

![Figura 10.10](../img/fase1/02-12/10-checkmk/26-checkmk-web-todos-los-equipos.jpg)

*Figura 10.10.* Todos los equipos: los 16 en UP, con el aviso de la hora en cn-dc01. Archivo: [`26-checkmk-web-todos-los-equipos.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/10-checkmk/26-checkmk-web-todos-los-equipos.jpg)

![Figura 10.11](../img/fase1/02-12/10-checkmk/27-checkmk-web-check-mk-agent-ok.jpg)

*Figura 10.11.* Check\_MK Agent en OK en los equipos con agente, versión 2.5.0p18. Archivo: [`27-checkmk-web-check-mk-agent-ok.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/10-checkmk/27-checkmk-web-check-mk-agent-ok.jpg)

![Figura 10.12](../img/fase1/02-12/10-checkmk/28-checkmk-web-regla-hora-windows.jpg)

*Figura 10.12.* Regla de Checkmk para el servicio de hora de Windows (Windows Time service status), aplicada a las VMs de la carpeta Windows Server. En la fila 0 se ve el valor Stratum con niveles fijos 7 y 8: aviso (WARN) con estrato 7 y crítico (CRIT) con estrato 8. El estrato es la distancia a la fuente de hora: DC01 tiene 3, DC02 4 y los miembros 4-5. Archivo: [`28-checkmk-web-regla-hora-windows.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/10-checkmk/28-checkmk-web-regla-hora-windows.jpg)

![Figura 10.13](../img/fase1/02-12/10-checkmk/29-checkmk-web-regla-hora-linux.jpg)

*Figura 10.13.* Regla de Systemd timesyncd en la carpeta Linux: jitter WARN 500 ms y CRIT 1 s. Archivo: [`29-checkmk-web-regla-hora-linux.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/10-checkmk/29-checkmk-web-regla-hora-linux.jpg)

![Figura 10.14](../img/fase1/02-12/10-checkmk/30-checkmk-web-problemas-dc01-hora.jpg)

*Figura 10.14.* El único aviso que queda abierto: el servicio de hora (Windows time service) de DC01, en WARN. DC01 ajusta su reloj con un servidor de hora de Internet (1.es.pool.ntp.org) y en ese momento su hora difería -292 ms (casi tres décimas de segundo) de la del servidor. Checkmk avisa cuando la diferencia pasa de 200 ms y marca crítico a partir de 500 ms; en la captura se ven esos límites en el texto del Summary. Archivo: [`30-checkmk-web-problemas-dc01-hora.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/10-checkmk/30-checkmk-web-problemas-dc01-hora.jpg)

## 11. Servicios

**Qué se nos pedía**

El enunciado pedía desplegar, como mínimo, nueve servicios: identidades (DC o LDAP), DNS, DHCP, servidor web, FTP o SFTP, base de datos, servidor de ficheros con DFS, usuarios y grupos con sus permisos, y backups. Además, todos tenían que estar redundados, sin puntos únicos de fallo.

**Qué hicimos**

Ya funcionan Active Directory con DNS (DC01 y DC02), el DHCP con failover y relay en la VLAN 50, los firewalls en alta disponibilidad y el alta de usuarios y grupos. Los backups ya tienen una primera copia restaurada, aunque sin programar; la réplica de la base de datos y DFS, con sus permisos y cuotas, ya funcionan. Además, las 15 pruebas del Anexo I dan el resultado esperado ([apartado 11.7](#117-pruebas-del-anexo-i-0112)). La web se desplegó el 24/11.  En la tabla indicamos, para cada servicio, dónde corre, cómo es redundante y con qué evidencia comprobaremos que funciona.

| Servicio | Máquinas | Redundancia | Evidencia prevista |
| --- | --- | --- | --- |
| Active Directory + DNS | DC01, DC02 | Dos DC replicando | La replicación entre DC01 y DC02 no da errores y las OU (unidades organizativas, las carpetas en que se ordena el dominio) están creadas (figuras [11.3.3](#113-dc02-estructura-de-ad-y-dhcp-con-failover-1911) y [11.3.6](#113-dc02-estructura-de-ad-y-dhcp-con-failover-1911), [sección 11.3](#113-dc02-estructura-de-ad-y-dhcp-con-failover-1911)).&#32; |
| DHCP | DHCP01, DHCP02 | Failover DHCP | El relay de la VLAN 50 funciona: lo probamos con un cliente que recibe IP y se une al dominio ([apartado 6.4](#64-firewalls-opnsense-en-alta-disponibilidad-1711)). El ámbito de la VLAN 50 y el failover 50/50 aparecen en estado Normal ([figura 11.3.8](#113-dc02-estructura-de-ad-y-dhcp-con-failover-1911), [sección 11.3](#113-dc02-estructura-de-ad-y-dhcp-con-failover-1911)) |
| Ficheros + DFS | FILES01, FILES02 | DFS-N + DFS-R | Consola de administración DFS con el espacio \\\\\<dominio>\\empresa y la replicación (el espacio de nombres y el grupo DFS-R CN-Empresa ya están creados ; comprobado el 02/12 desde PowerShell: el recurso empresa está en los dos servidores y DFS-R en estado normal, figura 11.8.21.&#32; |
| Usuarios, grupos y permisos | DC01 + FILES01 | — | Tenemos el log del script de alta (figuras [11.4.2](#114-alta-de-usuarios-grupos-y-permisos-2411) y [11.4.3](#114-alta-de-usuarios-grupos-y-permisos-2411)) y los grupos DL\_ (grupos locales de dominio, [figura 11.4.8](#114-alta-de-usuarios-grupos-y-permisos-2411)); y el Acceso efectivo de cada usuario en las carpetas de las pruebas del Anexo I, que muestra los permisos que le dan sus grupos (figuras [11.7.2](#117-pruebas-del-anexo-i-0112) a [11.7.12](#117-pruebas-del-anexo-i-0112), [apartado 11.7](#117-pruebas-del-anexo-i-0112)) |
| Web | WEB01, WEB02 | Reparto por DNS: dos registros www.cibernova.local (.30 y .31) con TTL de 5 minutos. Sin conmutación automática; keepalived queda como mejora | Comprobado el 02/12: Nginx responde con HTTP 200 en WEB01 y WEB02 y los dos sirven el mismo contenido ([apartado 11.8](#118-revisión-final-de-los-servicios-0212)). Falta la prueba apagando WEB01 |
| SFTP | WEB01 (y WEB02) | SFTP activo en los dos (usuario deploy enjaulado), pero solo se sube a WEB01: el rsync de WEB01 a WEB02 va cada 5 minutos en un solo sentido y con --delete, así que lo que se suba a WEB02 se borra | Comprobado el 02/12: deploy solo puede usar SFTP (shell /usr/sbin/nologin y raíz /var/www/cibernova) y el cron de WEB01 copia a WEB02 cada 5 minutos. Falta la captura de una conexión con FileZilla o sftp |
| Base de datos | DB01, DB02 | Replicación MariaDB | SHOW REPLICA STATUS en DB02 (comprobado el 02/12: DB01 con read\_only=0 y DB02 con read\_only=1, la misma posición GTID 0-1-8, Slave\_IO\_Running y Slave\_SQL\_Running en Yes y 0 s de retraso; [apartado 11.8](#118-revisión-final-de-los-servicios-0212)) |
| Backups | BACKUP | Sin redundancia todavía: disco en el mismo host Proxmox (falta una copia fuera de él) | Tarea de backup completada y una restauración de prueba (hechas el 30/11, [apartado 11.6](#116-copias-de-seguridad-de-files01-en-backup-3011)) |
| Router, firewall y NAT | FW01, FW02 | CARP + pfsync + XMLRPC | Probamos el failover apagando FW01: el ping continuo no perdió ningún paquete ([apartado 6.4](#64-firewalls-opnsense-en-alta-disponibilidad-1711)) |

Para demostrar la redundancia en la demo, apagaremos el nodo principal de cada servicio y enseñaremos que el servicio sigue funcionando, con captura del antes y el después.

### 11.1 Instalación de Windows Server 2025

Todos los servicios de la infraestructura (dominio, DHCP, ficheros y copias) funcionan sobre servidores Windows Server 2025, así que instalarlos bien es lo primero: sin ellos no hay usuarios, permisos ni carpetas compartidas. Aquí se ve cómo quedó cada una de las 7 VMs y los dos obstáculos que da la instalación en Proxmox: que el instalador no vea el disco y que Windows no tenga driver de red, ambos resueltos con los drivers VirtIO.

El 12/11 empezamos a instalar Windows Server 2025 con Experiencia de escritorio. Así están las 7 VMs:

- **DC01:** instalada y preparada el 16/11 ([sección 11.2](#112-preparación-de-dc01-y-creación-del-dominio-1611)).
- **DC02, DHCP01 y DHCP02:** instaladas y preparadas el 19/11 ([sección 11.3](#113-dc02-estructura-de-ad-y-dhcp-con-failover-1911)).
- **FILES01, FILES02 y BACKUP:** instaladas, preparadas el 23/11 con qm guest exec (drivers, IP fija y WinRM) y unidas al dominio con unión offline (djoin).

Para que el instalador vea el disco hay que cargar el driver VirtIO SCSI. El controlador **vioscsi** (*VirtIO SCSI*) es el driver que deja a Windows Server ver los discos virtuales y trabajar con ellos a máxima velocidad en los hipervisores basados en **KVM/QEMU** (como Proxmox VE, OpenStack o Red Hat Virtualization).

Si no está instalado en la máquina virtual o no se carga durante el arranque, **Windows Server no detectará ningún disco duro para instalar el sistema operativo, o bien sufrirá un pantallazo azul (`INACCESSIBLE_BOOT_DEVICE`)** si ya estaba instalado y se cambia el tipo de controladora en el hipervisor.

![11-ad-instalador-vioscsi-driver.png](../img/fase1/12-11/11-ad-instalador-vioscsi.png)

*Figura 11.1.1.* Instalador de Windows Server 2025: «Cargar controlador» desde el CD de VirtIO (`E:\vioscsi\2k25\amd64`), con el driver *Red Hat VirtIO SCSI pass-through controller* encontrado. Sin este paso el instalador no ve ningún disco. Archivo: [`11-ad-instalador-vioscsi.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/12-11/11-ad-instalador-vioscsi.png)

---

![11-ad-instalador-vioscsi.png](../img/fase1/12-11/11-ad-instalador-disco.png)

*Figura 11.1.2.* Con el driver cargado, el instalador ya muestra el disco de 60 GB sin asignar y se puede seguir con la instalación. Archivo: [`11-ad-instalador-disco.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/12-11/11-ad-instalador-disco.png)

---

### 11.2 Preparación de DC01 y creación del dominio (16/11)

#### 1. Drivers VirtIO

VirtIO es el tipo de hardware virtual que usa Proxmox para que las VMs vayan rápido, pero Windows no trae sus drivers. Sin el de red, la VM queda aislada y no se puede configurar ni gestionar con Ansible, por eso es lo primero que se instala.

Después de instalar Windows, SConfig no mostraba ningún adaptador de red ([P12](#12-problemas-encontrados-y-soluciones)): Windows no trae el driver de la tarjeta VirtIO. Se instaló `virtio-win-guest-tools` desde el CD `virtio-win-0.1.302`, que añade los drivers de red, disco, memoria y el resto de dispositivos VirtIO.

![Consola de Proxmox de DC01 con PowerShell abierto como administrador](../img/fase1/16-11/01-dc01-preparacion/01-dc01-powershell-inicial.jpg)

*Figura 11.2.1.* Consola noVNC de DC01 con Windows PowerShell abierto como administrador sobre el Administrador del servidor. Archivo: [`01-dc01-powershell-inicial.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/16-11/01-dc01-preparacion/01-dc01-powershell-inicial.jpg)

---

![Menú de SConfig: grupo de trabajo, nombre provisional y administración remota habilitada](../img/fase1/16-11/01-dc01-preparacion/03-dc01-sconfig-menu-winrm-habilitado.png)

*Figura 11.2.2.* Menú de SConfig: grupo de trabajo WORKGROUP, nombre provisional WIN-HNGB913JVHC y administración remota habilitada. Archivo: [`03-dc01-sconfig-menu-winrm-habilitado.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/16-11/01-dc01-preparacion/03-dc01-sconfig-menu-winrm-habilitado.png)

---

![SConfig sin ningún adaptador de red antes de instalar los drivers VirtIO](../img/fase1/16-11/01-dc01-preparacion/04-dc01-sin-adaptadores-de-red.png)

*Figura 11.2.3.* SConfig → Configuración de red: la lista de adaptadores sale vacía porque Windows aún no tiene el driver VirtIO ([P12](#12-problemas-encontrados-y-soluciones)). Archivo: [`04-dc01-sin-adaptadores-de-red.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/16-11/01-dc01-preparacion/04-dc01-sin-adaptadores-de-red.png)

---

![Explorador de DC01 con las dos unidades de CD](../img/fase1/16-11/01-dc01-preparacion/05-dc01-explorador-unidades-cd.jpg)

*Figura 11.2.4.* Explorador de archivos con las dos unidades de CD: D: (instalador de WS2025) y E: (virtio-win). Archivo: [`05-dc01-explorador-unidades-cd.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/16-11/01-dc01-preparacion/05-dc01-explorador-unidades-cd.jpg)

---

![Contenido del CD virtio-win con el instalador virtio-win-guest-tools](../img/fase1/16-11/01-dc01-preparacion/06-dc01-cd-virtio-guest-tools.jpg)

*Figura 11.2.5.* Contenido de E: (virtio-win-0.1.302): carpetas de drivers y el instalador virtio-win-guest-tools. Archivo: [`06-dc01-cd-virtio-guest-tools.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/16-11/01-dc01-preparacion/06-dc01-cd-virtio-guest-tools.jpg)

---

![Bienvenida del instalador de los drivers VirtIO](../img/fase1/16-11/01-dc01-preparacion/07-dc01-instalador-guest-tools.jpg)

*Figura 11.2.6.* Pantalla de bienvenida del instalador Virtio-win guest tools. Archivo: [`07-dc01-instalador-guest-tools.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/16-11/01-dc01-preparacion/07-dc01-instalador-guest-tools.jpg)

---

![Selección de los drivers VirtIO que se instalan](../img/fase1/16-11/01-dc01-preparacion/08-dc01-componentes-drivers.jpg)

*Figura 11.2.7.* Custom Setup: drivers que se instalan (Balloon, Network, Vioscsi, Vioserial, entre otros). Archivo: [`08-dc01-componentes-drivers.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/16-11/01-dc01-preparacion/08-dc01-componentes-drivers.jpg)

---

![Instalación de los drivers VirtIO en curso](../img/fase1/16-11/01-dc01-preparacion/09-dc01-instalando-drivers.jpg)

*Figura 11.2.8.* Progreso de la instalación de los drivers VirtIO. Archivo: [`09-dc01-instalando-drivers.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/16-11/01-dc01-preparacion/09-dc01-instalando-drivers.jpg)

---

![Drivers VirtIO instalados correctamente](../img/fase1/16-11/01-dc01-preparacion/10-dc01-guest-tools-instaladas.jpg)

*Figura 11.2.9.* Fin del instalador: Installation Successfully. Archivo: [`10-dc01-guest-tools-instaladas.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/16-11/01-dc01-preparacion/10-dc01-guest-tools-instaladas.jpg)

---

#### 2. IP fija con SConfig

SConfig es el menú de texto de Windows Server para la configuración básica (red, nombre y dominio). Un servidor necesita IP fija porque el resto de máquinas lo localizan por su dirección: el DNS, el dominio y Ansible dependen de que no cambie.

Con el driver instalado ya aparece el adaptador *Red Hat VirtIO Ethernet Adapter*, con una IP automática `169.254.80.124` porque en la VLAN 40 no hay DHCP (los servidores llevan IP fija). Se fijó `192.168.40.10/24` con puerta de enlace `192.168.40.1` y, antes de crear el dominio, los DNS `8.8.8.8` y `1.1.1.1`. Se usó SConfig, que solo pide números, porque en la consola noVNC el teclado cambiaba los símbolos ([P13](#12-problemas-encontrados-y-soluciones)).

![Consola noVNC: el teclado cambia el guion y la barra vertical (P13)](../img/fase1/16-11/01-dc01-preparacion/02-dc01-incidencia-teclado-novnc.png)

*Figura 11.2.10.* Problema de teclado en la consola noVNC de Proxmox: al escribir `Get-NetAdapter | Format-Table`, en pantalla sale `get'netadapter ç format'table`. La consola usa otra distribución de teclado y cambia el guion por un apóstrofo y la barra vertical por una ç, así que cualquier comando con símbolos falla. Por eso la IP se puso con SConfig, que solo pide números ([P13](#12-problemas-encontrados-y-soluciones)). Archivo: [`02-dc01-incidencia-teclado-novnc.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/16-11/01-dc01-preparacion/02-dc01-incidencia-teclado-novnc.png)

---

![SConfig detecta el adaptador Red Hat VirtIO Ethernet Adapter](../img/fase1/16-11/01-dc01-preparacion/11-dc01-adaptador-virtio-detectado.png)

*Figura 11.2.11.* SConfig ya muestra el adaptador Red Hat VirtIO Ethernet Adapter, con la IP automática 169.254.80.124. Archivo: [`11-dc01-adaptador-virtio-detectado.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/16-11/01-dc01-preparacion/11-dc01-adaptador-virtio-detectado.png)

---

![Adaptador antes de configurarlo: IP 169.254.80.124, DHCP activado y sin puerta de enlace](../img/fase1/16-11/01-dc01-preparacion/12-dc01-config-adaptador-antes.png)

*Figura 11.2.12.* Adaptador antes de configurarlo: IP 169.254.80.124/16, DHCP habilitado y sin puerta de enlace ni DNS. Archivo: [`12-dc01-config-adaptador-antes.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/16-11/01-dc01-preparacion/12-dc01-config-adaptador-antes.png)

---

![Introducción de la IP 192.168.40.10 y la puerta de enlace 192.168.40.1](../img/fase1/16-11/01-dc01-preparacion/13-dc01-ip-estatica-datos.png)

*Figura 11.2.13.* Introducción de la IP 192.168.40.10, la máscara 255.255.255.0 y la puerta de enlace 192.168.40.1. Archivo: [`13-dc01-ip-estatica-datos.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/16-11/01-dc01-preparacion/13-dc01-ip-estatica-datos.png)

---

![Confirmación de la IP fija y la puerta de enlace](../img/fase1/16-11/01-dc01-preparacion/14-dc01-ip-estatica-aplicada.png)

*Figura 11.2.14.* Confirmación: DHCP deshabilitado y la IP y la puerta de enlace aplicadas. Archivo: [`14-dc01-ip-estatica-aplicada.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/16-11/01-dc01-preparacion/14-dc01-ip-estatica-aplicada.png)

---

![Adaptador con la IP fija 192.168.40.10 y puerta de enlace 192.168.40.1](../img/fase1/16-11/01-dc01-preparacion/15-dc01-adaptador-con-ip-fija.png)

*Figura 11.2.15.* Adaptador después del cambio: 192.168.40.10/24, DHCP False, puerta de enlace 192.168.40.1 y todavía sin DNS. Archivo: [`15-dc01-adaptador-con-ip-fija.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/16-11/01-dc01-preparacion/15-dc01-adaptador-con-ip-fija.png)

---

![DNS 8.8.8.8 y 1.1.1.1 asignados antes de crear el dominio](../img/fase1/16-11/01-dc01-preparacion/16-dc01-dns-asignados.png)

*Figura 11.2.16.* Servidores DNS 8.8.8.8 y 1.1.1.1 asignados antes de crear el dominio. Archivo: [`16-dc01-dns-asignados.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/16-11/01-dc01-preparacion/16-dc01-dns-asignados.png)

---

#### 3. Conectividad y WinRM

Con Windows Server 2025 ya instalado en DC01, antes de seguir hay que comprobar dos cosas: que la VM tiene red, y que Ansible puede conectarse a ella para configurarla (en Windows lo hace por WinRM). Si no, habría que hacer todo el resto a mano en la consola de cada servidor. Se comprobó así: El `ping` a la VM Ansible (192.168.40.5) y a Internet (8.8.8.8) responden, lo que confirma la VLAN 40 y el NAT de Proxmox. Después se activó WinRM (el servicio de administración remota de Windows: Ansible lo usa para conectarse a las Windows como usa SSH con las Linux) con `Enable-PSRemoting` y `Test-WSMan localhost` respondió: desde ese momento Ansible puede gestionar DC01.

![Ping desde DC01 a la VM Ansible y a 8.8.8.8](../img/fase1/16-11/01-dc01-preparacion/17-dc01-ping-ansible-e-internet.png)

*Figura 11.2.17.* Ping a la VM Ansible (192.168.40.5) y a 8.8.8.8 sin pérdidas: la VLAN 40 y el NAT de Proxmox funcionan. Archivo: [`17-dc01-ping-ansible-e-internet.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/16-11/01-dc01-preparacion/17-dc01-ping-ansible-e-internet.png)

---

![Enable-PSRemoting y Test-WSMan correctos en DC01](../img/fase1/16-11/01-dc01-preparacion/18-dc01-winrm-test-wsman-ok.png)

*Figura 11.2.18.* Enable-PSRemoting y Test-WSMan localhost con respuesta correcta: WinRM listo para Ansible. Archivo: [`18-dc01-winrm-test-wsman-ok.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/16-11/01-dc01-preparacion/18-dc01-winrm-test-wsman-ok.png)

---

#### 4. Bosque cibernova.local con Ansible

Un dominio de Active Directory es el directorio central donde viven los usuarios, grupos y equipos de la empresa; el bosque es el conjunto de dominios. Crear cibernova.local en DC01 es el paso que hace posible todo lo demás (unir servidores, dar de alta a los 89 empleados, aplicar permisos), y se hizo con playbooks para que se pueda repetir igual.

Con DC01 ya preparado, desde la VM Ansible se lanzaron tres playbooks solo contra DC01 (`--limit cn-dc01`): `win-00` (comprobaciones), `win-01` (configuración base) y [`ad-01-dc01-bosque.yml`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/ad-01-dc01-bosque.yml), que crea el dominio. Después, [`ad-99-verificar.yml`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/ad-99-verificar.yml) comprobó el resultado: existe el dominio `cibernova.local` (nombre corto `CIBERNOVA`), DC01 era entonces el único controlador y tenía todos los roles principales (FSMO), y no hubo errores (`failed=0`). Quedaron dos avisos de `dcdiag`, en las pruebas DFSREvent ([P14](#12-problemas-encontrados-y-soluciones)) y SystemLog ([P15](#12-problemas-encontrados-y-soluciones)). Tampoco se resolvía todavía el nombre `dc02`, algo normal porque DC02 aún no estaba promovido.

(captura: Shell de Proxmox: el teclado escribe bien, pero el ssh a la VM Ansible da Permission denied)*\
Figura 11.2.19.* Shell de proxmoxAB: los caracteres especiales salen bien, pero el ssh a alex@192.168.40.5 da Permission denied (publickey,password). Archivo: [`00-shell-proxmox-teclado-ok.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/16-11/02-dc01-dominio/00-shell-proxmox-teclado-ok.png)

---

![ad-99-verificar.yml: dominio, roles FSMO y avisos de dcdiag](../img/fase1/16-11/02-dc01-dominio/01-dc01-verificacion-dominio-fsmo-dcdiag.jpg)

*Figura 11.2.20.* Resultado de [ad-99-verificar.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/ad-99-verificar.yml) en DC01: el dominio cibernova.local funciona y DC01 es su controlador. Solo quedan dos avisos de dcdiag ([P14](#12-problemas-encontrados-y-soluciones) y [P15](#12-problemas-encontrados-y-soluciones)). Archivo: [`01-dc01-verificacion-dominio-fsmo-dcdiag.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/16-11/02-dc01-dominio/01-dc01-verificacion-dominio-fsmo-dcdiag.jpg)

---

![ad-99-verificar.yml: resolución DNS y PLAY RECAP con failed=0](../img/fase1/16-11/02-dc01-dominio/02-dc01-verificacion-dns-recap.jpg)

*Figura 11.2.21.* Continuación: el DNS resuelve dc01, db01, web01 y www.google.com (dc02 todavía no) y el PLAY RECAP da ok=5, changed=0 y failed=0. Archivo: [`02-dc01-verificacion-dns-recap.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/16-11/02-dc01-dominio/02-dc01-verificacion-dns-recap.jpg)

---

#### 5. Apagado ordenado

Al acabar la jornada las VMs se apagan desde Proxmox pidiendo a Windows que cierre sus servicios, en vez de cortarlas de golpe, para no dejar a medias los datos del dominio.

Al terminar se apagaron las 13 VMs con `qm shutdown` (300 s de margen cada una). Todas quedaron paradas; la VM Ansible no respondió al agente QEMU ([P16](#12-problemas-encontrados-y-soluciones)).

![qm list con las VMs encendidas antes de apagar](../img/fase1/16-11/03-cierre/01-proxmox-vms-antes-de-apagar.png)

*Figura 11.2.22.* qm list antes de apagar: DC01, WEB01, WEB02, DB01, DB02, Ansible y CMK en marcha. Archivo: [`01-proxmox-vms-antes-de-apagar.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/16-11/03-cierre/01-proxmox-vms-antes-de-apagar.png)

---

![Apagado ordenado con qm shutdown: todas las VMs paradas](../img/fase1/16-11/03-cierre/02-proxmox-todas-las-vms-apagadas.jpg)

*Figura 11.2.23.* qm shutdown con 300 s de margen por VM y qm list final con todas paradas; aviso del agente QEMU en la 111 ([P16](#12-problemas-encontrados-y-soluciones)). Archivo: [`02-proxmox-todas-las-vms-apagadas.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/16-11/03-cierre/02-proxmox-todas-las-vms-apagadas.jpg)

---

### 11.3 DC02, estructura de AD y DHCP con failover (19/11)

El 19/11 DC02 quedó como segundo controlador de dominio, se creó la estructura de OUs y DHCP01 y DHCP02 dan servicio con failover. Las capturas están en `docs/img/fase1/19-11/`.

Para ver de un vistazo cómo queda el bosque, este es el árbol de OU (unidades organizativas: las carpetas del dominio donde se agrupan usuarios, grupos y equipos para aplicarles directivas) que crea `ad-03-estructura.yml` bajo `OU=CiberNova`:

```
cibernova.local
└── OU=CiberNova  (101 cuentas en total)
    ├── OU=Usuarios  (89 usuarios)
    │   └── Direccion (4), Administracion (7), RRHH (5), Comercial (12), Marketing (6),
    │       Consultoria (20), Desarrollo (16), Sistemas (6), Soporte (9), Legal (4)
    │       (10 departamentos, 89 usuarios; los becarios van en la OU de su departamento)
    ├── OU=Cuentas_Admin        (6 cuentas adm.<usuario>)
    ├── OU=Cuentas_Servicio     (4: svc_backup, svc_web, svc_bbdd, svc_ia)
    ├── OU=Cuentas_Especiales   (2: recepcion.bcn, auditor.ext)
    ├── OU=Bajas                (las bajas se deshabilitan y se mueven aquí; nunca se borran)
    ├── OU=Grupos
    │   ├── OU=Globales         (28 grupos G_...)
    │   └── OU=DominioLocal     (62 grupos DL_...)
    ├── OU=Equipos
    │   ├── OU=Puestos          (1 equipo, CN-PC01; destino por defecto de los equipos nuevos: redircmp)
    │   └── OU=Recepcion
    └── OU=Servidores           (8 equipos: DHCP01/02, FILES01/02, BACKUP, DB01/02 y CMK; añadida para poder aplicarles GPO)
```

En `OU=Servidores` están los servidores Windows unidos al dominio (DHCP01, DHCP02, FILES01, FILES02 y BACKUP) y, desde el 26/11, los Linux DB01, DB02 y CMK. WEB01 y WEB02 quedan fuera del dominio a propósito, porque están en la DMZ. La DMZ es la zona de la red que queda expuesta desde fuera: si un servidor web comprometido estuviera unido al dominio, el atacante tendría un camino hacia los controladores de dominio y los datos internos. Dejándolos fuera, un fallo en la web no arrastra al resto de la infraestructura.

El diseño completo de usuarios y grupos, con el diagrama de OU, está en [docs/fase1/anexos/anexo-i-usuarios-grupos-permisos.md](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/fase1/anexos/anexo-i-usuarios-grupos-permisos.md). En esta memoria solo se explica, en la decisión [DT22](#5-diseño-decisiones-tecnológicas) de la [sección 5](#5-diseño-decisiones-tecnológicas), por qué hay una OU raíz (CiberNova) y una OU Servidores aparte. Así se pueden aplicar las GPO (las directivas de grupo, que fijan la configuración de los equipos) solo a los servidores o solo a los puestos de trabajo.

#### 1. DC02 sin teclear en noVNC

DC02 es el segundo controlador de dominio: mantiene una copia del directorio de DC01 para que, si uno cae, los usuarios sigan pudiendo iniciar sesión (así no hay un punto único de fallo). Antes de promoverlo hay que dejarlo con red, nombre y herramientas listos, y eso es lo que se hizo aquí.

Para no tener que escribir en la consola noVNC (que cambia los símbolos del teclado: [figura 11.2.10](#112-preparación-de-dc01-y-creación-del-dominio-1611)), DC02 se configuró entero desde el shell de Proxmox. Primero se instalaron las guest tools de VirtIO (las mismas que en DC01, [paso 1 de la 11.2](#112-preparación-de-dc01-y-creación-del-dominio-1611)), que incluyen el agente QEMU (un programa dentro de la VM que deja a Proxmox ejecutar comandos en ella sin entrar por la consola). Después, todo se hizo con `qm guest exec <vmid> -- powershell -Command "..."`:

- **Red:** IP 192.168.40.11/24, puerta de enlace .40.1 y DNS 192.168.40.10 (DC01).
- **Sistema:** WinRM, regla ICMP para el ping, zona horaria de Madrid, perfil de red privado y nombre DC02.
- **Comprobaciones:** conexión LDAP con DC01 (puerto 389) y registro SRV del dominio.
- **SID:** el de DC01 (`S-1-5-21-3903391704-…`) y el de DC02 (`S-1-5-21-654049888-…`) son distintos, lo que cierra [P15](#12-problemas-encontrados-y-soluciones).
- **Copia antes de promover:** snapshots `pre-promocion` en DC02 y `pre-dc02` en DC01.

![Salida de qm guest exec en DC02: IP, conexión con DC01, SRV y WinRM](../img/fase1/19-11/05-dc02/03-dc02-ip-dns-winrm-por-agente.png)

*Figura 11.3.1.* Salida de `qm guest exec` en proxmoxAB: IP 192.168.40.11 manual, conexión con DC01 correcta, SRV que devuelve dc01.cibernova.local en el puerto 389 y WinRM en marcha. Archivo: [`03-dc02-ip-dns-winrm-por-agente.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/19-11/05-dc02/03-dc02-ip-dns-winrm-por-agente.png)

---

![SID de máquina de DC01 y DC02, distintos](../img/fase1/19-11/05-dc02/04-dc02-renombrado-sid-distinto.png)

*Figura 11.3.2.* SID de máquina de DC01 (`S-1-5-21-3903391704-…`) y de DC02 (`S-1-5-21-654049888-…`): son distintos ([P15](#12-problemas-encontrados-y-soluciones)). El SID es el identificador único que Windows da a cada equipo. Si los dos tuvieran el mismo (pasa al clonar una VM sin prepararla), Windows no los distinguiría como máquinas diferentes y podría dar fallos de identidad y de replicación entre los controladores. Que sean distintos confirma que cada uno es un equipo propio del dominio. Archivo: [`04-dc02-renombrado-sid-distinto.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/19-11/05-dc02/04-dc02-renombrado-sid-distinto.png)

---

#### 2. Promoción con Ansible

Promover es convertir un servidor Windows ya instalado en controlador de dominio. DC02 se promueve como réplica de DC01, y lo que importa después es comprobar que los dos se replican entre sí, porque de eso depende que la redundancia funcione de verdad.

Con DC02 ya preparado, se promovió a controlador de dominio desde la VM Ansible con un solo comando (el bloque de abajo, que se escribe en la terminal de la VM Ansible) que lanza tres playbooks seguidos: `win-00` (comprobaciones y snapshot previo en Proxmox), `win-01` (configuración base) y [`ad-02-dc02-replica.yml`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/ad-02-dc02-replica.yml), que convierte DC02 en el segundo DC y espera a que replique con DC01. Con `-l` se limitó a DC01, DC02 y Proxmox, y `--ask-vault-pass` pide la contraseña del vault, donde están los secretos cifrados:

```bash
ansible-playbook playbooks/win-00-comprobaciones.yml playbooks/win-01-base.yml playbooks/ad-02-dc02-replica.yml -l cn-dc01,cn-dc02,proxmoxab --ask-vault-pass
```

Terminó sin errores (`failed=0`). DC02 se reinició al promoverse y ya funciona como DC: `DomainRole = 4` (el valor que Windows usa para un controlador de dominio) y los servicios NTDS (Active Directory) y DNS en marcha.

Después de la promoción, ya fuera de Ansible, se comprobó a mano en DC02 que la replicación con DC01 funciona. Estos son los comandos y lo que devolvieron; la captura de los cuatro es la [figura 11.3.3](#113-dc02-estructura-de-ad-y-dhcp-con-failover-1911), justo debajo:

| Comprobación en DC02 | Resultado |
| --- | --- |
| `repadmin /replsummary` | DC01 ↔ DC02: 0 errores de 5 en los dos sentidos |
| `repadmin /showrepl DC02` | Las 5 particiones (dominio, Configuration, Schema, DomainDnsZones y ForestDnsZones) replicadas |
| `SYSVOL` | Existe `C:\Windows\SYSVOL\domain\Policies` y están publicados SYSVOL y NETLOGON. SYSVOL es la carpeta compartida donde cada controlador guarda las GPO y los scripts de inicio de sesión (NETLOGON es la de los scripts); si no estuviera publicada, los equipos no podrían leer las directivas del dominio |
| `DNS` | `_ldap._tcp.dc._msdcs.cibernova.local` devuelve dc01 y dc02. Es el registro SRV de DNS con el que los equipos buscan controladores de dominio; que salgan los dos significa que cualquiera de ellos puede atender un inicio de sesión |

![repadmin replsummary con 0 errores entre DC01 y DC02](../img/fase1/19-11/05-dc02/05-dc02-replicacion-ok.jpg)

*Figura 11.3.3.* `repadmin /replsummary` con 0 errores de 5 en los dos sentidos, las 5 particiones replicadas, SYSVOL y NETLOGON publicados y el SRV con dc01 y dc02. Archivo: [`05-dc02-replicacion-ok.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/19-11/05-dc02/05-dc02-replicacion-ok.jpg)

---

#### 3. DHCP01 y DHCP02

DHCP es el servicio que da una IP automática a los equipos de los empleados (VLAN 50). Hay dos servidores, DHCP01 y DHCP02, para que si uno falla el otro siga repartiendo direcciones. Antes de darles el rol hay que prepararlos como se hizo con DC02.

Se prepararon igual que DC02, desde el shell de Proxmox con `qm guest exec`. La única diferencia: en DHCP01 el CD de la VM tenía la ISO de Windows y hubo que cambiarla por `virtio-win.iso` para instalar las guest tools.

- **Red:** IP .12 (DHCP01) y .13 (DHCP02), puerta de enlace .40.1 y DNS DC01 y DC02.
- **Sistema:** perfil de red privado, WinRM y nombres DHCP01 y DHCP02.
- **SID:** distintos entre sí y del dominio.
- **Copia antes de unirlos al dominio:** snapshot `pre-dominio` en las dos.

![DHCP01: instalador de las guest tools de VirtIO terminado](../img/fase1/19-11/06-dhcp01/01-dhcp01-guest-tools-instaladas.jpg)

*Figura 11.3.4.* DHCP01 (VM 102) con el CD de `virtio-win` ya montado en lugar de la ISO de Windows y el instalador de las guest tools terminado (*Installation Successfully*). Con esto ya tiene el agente QEMU y se puede configurar desde Proxmox. Archivo: [`01-dhcp01-guest-tools-instaladas.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/19-11/06-dhcp01/01-dhcp01-guest-tools-instaladas.jpg)

---

![DHCP02: instalador de las guest tools de VirtIO terminado](../img/fase1/19-11/07-dhcp02/01-dhcp02-guest-tools-instaladas.jpg)

*Figura 11.3.5.* Lo mismo en DHCP02 (VM 104): guest tools instaladas desde el CD de `virtio-win`. Archivo: [`01-dhcp02-guest-tools-instaladas.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/19-11/07-dhcp02/01-dhcp02-guest-tools-instaladas.jpg)

---

#### 4. Estructura de AD, unión al dominio y DHCP con Ansible

Con los servidores ya preparados, este paso crea la estructura del dominio (las OU donde se organizarán usuarios, grupos y equipos), coloca los servidores en ella y activa el DHCP con failover. Se hace con playbooks para que quede igual si hay que repetirlo.

Desde la VM Ansible lanzamos los tres playbooks de una vez. Con `-l` limitamos la ejecución a DC01 y a los DHCP, porque FILES01, FILES02 y BACKUP estaban apagadas:

```bash
ansible-playbook playbooks/ad-03-estructura.yml playbooks/ad-04-unir-servidores.yml playbooks/dhcp-01-failover.yml -l 'cn-dc01,dhcp' --ask-vault-pass
```

Los tres están en la tabla de playbooks de la [sección 9.4](#94-playbooks); aquí solo resumimos lo que hizo cada uno en esta ejecución:

- **[ad-03-estructura.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/ad-03-estructura.yml)**, en DC01 (`ok=5 changed=5 failed=0`):
  - Crea la OU raíz CiberNova con Usuarios, Cuentas\_Admin, Cuentas\_Servicio, Cuentas\_Especiales, Bajas, Grupos, Equipos y Servidores.
  - Añade las OUs de los 10 departamentos, Grupos/Globales, Grupos/DominioLocal, Equipos/Puestos y Equipos/Recepcion.
  - Aplica la directiva de contraseñas y bloqueo de cuenta.
  - Con `redircmp`, los equipos nuevos que se unen al dominio entran directamente en OU=Puestos.
- **[ad-04-unir-servidores.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/ad-04-unir-servidores.yml)** (`failed=0`):
  - Coloca DHCP01 y DHCP02 en `OU=Servidores,OU=CiberNova`.
  - Comprueba que su canal seguro con el dominio funciona.
- **[dhcp-01-failover.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/dhcp-01-failover.yml)** (`failed=0`):
  - Instala el rol DHCP y lo autoriza en AD.
  - Crea el ámbito VLAN50-Clientes: red 192.168.50.0/24, reparte de la .20 a la .250, concesión de 8 días, puerta de enlace .50.1, DNS DC01 y DC02 y el dominio.
  - Configura el failover CN-DHCP01-DHCP02 en LoadBalance 50/50, que queda en estado Normal.
  - La primera vez se cortó a mitad ([P26](#12-problemas-encontrados-y-soluciones)) y lo relanzamos dentro de `tmux`.

![ad-03-estructura.yml: OUs, directiva y redircmp en DC01](../img/fase1/19-11/08-ad-estructura-dhcp/01-ad03-ous-directiva.png)

*Figura 11.3.6.* Salida de [`ad-03-estructura.yml`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/ad-03-estructura.yml) en DC01 (cn-dc01). Se ven las OUs creadas, la directiva de contraseñas y bloqueo aplicada y `redircmp` apuntando a OU=Puestos. Termina sin errores (`ok=5 changed=5 failed=0`). Archivo: [`01-ad03-ous-directiva.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/19-11/08-ad-estructura-dhcp/01-ad03-ous-directiva.png)

---

![ad-04-unir-servidores.yml: DHCP01 y DHCP02 unidos al dominio](../img/fase1/19-11/08-ad-estructura-dhcp/02-ad04-dhcp-unidas-dominio.png)

*Figura 11.3.7.* [`ad-04-unir-servidores.yml`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/ad-04-unir-servidores.yml): DNS a DC01 y DC02, unión al dominio en OU=Servidores, canal seguro correcto y `failed=0`. Archivo: [`02-ad04-dhcp-unidas-dominio.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/19-11/08-ad-estructura-dhcp/02-ad04-dhcp-unidas-dominio.png)

---

![dhcp-01-failover.yml: ámbito y failover LoadBalance en estado Normal](../img/fase1/19-11/08-ad-estructura-dhcp/03-dhcp-ambito-failover-ok.png)

*Figura 11.3.8.* [`dhcp-01-failover.yml`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/dhcp-01-failover.yml): autorización en AD, ámbito y opciones y failover CN-DHCP01-DHCP02 en LoadBalance 50 % con estado Normal. Archivo: [`03-dhcp-ambito-failover-ok.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/19-11/08-ad-estructura-dhcp/03-dhcp-ambito-failover-ok.png)

**Aislamiento respecto a la red del aula.** Antes de crear el ámbito nos aseguramos que este DHCP no puede repartir IPs en el aula de clase:

1. `vmbr0` es el único bridge con tarjeta física (`nic1`), y en él solo están las WAN de los firewalls y la gestión de Proxmox.
2. `vmbr1` (VLAN 40, 50, 99 y 100) no tiene ninguna tarjeta física.
3. DHCP01 y DHCP02 solo tienen una interfaz, en la VLAN 40.
4. El broadcast DHCP no cruza routers: solo llegará a la VLAN 50 a través del relay de OPNsense, y en la WAN no hay ni habrá relay.

![aislamiento del DHCP respecto al aula · 2 redes](../diagramas/dhcp-aislamiento-aula-fase1.png)

*Figura 11.3.9.* Por qué este DHCP no puede dar IP en el aula: DHCP01 y DHCP02 solo tienen interfaz en `vmbr1` (VLAN 40); `vmbr0`, el único bridge con tarjeta física, no tiene ningún DHCP ni relay; y el broadcast DHCP no cruza el router. El ámbito solo reparte en la VLAN 40 y, a través del relay de OPNsense, en la VLAN 50. El original editable en diagrams.net está en `docs/diagramas/dhcp-aislamiento-aula-fase1.drawio`.

Como la puerta de enlace y el relay ya no los pone Proxmox sino los cortafuegos, también corregimos los comentarios de [`group_vars/dhcp.yml`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/inventory/group_vars/dhcp.yml), el fichero de variables de Ansible para los dos servidores DHCP, que todavía decían lo contrario.&#32;

### 11.4 Alta de usuarios, grupos y permisos (24/11)

El Anexo I pide dar de alta a los 89 empleados con sus grupos y sus permisos, más unas cuantas cuentas especiales, y que se haga con un script que lea el CSV. Lo hicimos el 24/11 en tres pasos: escribir el script, probarlo en un dominio de mentira y, solo entonces, lanzarlo en `cibernova.local`.

**Los ficheros.** Están todos en el repositorio:

- [`scripts/alta-usuarios.ps1`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/scripts/alta-usuarios.ps1): el script, en PowerShell, que se ejecuta en DC01.
- [`scripts/datos/usuarios_cibernova.csv`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/scripts/datos/usuarios_cibernova.csv): el CSV del profesorado con los 89 empleados, sin tocar.
- [`scripts/datos/config-alta.psd1`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/scripts/datos/config-alta.psd1): lo que el CSV no trae (departamentos, sedes, caducidad y horario de los becarios, cuentas especiales y la política de contraseñas).
- [`scripts/datos/grupos-dl.csv`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/scripts/datos/grupos-dl.csv): los 62 grupos DL\_ con su carpeta, su nivel y sus miembros, sacados de la [sección 5 del anexo de permisos](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/fase1/anexos/anexo-i-usuarios-grupos-permisos.md).
- [`ansible/playbooks/ad-05-usuarios.yml`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/ad-05-usuarios.yml): copia el script y los datos a DC01 y lo ejecuta; con `-e simular=true` solo simula.

**Qué hace, en orden.**

![pasos del script de alta, en orden · 10 pasos](../diagramas/alta-usuarios-pasos-fase1.png)

*Figura 11.4.0.1.* Los 10 pasos del script `alta-usuarios.ps1`, en orden: desde leer y validar el CSV hasta crear los grupos DL\_ que llevan los permisos.

El esquema resume el orden; el detalle de cada paso está debajo. Los permisos sobre las carpetas se asignan después, a los grupos DL\_ (AGDLP). Tres ejemplos de cómo llega ese permiso a cada usuario están en el [apartado 11.7](#117-pruebas-del-anexo-i-0112), junto a las pruebas (figura [11.7.0.2](#117-pruebas-del-anexo-i-0112)).

1. Lee y valida el CSV: departamento, sede, grupos adicionales y que el nombre de usuario que calcula coincida con el de la columna `Usuario`. La regla es `nombre.apellido1` y, si ese ya existe, se añade la inicial del segundo apellido (`david.garciam`, `silvia.rocam`, `marta.vidalr`).
2. Crea los grupos globales G\_: los de departamento, los de sede, los transversales, los de becarios por departamento y los de las cuentas especiales.
3. Crea los 89 usuarios en la OU de su departamento, con la sede, el puesto, la empresa y el responsable.
4. Becarios: fuera del G\_ de su departamento, dentro de `G_Becarios_<Dept>` (anidado en `G_Becarios`), con caducidad el 30/06/2027 y horario de lunes a viernes de 8:00 a 15:00.
5. Cuentas `adm.<usuario>` para las seis personas de Sistemas, en `OU=Cuentas_Admin` y dentro de `G_Adm_Sistemas`, que es el único grupo que está en Admins. del dominio.
6. Cuentas especiales: `recepcion.bcn`, `auditor.ext` (creada deshabilitada), `svc_backup`, `svc_web`, `svc_bbdd` y `svc_ia` (deshabilitada hasta la Fase 2).
7. Mete a cada uno en sus G\_ y anida los diez G\_ de departamento y `G_Becarios` dentro de `G_Empleados`.
8. Crea los 62 grupos DL\_ y mete dentro los G\_ que correspondan, que es el AGDLP de la [sección 5](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/fase1/anexos/anexo-i-usuarios-grupos-permisos.md).
9. Crea la PSO `PSO_15_Caracteres` (15 caracteres, el resto igual que la directiva del dominio) y la aplica a `G_Direccion`, `G_Sistemas` y `G_Adm_Sistemas`.
10. Con `-RutaPersonales`, crea las carpetas personales con la herencia cortada. Eso se usará en [S4](#14-plan-para-lo-que-queda-de-trimestre), cuando esté FILES01.

**Cómo se protege el script de sí mismo.**&#32;

Es idempotente: lo que ya está bien no se toca, y una segunda pasada no cambia nada. Las contraseñas solo se generan al crear la cuenta, con 16 caracteres aleatorios y cambio obligatorio en el primer inicio; se guardan en `C:\CiberNova\credenciales\`, con la herencia cortada y acceso solo para Administradores y SYSTEM, y no salen por pantalla, ni en el log, ni en Git. No borra cuentas, no toca las de `OU=Bajas` y, si encuentra en un grupo a alguien que no gestiona, avisa en vez de sacarlo. Terminadas las pruebas, el 02/12 borramos el CSV de contraseñas iniciales; desde entonces, si hace falta la contraseña de una cuenta adm. o svc\_, se restablece en AD (la de svc\_backup está en el vault). Cada ejecución deja su log en `C:\CiberNova\logs\`.

![Carpeta scripts del repositorio con alta-usuarios.ps1 y la carpeta datos](../img/fase1/24-11/11-alta-usuarios/10-github-scripts-alta-usuarios.jpg)

*Figura 11.4.1.* Carpeta `scripts/` del repositorio, con el script y sus datos. Archivo: `10-github-scripts-alta-usuarios.jpg`.

**La prueba en un dominio aislado.**&#32;

Si el script tuviera un fallo, dejaría cuentas y grupos mal creados en el Active Directory real y deshacerlo sería lento y arriesgado, así que antes lo probamos en una copia aislada del dominio. Un script que crea 101 cuentas no se estrena en el dominio bueno. Clonamos DC01 desde el snapshot `pre-ad` (el de antes de promoverlo) en la VM 900 `TEST-AD` y la pusimos en la VLAN 999, que no usa nadie: comprobamos que desde ahí no se llegaba ni a DC02 ni a la puerta de enlace. Dentro creó un bosque `cibernova.local` nuevo con las mismas OU, y allí se ejecutó todo: simulación sin errores, ejecución real con 101 cuentas, 28 grupos G\_ y 62 DL\_, segunda pasada sin cambios, los movimientos por CSV en los dos sentidos y las carpetas personales con sus permisos. Al acabar, la VM 900 se paró y se borró con sus discos.

**La ejecución en el dominio real.**&#32;

Con la prueba superada, se lanzó en el dominio real. Para poder comprobar después qué había cambiado y volver atrás si algo salía mal, antes se anotó el estado de partida y se hicieron copias. Antes de empezar, DC01 tenía las 23 OU creadas, ningún usuario ni grupo dentro de `OU=CiberNova`, ninguna PSO y `repadmin /replsummary` sin errores. Se hicieron snapshots `pre-usuarios` en DC01 y DC02, sin memoria. Los dos DC tienen activo el VM-GenerationID, que es lo que avisa a Active Directory de que ha vuelto atrás en el tiempo si hay que restaurar un snapshot, para que no se replique información antigua como si fuera nueva.

| Pasada | Cambios | Cuentas creadas | Avisos | Errores |
| --- | --- | --- | --- | --- |
| Simulación | 193 | 101 | 2 | 0 |
| Real | 363 | 101 | 2 | 0 |
| Segunda | 0 | 0 | 2 | 0 |

Los dos avisos al final del log en la imagen de abajo son datos que faltan por decidir en `config-alta.psd1`: el nombre del equipo de recepción, para limitar a `recepcion.bcn` a ese ordenador, y la fecha de fin de la Fase 3, que es la caducidad de `auditor.ext`. Los dos  avisos de la tabla quedaron resueltos el 02/12: recepcion.bcn solo puede iniciar sesión en CN-PC01 y auditor.ext caduca el 01/07/2027. La primera pasada hizo exactamente esos 2 cambios y la segunda terminó con 0 cambios, 0 avisos y 0 errores.

![Final del log de la ejecucion real con 363 cambios, 101 cuentas creadas, 2 avisos y 0 errores](../img/fase1/24-11/11-alta-usuarios/09a-ad-log-alta.png)

*Figura 11.4.2.* Final del log de la ejecución real: creación de los últimos DL\_, la PSO y el resumen `Cambios: 363 · cuentas creadas: 101 · avisos: 2 · errores: 0`. Archivo: `09a-ad-log-alta.png`.

![Log de la segunda pasada con 0 cambios y 0 cuentas creadas](../img/fase1/24-11/11-alta-usuarios/09b-ad-log-segunda-pasada.png)

*Figura 11.4.3.* Segunda pasada: `Cambios: 0 · cuentas creadas: 0 · avisos: 2 · errores: 0`. Es la prueba de que el script es idempotente. Archivo: `09b-ad-log-segunda-pasada.png`.

**La verificación.**&#32;

Que el script diga que ha ido bien no demuestra nada, así que las comprobaciones se hicieron en Active Directory, pidiéndole a AD la lista completa de grupos de cada cuenta, incluidos los que le llegan de forma indirecta: un usuario está en un G\_ y ese G\_ está dentro de un DL\_, así que el usuario también «es» del DL\_ aunque no figure en él directamente. Salió bien lo siguiente:

- Los 89 usuarios, las 6 cuentas `adm.`, las 6 especiales, los 28 grupos G\_ y los 62 DL\_.
- Las tildes y las eñes de los nombres y los tres casos de apellidos repetidos.
- Las pruebas 1 a 6, 11, 13 y 14 del Anexo I: la becaria fuera del grupo de su departamento, el de Comercial que solo puede modificar presupuestos, los dos casos de proyectos a los que no se debe llegar, el que sí entra en los dos, los dos de Nóminas y el de Comercial en consulta.
- La PSO de 15 caracteres aplicada solo a Dirección, Sistemas y las cuentas `adm.`
- Solo las cuentas `adm.` dentro de Admins. del dominio.
- `auditor.ext` y `svc_ia` deshabilitadas, y cambio de contraseña obligatorio en los 89.
- La replicación: DC02 ve los 89 usuarios y los 62 DL\_, y `repadmin /replsummary` sigue sin errores.

Las pruebas 7 a 10, 12 y 15 dependen de las carpetas, ABE (Access-Based Enumeration, que oculta las carpetas a quien no puede abrirlas), los perfiles, las cuotas y la auditoría, así que las hicimos después, junto con las demás ([apartado 11.7](#117-pruebas-del-anexo-i-0112)).

![Arbol de OU de CiberNova con los usuarios de Desarrollo](../img/fase1/24-11/11-alta-usuarios/01-ad-ou-usuarios.png)

*Figura 11.4.4.* Árbol de OU de `CiberNova` en DC01, con los 16 usuarios de Desarrollo en su OU. Archivo: `01-ad-ou-usuarios.png`.

![Pestana Cuenta de la becaria con caducidad el 30 de junio de 2027](../img/fase1/24-11/11-alta-usuarios/02-ad-becaria-caducidad.png)

*Figura 11.4.5.* Pestaña Cuenta de una becaria: cambio de contraseña en el siguiente inicio y caducidad el 30/06/2027. Archivo: `02-ad-becaria-caducidad.png`.

![Horas de inicio de sesion de la becaria de lunes a viernes de 8 a 15](../img/fase1/24-11/11-alta-usuarios/03-ad-becaria-horario.png)

*Figura 11.4.6.* Sus horas de inicio de sesión: de lunes a viernes, de 8:00 a 15:00. Archivo: `03-ad-becaria-horario.png`.

![Pestana Miembro de de la becaria con G_Becarios_Desarrollo y G_Sede_Barcelona](../img/fase1/24-11/11-alta-usuarios/04-ad-becaria-grupos.png)

*Figura 11.4.7.* Sus grupos: `G_Becarios_Desarrollo` y `G_Sede_Barcelona`, y ni rastro de `G_Desarrollo`, que es justo lo que pide la prueba 1. Archivo: `04-ad-becaria-grupos.png`.

![OU DominioLocal con los grupos DL y su descripcion](../img/fase1/24-11/11-alta-usuarios/05-ad-grupos-dl.png)

*Figura 11.4.8.* OU `DominioLocal` con los grupos DL\_; en la descripción de cada uno, la carpeta y el nivel de acceso que representa. Archivo: `05-ad-grupos-dl.png`.

![Grupo DL_Administracion_Presupuestos_M con G_Comercial dentro](../img/fase1/24-11/11-alta-usuarios/06-ad-agdlp-presupuestos.png)

*Figura 11.4.9.* AGDLP en una imagen: `DL_Administracion_Presupuestos_M` no tiene usuarios dentro, tiene al grupo `G_Comercial`. El permiso se da al DL\_ y la gente entra por su G\_. Archivo: `06-ad-agdlp-presupuestos.png`.

![Admins del dominio con el Administrador y G_Adm_Sistemas](../img/fase1/24-11/11-alta-usuarios/07-ad-admins-dominio.png)

*Figura 11.4.10.* Admins. del dominio: solo el Administrador y `G_Adm_Sistemas`, que es donde están las seis cuentas `adm.` Ningún usuario del día a día es administrador del dominio. Archivo: `07-ad-admins-dominio.png`.

![PSO de 15 caracteres aplicada a tres grupos](../img/fase1/24-11/11-alta-usuarios/08-ad-pso-15.png)

*Figura 11.4.11.* La PSO `PSO_15_Caracteres` y a quién se aplica: `G_Adm_Sistemas`, `G_Direccion` y `G_Sistemas`. Una PSO es una directiva de contraseñas que se aplica a unos grupos concretos en lugar de a todo el dominio. Archivo: `08-ad-pso-15.png`.

![Usuarios y equipos de AD conectado a DC02 con los usuarios replicados](../img/fase1/24-11/11-alta-usuarios/12-ad-dc02-replica.png)

*Figura 11.4.12.* La misma consola, pero conectada a DC02: los usuarios de Consultoría ya están ahí. Lo creó el script en DC01 y lo ha replicado el dominio. Archivo: `12-ad-dc02-replica.png`.

**El repositorio, por fin unificado.**&#32;

Hasta ese día la VM Ansible trabajaba en `~/cibernova/ansible`, sin remoto y con el último commit del 12/11, mientras GitHub tenía otra estructura: no se podía ni hacer `git pull` ([P37](#12-problemas-encontrados-y-soluciones)). Se hizo copia de seguridad (\~/backup-ansible-20261124-1648.tgz; la carpeta antigua queda como \~/cibernova/ansible-viejo-2411), se clonó GitHub en `~/cibernova/repo`, se compararon las dos carpetas con `diff -rq` y se pasó al repositorio lo que solo estaba en la VM o era más nuevo allí: los playbooks de MariaDB, web y DFS, el vault cifrado, `group_vars/dhcp.yml` y el inventario con Proxmox en la .40.4. A partir de ahora se trabaja en el clon, con `git pull` antes de empezar y `git push` al acabar.

![Historial de commits del 24 de noviembre en GitHub](../img/fase1/24-11/11-alta-usuarios/11-github-commits-2411.jpg)

*Figura 11.4.13.* Los cuatro commits del día en GitHub, con el alta de usuarios y el repositorio ya ordenado. Archivo: `11-github-commits-2411.jpg`.

### 11.5 Ficheros con DFS, cuotas y puesto cliente PC01 (27/11)

**Ficheros con DFS (sistema de archivos distribuido, que presenta las carpetas de varios servidores bajo una sola ruta).** Los recursos compartidos se publican mediante DFS-N (espacio de nombres) y se replican entre FILES01 y FILES02 con DFS-R (replicación), de modo que la caída de un servidor no deja a los usuarios sin acceso.

**Carpetas personales, perfiles y unidad H:.**&#32;

Cada usuario dispone de carpeta personal asignada como unidad H: y de perfil de usuario en el servidor de ficheros. Es el único caso en el que los permisos se dan directamente al usuario; el resto sigue AGDLP (grupos globales G\_ dentro de grupos locales de dominio DL\_).

**Cuotas FSRM (gestor de recursos del servidor de archivos, que limita el espacio por carpeta).** Aplicamos plantillas de cuota según el grupo:

| Cuota | Usuarios | Grupo |
| --- | --- | --- |
| 500 MB | 4 | Becarios |
| 5 GB | 20 | Desarrollo y Sistemas |
| 2 GB | 65 | Resto |

**Puesto cliente PC01.**

&#32;Preparamos PC01 (Windows 11) instalando los controladores VirtIO (controladores para dispositivos virtuales de Proxmox) y el agente QEMU (QEMU Guest Agent, que permite a Proxmox comunicarse con la máquina), actualizamos Windows y lo unimos al dominio cibernova.local. Recursos asignados: 2 vCPU (1 socket × 2 núcleos) y 8 GB de RAM fija, sin ballooning (qm config 115, 03/12; a las 15:38 tenía 4 GB, figura 11.9.36).

![Instalación de controladores VirtIO en PC01 (1)](../img/fase1/27-11/pc01/01-pc01-este-equipo-cd-virtio.jpg)

*Figura 11.5.1. Instalación de controladores VirtIO en PC01 (1/6).*

![Instalación de controladores VirtIO en PC01 (2)](../img/fase1/27-11/pc01/02-pc01-iso-virtio-guest-tools.jpg)

*Figura 11.5.2. Instalación de controladores VirtIO en PC01 (2/6).*

![Instalación de controladores VirtIO en PC01 (3)](../img/fase1/27-11/pc01/03-pc01-instalador-guest-tools.jpg)

*Figura 11.5.3. Instalación de controladores VirtIO en PC01 (3/6).*

![Instalación de controladores VirtIO en PC01 (4)](../img/fase1/27-11/pc01/04-pc01-drivers-virtio-componentes.jpg)

*Figura 11.5.4. Instalación de controladores VirtIO en PC01 (4/6).*

![Instalación de controladores VirtIO en PC01 (5)](../img/fase1/27-11/pc01/05-pc01-drivers-virtio-completado.jpg)

*Figura 11.5.5. Instalación de controladores VirtIO y agente QEMU en PC01 (5/6).*

![Instalación del agente QEMU en PC01 (6)](../img/fase1/27-11/pc01/06-pc01-guest-tools-instalado.jpg)

*Figura 11.5.6. Instalación del agente QEMU en PC01 (6/6).*

![Actualización de Windows en PC01](../img/fase1/27-11/pc01/07-pc01-actualizacion-windows.jpg)

*Figura 11.5.7. Actualización de Windows en PC01.*

![PC01 tras unirse al dominio](../img/fase1/27-11/pc01/08-pc01-tras-union-dominio.jpg)

*Figura 11.5.8. PC01 tras unirse al dominio cibernova.local.*

**Qué falta.** Nada de esta parte: los inicios de sesión con usuarios del dominio, las GPO y el acceso a las rutas DFS desde CN-PC01 se comprobaron el 01/12 con las pruebas del Anexo I ([apartado 11.7](#117-pruebas-del-anexo-i-0112)), y la prueba 10 se repitió el 02/12 ([apartado 11.8](#118-revisión-final-de-los-servicios-0212)).

### 11.6 Copias de seguridad de FILES01 en BACKUP (30/11)

**Qué se nos pedía**

El enunciado incluye las copias de seguridad entre los servicios mínimos y pide, además, un manual de operación y un plan de recuperación. Las normas también exigen mantener copias actualizadas, especialmente antes de las fases de pentest (pruebas de intrusión).

**Qué hicimos**

Para poder recuperar los datos de FILES01 si se borran o se dañan, hicimos una copia puntual de su volumen DATOS (F:) en un disco nuevo de BACKUP. Terminó correctamente el 30/11  con 123,75 MB, y después recuperamos con ella un fichero borrado. De momento la copia no está programada y solo se conserva la última versión, así que programarla y guardar varias versiones queda como mejora a valorar en la Fase 3.

Como la copia no debe ocupar el disco de sistema de BACKUP, el destino es un disco nuevo de 100 GB (letra F:, etiqueta copias) publicado como `\\BACKUP\copias`. El origen es FILES01 (192.168.40.30), cuyo volumen DATOS (F:) contiene las carpetas Empresa y Perfiles, y el destino es BACKUP (192.168.40.50).

![dónde está cada cosa: F: de FILES01, BACKUP y \\BACKUP\copias](../diagramas/copias-files01-backup-fase1.png)

*Figura 11.6.0.1.* Qué hay en cada máquina y en cada disco: el volumen DATOS (F:) de FILES01 es el origen; el disco nuevo de BACKUP, con su propio F:, aloja la carpeta compartida \\BACKUP\\copias que recibe la copia.

![volúmenes y carpetas compartidas a 02/12 · FILES01, FILES02 y BACKUP](../diagramas/volumenes-ficheros-fase1.png)

*Figura 11.6.0.2.* Volúmenes y rutas compartidas a 02/12: los usuarios entran por \\cibernova.local\\empresa (DFS), que está en el F: de FILES01 y FILES02 y se replica entre ambos; Perfiles$ está solo en FILES01; y el F: de 100 GB de BACKUP, publicado como \\BACKUP\\copias, recibe la copia de FILES01.

#### Paso 1. Disco nuevo en la VM BACKUP (Proxmox)

La VM 110 solo tenía el disco de sistema de 60 GB, así que desde su apartado Hardware le añadimos en caliente (sin apagarla) un disco SCSI 1 de 100 GiB en local-lvm, con Discard (opción que devuelve al almacenamiento el espacio liberado).

![Figura 11.6.1](../img/fase1/30-11/11-copias/01-backup-hardware-antes.jpg)

*Figura 11.6.1. Hardware de la VM 110 (BACKUP) en Proxmox, con un único disco de sistema de 60 GB.*

![Figura 11.6.2](../img/fase1/30-11/11-copias/02-backup-agregar-disco-100G.jpg)

*Figura 11.6.2. Alta del segundo disco en Proxmox: SCSI 1, almacenamiento local-lvm, 100 GiB y la opción Discard.*

![Figura 11.6.3](../img/fase1/30-11/11-copias/03-backup-hardware-scsi1.jpg)

*Figura 11.6.3. El disco scsi1 de 100 GB añadido en caliente a la VM.*

#### Paso 2. Volumen de destino (BACKUP)

Como Windows muestra el disco nuevo sin conexión, en Administración de discos lo pusimos en línea, lo inicializamos con GPT (el formato actual de tabla de particiones) y creamos un volumen simple con todo el espacio, en NTFS, con formato rápido, letra F: y etiqueta copias.

![Figura 11.6.4](../img/fase1/30-11/11-copias/04-backup-disco1-desactivado.jpg)

*Figura 11.6.4. Administración de discos de BACKUP con el Disco 1 sin conexión.*

![Figura 11.6.5](../img/fase1/30-11/11-copias/05-backup-inicializar-gpt.jpg)

*Figura 11.6.5. Inicialización del Disco 1 con tabla de particiones GPT.*

![Figura 11.6.6](../img/fase1/30-11/11-copias/06-backup-formato-ntfs-copias.jpg)

*Figura 11.6.6. Formato rápido NTFS con la letra F: y la etiqueta copias.*

![Figura 11.6.7](../img/fase1/30-11/11-copias/07-backup-resumen-volumen.jpg)

*Figura 11.6.7. Resumen del asistente de nuevo volumen simple.*

![Figura 11.6.8](../img/fase1/30-11/11-copias/08-backup-volumen-F-creado.jpg)

*Figura 11.6.8. Volumen copias (F:) disponible, con 99,98 GB.*

#### Paso 3. Carpeta compartida y permisos (BACKUP)

Para que al destino solo accedan las cuentas que lo necesitan, creamos `F:\copias`, la compartimos como copias y quitamos el grupo Todos del recurso compartido. En NTFS (los permisos del sistema de archivos) desactivamos la herencia, convirtiéndola en permisos explícitos, y quitamos las entradas de Usuarios. La tabla recoge el resultado final, incluida la lectura que añadimos después al resolver el problema P48.

| Identidad | Recurso compartido | NTFS |
| --- | --- | --- |
| G\_Adm\_Sistemas | Control total | Control total |
| G\_Svc\_Backup | Cambiar | Modificar |
| CIBERNOVA\\FILES01$ (cuenta de equipo de FILES01) | Lectura | Lectura y ejecución |
| Admins. del dominio | Lectura | Lectura y ejecución |
| SYSTEM y Administradores (de BACKUP) | — | Control total |
| CREATOR OWNER (quien crea cada elemento) | — | Control total, solo en subcarpetas y archivos |

![Figura 11.6.9](../img/fase1/30-11/11-copias/09-backup-carpeta-copias.jpg)

*Figura 11.6.9. Carpeta F:\\copias creada.*

![Figura 11.6.10](../img/fase1/30-11/11-copias/10-backup-compartir-copias.jpg)

*Figura 11.6.10. Uso compartido avanzado de la carpeta con el nombre copias.*

![Figura 11.6.11](../img/fase1/30-11/11-copias/11-backup-seleccionar-grupos.jpg)

*Figura 11.6.11. Selección de los grupos que van a tener permisos.*

![Figura 11.6.12](../img/fase1/30-11/11-copias/12-backup-recurso-permiso-adm-sistemas.jpg)

*Figura 11.6.12. Permiso de recurso compartido de G\_Adm\_Sistemas: control total.*

![Figura 11.6.13](../img/fase1/30-11/11-copias/13-backup-recurso-permiso-svc-backup.jpg)

*Figura 11.6.13. Permiso de recurso compartido de G\_Svc\_Backup: cambiar.*

![Figura 11.6.14](../img/fase1/30-11/11-copias/14-backup-recurso-copias-compartido.jpg)

*Figura 11.6.14. Recurso publicado como \\\\BACKUP\\copias, ya sin el grupo Todos.*

![Figura 11.6.15](../img/fase1/30-11/11-copias/15-backup-ntfs-adm-sistemas-control-total.jpg)

*Figura 11.6.15. Permisos NTFS sin herencia y sin las entradas de Usuarios, con control total para G\_Adm\_Sistemas.*

![Figura 11.6.16](../img/fase1/30-11/11-copias/16-backup-ntfs-svc-backup-modificar.jpg)

*Figura 11.6.16. Permiso NTFS de G\_Svc\_Backup: modificar.*

![Figura 11.6.17](../img/fase1/30-11/11-copias/17-backup-ntfs-permisos-finales.jpg)

*Figura 11.6.17. Lista final de permisos NTFS de F:\\copias.*

![Figura 11.6.18](../img/fase1/30-11/11-copias/18-backup-seguridad-copias-final.jpg)

*Figura 11.6.18. Pestaña Seguridad de la carpeta al terminar.*

#### Pasos 4 y 5. Cuenta de servicio (DC01) y característica de copias (FILES01)

Para que la copia no dependa de la cuenta personal de un administrador, usamos la cuenta de servicio svc\_backup, situada en CiberNova/Cuentas\_Servicio. En DC01 le pusimos una contraseña nueva, sin obligar a cambiarla en el siguiente inicio de sesión, y la guardamos cifrada con Ansible Vault (variable `vault_svc_backup_password`). De este paso no hay captura.

Después, como FILES01 no puede copiar sin la herramienta, le instalamos con el asistente de roles y características la característica Copias de seguridad de Windows Server.

![Figura 11.6.19](../img/fase1/30-11/11-copias/19-files01-asistente-servidor-destino.jpg)

*Figura 11.6.19. Selección del servidor FILES01.cibernova.local en el asistente de roles y características.*

![Figura 11.6.20](../img/fase1/30-11/11-copias/20-files01-caracteristica-copias-windows-server.jpg)

*Figura 11.6.20. Característica Copias de seguridad de Windows Server marcada.*

![Figura 11.6.21](../img/fase1/30-11/11-copias/21-files01-confirmar-instalacion.jpg)

*Figura 11.6.21. Confirmación de la instalación.*

![Figura 11.6.22](../img/fase1/30-11/11-copias/22-files01-instalacion-correcta.png)

*Figura 11.6.22. Instalación de la característica completada.*

#### Paso 6. Copia puntual de DATOS (F:) (FILES01)

Para disponer de una primera copia válida, la lanzamos a mano desde la consola de Copias de seguridad de Windows Server, en Copia de seguridad local, con estas opciones:

1. Hacer copia de seguridad una vez, con opciones diferentes y tipo personalizado.
2. Elemento a copiar: el volumen DATOS (F:).
3. Destino: carpeta compartida remota `\\BACKUP\copias`, con control de acceso Heredar y las credenciales de `cibernova\svc_backup`.

La copia usa VSS (instantáneas de volumen, que permiten copiar ficheros aunque estén en uso) y termina correctamente con 123,75 MB. El resultado es un fichero .vhdx (disco virtual) dentro de `F:\copias\WindowsImageBackup\FILES01\Backup 2026-11-30 175426`.

![Figura 11.6.23](../img/fase1/30-11/11-copias/23-files01-consola-wbadmin.png)

*Figura 11.6.23. Consola de Copias de seguridad de Windows Server, en Copia de seguridad local.*

![Figura 11.6.24](../img/fase1/30-11/11-copias/24-files01-copia-unica-opciones.png)

*Figura 11.6.24. Hacer copia de seguridad una vez, con la opción de opciones diferentes.*

![Figura 11.6.25](../img/fase1/30-11/11-copias/25-files01-configuracion-personalizada.png)

*Figura 11.6.25. Tipo de copia personalizada.*

![Figura 11.6.26](../img/fase1/30-11/11-copias/26-files01-elemento-datos-F.png)

*Figura 11.6.26. Selección del volumen DATOS (F:).*

![Figura 11.6.27](../img/fase1/30-11/11-copias/27-files01-elementos-seleccionados.png)

*Figura 11.6.27. Elementos incluidos en la copia.*

![Figura 11.6.28](../img/fase1/30-11/11-copias/28-files01-destino-carpeta-remota.png)

*Figura 11.6.28. Destino en carpeta compartida remota.*

![Figura 11.6.29](../img/fase1/30-11/11-copias/29-files01-confirmacion-copia.jpg)

*Figura 11.6.29. Confirmación de la copia antes de lanzarla.*

![Figura 11.6.30](../img/fase1/30-11/11-copias/30-files01-progreso-copia.png)

*Figura 11.6.30. Progreso de la copia.*

![Figura 11.6.31](../img/fase1/30-11/11-copias/31-files01-copia-completada.png)

*Figura 11.6.31. Copia completada, con 123,75 MB transferidos.*

![Figura 11.6.32](../img/fase1/30-11/11-copias/32-files01-ultima-copia-correcta.png)

*Figura 11.6.32. Última copia correcta el 30/11/2026 a las 18:54.*

#### Paso 7. Prueba de restauración (FILES01)

Una copia solo sirve si se puede recuperar, así que borramos `Empresa\Comun\Intercambio\prueba-restauracion.txt` y abrimos el asistente de recuperación. En él indicamos este servidor, la fecha de la copia, las credenciales de svc\_backup y la recuperación de archivos y carpetas. El fichero borrado pasó por la papelera de reciclaje de F:, pero lo recuperamos desde la copia.

![Figura 11.6.33](../img/fase1/30-11/11-copias/33-files01-fichero-prueba-antes.png)

*Figura 11.6.33. Fichero prueba-restauracion.txt en la carpeta Intercambio antes de borrarlo.*

![Figura 11.6.34](../img/fase1/30-11/11-copias/34-files01-fichero-borrado.png)

*Figura 11.6.34. La carpeta Intercambio vacía después de borrar el fichero.*

![Figura 11.6.35](../img/fase1/30-11/11-copias/35-files01-recuperar-introduccion.png)

*Figura 11.6.35. Asistente de recuperación, con la copia guardada en este servidor.*

![Figura 11.6.36](../img/fase1/30-11/11-copias/36-files01-recuperar-fecha.png)

*Figura 11.6.36. Selección de la fecha de la copia.*

![Figura 11.6.37](../img/fase1/30-11/11-copias/37-files01-recuperar-credenciales.png)

*Figura 11.6.37. Petición de credenciales para acceder a la carpeta compartida.*

![Figura 11.6.38](../img/fase1/30-11/11-copias/38-files01-recuperar-archivos-carpetas.png)

*Figura 11.6.38. Tipo de recuperación: archivos y carpetas.*

#### Problema P48. Acceso denegado al examinar la copia

Al ir a elegir el fichero, el asistente respondió que no podía examinar DATOS (F:) por acceso denegado. La causa es que, para leer la copia, Windows monta el .vhdx desde el recurso compartido con la cuenta de equipo FILES01$ y con la del administrador que ha iniciado sesión, no con svc\_backup. Por eso dimos lectura, en el recurso compartido y en NTFS, a CIBERNOVA\\FILES01$ y a Admins. del dominio, y volvimos a abrir el asistente. Esa corrección solo añade permisos de lectura.

![Figura 11.6.39](../img/fase1/30-11/11-copias/39-files01-problema-acceso-denegado.png)

*Figura 11.6.39. Error al examinar la copia: acceso denegado en DATOS (F:).*

Con ese acceso ya pudimos examinar la copia, así que seleccionamos el fichero y lo restauramos en su ubicación original, con la opción de crear copias si ya existe y restaurando las ACL (las listas que indican quién puede acceder). La recuperación terminó correctamente, con 1 KB de 1 KB.

![Figura 11.6.40](../img/fase1/30-11/11-copias/40-files01-recuperar-seleccion-fichero.png)

*Figura 11.6.40. Selección del fichero que se va a recuperar.*

![Figura 11.6.41](../img/fase1/30-11/11-copias/41-files01-recuperar-opciones.png)

*Figura 11.6.41. Opciones de recuperación: ubicación original, crear copias y restaurar los permisos (ACL).*

![Figura 11.6.42](../img/fase1/30-11/11-copias/42-files01-recuperar-confirmacion.png)

*Figura 11.6.42. Confirmación de la recuperación.*

![Figura 11.6.43](../img/fase1/30-11/11-copias/43-files01-recuperacion-completada.png)

*Figura 11.6.43. Recuperación completada, con 1 KB de 1 KB.*

![Figura 11.6.44](../img/fase1/30-11/11-copias/44-files01-fichero-restaurado.png)

*Figura 11.6.44. El fichero de nuevo en la carpeta Intercambio.*

Así, el fichero volvió a la carpeta Intercambio con su contenido original y con los permisos de G\_Adm\_Sistemas, DL\_Comun\_Intercambio\_I, SYSTEM y Administradores. La figura 11.6.44 solo muestra que el fichero está de nuevo en la carpeta.

#### Limitaciones de esta copia

Para no dar por resuelto más de lo que hay, estas son las limitaciones que quedan:

- Al guardar en una carpeta compartida remota, Windows Server Backup conserva solo la última versión, y de momento la copia no está programada.
- El destino es un disco virtual en el almacenamiento local-lvm del mismo host Proxmox, así que un fallo del host afectaría a los datos y a la copia.
- La consola noVNC (el acceso a la VM desde el navegador) no envía bien las mayúsculas ni los símbolos, por eso usamos nombres en minúsculas y escribimos las rutas de red y las contraseñas desde el teclado del aula.

### 11.7 Pruebas del Anexo I (01/12)

**Qué se nos pedía**

El Anexo I fija 15 pruebas de verificación para demostrar que los permisos, los perfiles, el horario de los becarios, las cuotas y la auditoría funcionan tal como se diseñaron. Son el criterio de éxito de la Fase 1 y cada una tiene que quedar con su evidencia. Las 15 están en la tabla «Resultados» de este apartado, con la prueba, el usuario, el resultado y las figuras de cada una.

**Qué hicimos**

Pasamos las 15 pruebas y todas dieron el resultado esperado. Las que dependen de iniciar sesión (perfil móvil, perfil obligatorio y horario) las hicimos entrando realmente en el puesto CN-PC01. Las de permisos, cuota y auditoría las hicimos en FILES01 con la identidad de cada usuario, y además las confirmamos en las consolas de Windows con una captura por prueba.

**Cómo las hicimos**

- *Inicio de sesión real en CN-PC01.* Las pruebas 9, 10 y 11 solo tienen sentido si el usuario entra en un equipo, así que las hicimos así. También comprobamos con nerea.ruiz que Windows obliga a cambiar la contraseña inicial en el primer inicio de sesión.
- *Identidad de cada usuario en FILES01.* El problema: probar 15 casos iniciando sesión como cada usuario es lento y, con los becarios, imposible fuera de su horario. Para las pruebas de permisos y cuotas (1 a 8 y 12 a 15) usamos el script `pruebas-permisos.ps1`. Desde una cuenta de sistema, el script abre una sesión S4U (Service for User: Windows crea el token de un usuario del dominio sin pedir su contraseña) y hace cada operación con ese token. Así, Windows la evalúa con los grupos G\_ y DL\_ reales del usuario, las ACL NTFS y las cuotas FSRM. Como no cuenta como inicio de sesión interactivo, también funciona fuera de horario, y por eso pudimos probar con nerea.ruiz por la tarde.
- *Comprobación en la interfaz gráfica.* Cada resultado de permisos lo confirmamos en FILES01 con la pestaña Acceso efectivo (Propiedades → Seguridad → Opciones avanzadas), que calcula los permisos reales de un usuario sumando sus grupos y los permisos del recurso compartido. La cuota la vimos en el Administrador de recursos del servidor de archivos (FSRM) y la auditoría, en el Visor de eventos, filtrando el evento 4663 (acceso a un objeto).

Con este método no se ve ABE (Access-Based Enumeration, que oculta las carpetas a quien no puede abrirlas) desde el Explorador de un cliente. Lo damos por comprobado con el mismo criterio que usa ABE: si el usuario no puede abrir la carpeta, no la ve al listar `\\cibernova.local\empresa`.

**Qué comprueban las pruebas.**&#32;

Son 15 comprobaciones de que, una vez montado, el sistema se comporta como se diseñó: que cada usuario puede hacer en las carpetas lo que le corresponde por sus grupos y nada más, que funcionan los perfiles, el horario de los becarios y la cuota, y que los accesos a información sensible quedan registrados. Cada prueba se hace con un usuario concreto y se compara lo que puede hacer con lo que pide el Anexo I.

![las 15 pruebas del Anexo I agrupadas por lo que comprueban](../diagramas/pruebas-anexo-i-grupos-fase1.png)

*Figura 11.7.0.1.* Las 15 pruebas agrupadas por lo que comprueban, con el usuario y el resultado de cada una. Es una versión más gráfica de la [tabla Resultados](#117-pruebas-del-anexo-i-0112), que tiene el mismo contenido con todo el detalle.

Cada bloque del esquema es un tipo de prueba. Las de permisos (1 a 8, 13 y 14) miran qué puede hacer cada usuario en una carpeta: crear, escribir, borrar o ni siquiera entrar. Las de perfiles (9 y 10) y la de horario (11) obligan a iniciar sesión de verdad en un equipo. La de cuota (12) comprueba el límite de espacio de una carpeta personal, y la de auditoría (15), que un acceso a información sensible queda registrado. Las 15 dieron el resultado esperado; el detalle y las figuras de cada una están en la tabla «Resultados».

![tres ejemplos de las pruebas del Anexo I: usuario, G_, DL_ y carpeta](../diagramas/pruebas-anexo-i-agdlp-fase1.png)

*Figura 11.7.0.2.* Cómo llega el permiso al usuario en las pruebas 2, 1 y 4 (AGDLP). La fila de abajo del esquema recuerda la prueba 3: eva.marquez no está en esos G\_ y no ve Sanitario.

**Cómo funciona.**

Los permisos no se dan a los usuarios, sino a grupos. El usuario es miembro de un grupo global G\_ (por ejemplo, el de su departamento); ese G\_ está dentro de un grupo de dominio local DL\_, y es al DL\_ al que se le da el permiso sobre la carpeta, con un nivel concreto (lectura, modificar…). Lo que puede hacer un usuario sale de sumar los permisos de los DL\_ que contienen sus G\_. Por eso, en la prueba 2 adrian.campos puede usar Presupuestos pero no entrar en Facturacion, en la 1 nerea.ruiz puede crear en Becarios pero no borrar en Codigo, y en la 4 daniel.carrasco puede crear en Sanitario y Financiero: cada resultado sale de los grupos del usuario, no de permisos puestos a él. La pestaña Acceso efectivo hace esa misma suma y por eso nos sirve para comprobarlo. Si alguien cambia de puesto, basta con cambiarlo de G\_, sin tocar las carpetas.

**Resultados**

| # | Prueba | Usuario | Resultado | Figuras |
| --- | --- | --- | --- | --- |
| 1 | La becaria no borra en Codigo y sí crea en Becarios | nerea.ruiz | Borrar en Desarrollo\\Codigo: denegado. Crear en Desarrollo\\Becarios: permitido | 11.7.2 y 11.7.3 |
| 2 | Solo ve Presupuestos en Administración | adrian.campos | Facturacion: denegado. Presupuestos: permitido | 11.7.4 y 11.7.5 |
| 3 | No ve el proyecto sanitario | eva.marquez | Proyectos\\Sanitario: denegado | 11.7.6 |
| 4 | Crea en los dos proyectos | daniel.carrasco | Crear en Sanitario y en Financiero: permitido | 11.7.7 y 11.7.8 |
| 5 | No ve Nóminas | irene.moreno | RRHH\\Nominas: denegado | 11.7.9 |
| 6 | Abre Nóminas sin poder guardar | rosa.martinez | Leer: permitido. Guardar cambios: denegado | 11.7.10 |
| 7 | Buzón: cada uno ve solo lo suyo | adrian.campos y eva.marquez | Los dos dejan su fichero; cada uno abre el suyo, pero no el del otro | 11.7.11 |
| 8 | Intercambio: no se borra lo ajeno | adrian.campos y eva.marquez | Adrián crea un fichero; Eva lo lee, pero no lo puede borrar | 11.7.12 |
| 9 | Perfil móvil | javier.lozano | El fichero prueba9.txt del escritorio aparece en F:\\Perfiles\\javier.lozano.V6\\Desktop al cerrar sesión | 11.7.13 y 11.7.14 |
| 10 | Perfil obligatorio | recepcion.bcn | El fondo cambiado a rojo vuelve al original en el siguiente inicio; NTUSER.MAN no cambia de fecha | 11.7.15 a 11.7.17 |
| 11 | Becario fuera de horario | izan.moreno | Inicio de sesión rechazado a las 16:48 de un martes por restricción de horario | 11.7.18 y 11.7.19 |
| 12 | Cuota de becario de 500 MB | nerea.ruiz | Copia de 600 MB rechazada por falta de espacio; límite FSRM de 500 MB | 11.7.20 |
| 13 | Marketing no modifica Comercial | hugo.pascual | Crear en Departamentos\\Comercial: denegado | 11.7.21 |
| 14 | Homónimos: no ve la carpeta de la otra | marta.vidalr | Personales\\marta.vidal: denegado. Personales\\marta.vidalr: permitido | 11.7.22 |
| 15 | Registro de accesos a Sanitario | daniel.carrasco | Evento 4663 a las 17:07:32 con su usuario y el fichero de Sanitario | 11.7.23 y 11.7.24 |

En todas las pantallas de Acceso efectivo, Control total sale denegado con «Acceso limitado por: Compartir, Permisos de archivo». Es lo esperado, porque ningún usuario normal tiene control total ni en el recurso compartido ni en NTFS.

**Incidencias y otros cambios**

Durante las pruebas aparecieron tres incidencias, anotadas como P49, P50 y P51 en la [sección 12](#12-problemas-encontrados-y-soluciones): el horario de los becarios también bloquea el cambio de contraseña, algunos símbolos de las contraseñas iniciales no pasan por la consola de Proxmox y New-Item -Force pide más permisos de los necesarios. Para poder escribirlas en la consola, restablecimos las contraseñas de izan.moreno, nerea.ruiz, javier.lozano y recepcion.bcn.

Además, pusimos a auditor.ext la fecha de caducidad del 1/7/2027, cuando acaba la Fase 3 (sigue deshabilitada hasta que empiece la auditoría), y en CN-PC01 deshabilitamos la cuenta local que quedaba de la instalación.

**Para qué es auditor.ext.**&#32;

Es la cuenta del auditor externo, una persona ajena a la empresa. La creamos junto con las demás cuentas especiales para tenerla lista cuando llegue la Fase 3 (seguridad y auditoría), de modo que el auditor entre con una cuenta propia y no con la de un empleado. Pertenece a su propio grupo, `G_Auditores_Ext`, que solo tiene acceso a algunas carpetas (por ejemplo, de Sistemas y de Legal). Nace deshabilitada: se habilitará cuando empiece la auditoría y, si nadie se acuerda de cerrarla al acabar, caduca sola el 1/7/2027.

**Ficheros de prueba que quedan en FILES01**

Al hacer las pruebas se crearon en FILES01 estos ficheros, y el perfil de javier.lozano se guardó en F:\\Perfiles. Los hemos dejado a propósito para poder enseñarlos tal cual en la demostración; cuando ya no hagan falta, los borraremos.

| Prueba | Fichero | Carpeta |
| --- | --- | --- |
| 1 | `prueba-p1-codigo.txt` | `Desarrollo\Codigo` |
| 1 | `prueba-p1-nerea.txt` | `Desarrollo\Becarios` |
| 4 | `prueba-p4-daniel.txt` | `Proyectos\Sanitario` |
| 4 | `prueba-p4-daniel.txt` | `Proyectos\Financiero` |
| 6 | `prueba-p6-nomina.txt` | `RRHH\Nominas` |
| 7 | `buzon-adrian.txt` y `buzon-eva.txt` | `RRHH\Buzon_Documentacion` |
| 8 | `intercambio-adrian.txt` | `Comun\Intercambio` |
| 9 | perfil de javier.lozano (`javier.lozano.V6`) | `F:\Perfiles` |
| 15 | `prueba-p15-sanitario.txt` | `Proyectos\Sanitario` |

**Capturas**

Las figuras siguientes son las capturas de cada prueba, en el mismo orden que la tabla «[Resultados](#117-pruebas-del-anexo-i-0112)». En las de permisos se ve la pestaña Acceso efectivo del usuario sobre la carpeta, con lo que puede hacer y lo que tiene denegado. Las de perfiles y horario (9 a 11) son pantallas de CN-PC01, la de cuota (12) es del Administrador de recursos del servidor de archivos (FSRM) y la de auditoría (15), del Visor de eventos. La primera, [la 11.7.1](#117-pruebas-del-anexo-i-0112), no es una prueba: es el primer inicio de sesión de nerea.ruiz, donde Windows le obliga a poner una contraseña nueva.

Están en `docs/img/fase1/01-12/pruebas-anexo-i` y el script, en `scripts/pruebas-permisos.ps1`. Cada fichero lleva en el nombre el número de la prueba.

![Figura 11.7.1](../img/fase1/01-12/pruebas-anexo-i/01-nerea-ruiz-primer-inicio-cambio-contrasena.png)

*Figura 11.7.1. Primer inicio de sesión de nerea.ruiz en CN-PC01: Windows obliga a poner una contraseña nueva.*

![Figura 11.7.2](../img/fase1/01-12/pruebas-anexo-i/02-prueba01-nerea-ruiz-codigo-lectura.png)

*Figura 11.7.2. Prueba 1. Acceso efectivo de nerea.ruiz en Desarrollo\\Codigo: solo lectura; crear, escribir y eliminar, denegados.*

![Figura 11.7.3](../img/fase1/01-12/pruebas-anexo-i/03-prueba01-nerea-ruiz-becarios-modificar.png)

*Figura 11.7.3. Prueba 1. Acceso efectivo de nerea.ruiz en Desarrollo\\Becarios: crear, escribir y eliminar permitidos (Modificar).*

![Figura 11.7.4](../img/fase1/01-12/pruebas-anexo-i/04-prueba02-adrian-campos-facturacion-denegado.png)

*Figura 11.7.4. Prueba 2. Acceso efectivo de adrian.campos en Administracion\\Facturacion: todo denegado.*

![Figura 11.7.5](../img/fase1/01-12/pruebas-anexo-i/05-prueba02-adrian-campos-presupuestos-modificar.png)

*Figura 11.7.5. Prueba 2. Acceso efectivo de adrian.campos en Administracion\\Presupuestos: lectura y escritura permitidas.*

![Figura 11.7.6](../img/fase1/01-12/pruebas-anexo-i/06-prueba03-eva-marquez-sanitario-denegado.png)

*Figura 11.7.6. Prueba 3. Acceso efectivo de eva.marquez en Proyectos\\Sanitario: todo denegado.*

![Figura 11.7.7](../img/fase1/01-12/pruebas-anexo-i/07-prueba04-daniel-carrasco-sanitario.png)

*Figura 11.7.7. Prueba 4. Acceso efectivo de daniel.carrasco en Sanitario: crear y escribir permitidos.*

![Figura 11.7.8](../img/fase1/01-12/pruebas-anexo-i/08-prueba04-daniel-carrasco-financiero.png)

*Figura 11.7.8. Prueba 4. Acceso efectivo de daniel.carrasco en Financiero: crear y escribir permitidos.*

![Figura 11.7.9](../img/fase1/01-12/pruebas-anexo-i/09-prueba05-irene-moreno-nominas-denegado.png)

*Figura 11.7.9. Prueba 5. Acceso efectivo de irene.moreno en RRHH\\Nominas: todo denegado.*

![Figura 11.7.10](../img/fase1/01-12/pruebas-anexo-i/10-prueba06-rosa-martinez-nominas-lectura.png)

*Figura 11.7.10. Prueba 6. Acceso efectivo de rosa.martinez en Nominas: leer permitido; escribir y eliminar, denegados.*

![Figura 11.7.11](../img/fase1/01-12/pruebas-anexo-i/11-prueba07-eva-marquez-buzon-denegado.png)

*Figura 11.7.11. Prueba 7. Acceso efectivo de eva.marquez sobre buzon-adrian.txt, cuyo propietario es Adrián Campos: todo denegado, incluida la lectura.*

![Figura 11.7.12](../img/fase1/01-12/pruebas-anexo-i/12-prueba08-eva-marquez-intercambio-lectura.png)

*Figura 11.7.12. Prueba 8. Acceso efectivo de eva.marquez sobre intercambio-adrian.txt: leer permitido; escribir y eliminar, denegados.*

![Figura 11.7.13](../img/fase1/01-12/pruebas-anexo-i/13-prueba09-javier-lozano-primer-inicio.png)

*Figura 11.7.13. Prueba 9. Primer inicio de sesión de javier.lozano en CN-PC01: «Se cambió su contraseña».*

![Figura 11.7.14](../img/fase1/01-12/pruebas-anexo-i/14-prueba09-javier-lozano-escritorio.png)

*Figura 11.7.14. Prueba 9. Escritorio de javier.lozano con prueba9.txt antes de cerrar sesión.*

![Figura 11.7.15](../img/fase1/01-12/pruebas-anexo-i/15-prueba10-recepcion-fondo-original.png)

*Figura 11.7.15. Prueba 10. Primer inicio de sesión de recepcion.bcn con el fondo original.*

![Figura 11.7.16](../img/fase1/01-12/pruebas-anexo-i/16-prueba10-recepcion-fondo-rojo.png)

*Figura 11.7.16. Prueba 10. Fondo cambiado a rojo liso antes de cerrar sesión.*

![Figura 11.7.17](../img/fase1/01-12/pruebas-anexo-i/17-prueba10-recepcion-fondo-no-conservado.png)

*Figura 11.7.17. Prueba 10. Segundo inicio de sesión: vuelve el fondo original y el cambio no se ha guardado.*

![Figura 11.7.18](../img/fase1/01-12/pruebas-anexo-i/18-prueba11-izan-moreno-fuera-de-horario.png)

*Figura 11.7.18. Prueba 11. izan.moreno fuera de horario: «Tu cuenta tiene restricciones de tiempo que no te dejan iniciar la sesión ahora».*

![Figura 11.7.19](../img/fase1/01-12/pruebas-anexo-i/19-prueba11-izan-moreno-consola-proxmox.jpg)

*Figura 11.7.19. Prueba 11. El mismo aviso visto en la consola de la VM 115 (PC01) en Proxmox.*

![Figura 11.7.20](../img/fase1/01-12/pruebas-anexo-i/20-prueba12-cuota-nerea-ruiz-500mb.png)

*Figura 11.7.20. Prueba 12. Cuota de F:\\Empresa\\Personales\\nerea.ruiz en FSRM: límite de 500 MB con la plantilla CN-Personal-500MB.*

![Figura 11.7.21](../img/fase1/01-12/pruebas-anexo-i/21-prueba13-hugo-pascual-comercial-lectura.png)

*Figura 11.7.21. Prueba 13. Acceso efectivo de hugo.pascual en Departamentos\\Comercial: leer permitido; crear y escribir, denegados.*

![Figura 11.7.22](../img/fase1/01-12/pruebas-anexo-i/22-prueba14-marta-vidal-personal-denegado.png)

*Figura 11.7.22. Prueba 14. Acceso efectivo de marta.vidalr (Marta Vidal Rey) en Personales\\marta.vidal: todo denegado.*

![Figura 11.7.23](../img/fase1/01-12/pruebas-anexo-i/23-prueba15-evento-4663-cuenta.png)

*Figura 11.7.23. Prueba 15. Evento 4663 del 01/12/2026 a las 17:07:32 con la cuenta CIBERNOVA\\daniel.carrasco.*

![Figura 11.7.24](../img/fase1/01-12/pruebas-anexo-i/24-prueba15-evento-4663-objeto.png)

*Figura 11.7.24. Prueba 15. El mismo evento: objeto F:\\Empresa\\Proyectos\\Sanitario\\prueba-p15-sanitario.txt.*

### 11.8 Revisión final de los servicios (02/12)

**Qué se nos pedía**

La Fase 1 se entrega con los servicios mínimos funcionando y con evidencias de que funcionan. Antes de la entrega del 04/12 teníamos que asegurarnos de que todo seguía en pie después de los últimos cambios.

**Qué hicimos**

Antes de la entrega comprobamos que los servicios mínimos responden, corregimos la hora y SSSD de las Linux del dominio y repetimos la prueba 10 con la configuración nueva de recepcion.bcn. Todo dio el resultado esperado. Lo que se hizo en Checkmk ese día está en la [sección 10](#10-monitorización-con-checkmk). Al final del día repasamos además todos los servidores, solo leyendo y sin cambiar nada, frente a los requisitos de la Fase 1 (verificación completa, más abajo).

**Servicios comprobados**

| Servicio | Resultado | Captura |
| --- | --- | --- |
| Web (WEB01 y WEB02) | Nginx activo y HTTP 200 en los dos; mismo contenido en los dos; usuario deploy solo SFTP (/usr/sbin/nologin, raíz /var/www/cibernova); cron de WEB01 a WEB02 con rsync cada 5 minutos | 01 |
| MariaDB (DB01 y DB02) | DB01 principal (read\_only=0) y DB02 réplica (read\_only=1), misma posición GTID (0-1-8), Slave\_IO\_Running y Slave\_SQL\_Running en Yes, 0 s de retraso y sin errores | 02 |

La hora es importante porque el dominio usa Kerberos, que rechaza inicios de sesión si el reloj de un equipo se desvía unos minutos del de los controladores de dominio. Por eso las Linux tienen que sincronizarse con ellos.

Esa sincronización se hace con NTP (Network Time Protocol), el protocolo que usan los equipos para ajustar la hora: DC01 la toma de un servidor NTP de Internet (es.pool.ntp.org) y las Linux la toman de DC01.

**Hora de las Linux del dominio (DB01, DB02 y CMK).**&#32;

Las tres máquinas no sincronizaban la hora: su servicio de hora (systemd-timesyncd) rechazaba a los controladores de dominio porque estos anuncian un margen de error mayor que el límite de fábrica (5 s). Subimos ese límite a 30 s (`RootDistanceMaxSec=30`) y ahora las tres sincronizan con dc01.cibernova.local (P53, captura 03).

SSSD es el servicio que permite a las Linux del dominio reconocer a los usuarios y grupos de Active Directory. Checkmk marcaba como fallidos tres servicios auxiliares de SSSD (sus «sockets») que no hacen falta, porque SSSD ya hace ese trabajo por su cuenta y los dos se estorbaban al arrancar. Los desactivamos en las tres máquinas y dejamos el cambio en el playbook de Ansible para que no vuelva a pasar. SSSD sigue funcionando: no queda ningún servicio fallido y los grupos del dominio se siguen reconociendo (por ejemplo, g\_adm\_sistemas devuelve las 6 cuentas adm; P54, captura 04).

**Prueba 10 repetida.**&#32;

Como ese día limitamos recepcion.bcn a CN-PC01 y le pusimos una contraseña nueva ([apartado 11.4](#114-alta-de-usuarios-grupos-y-permisos-2411)), repetimos la prueba 10 para comprobar que todo seguía funcionando:

| Paso | Resultado | Captura |
| --- | --- | --- |
| Inicio de sesión de recepcion.bcn en CN-PC01 con la contraseña nueva | Correcto: al ser el equipo permitido, no aparece el aviso de restricción de equipo | 18 |
| Sesión iniciada | Configuración muestra Recepción Barcelona (recepcion.bcn@cibernova.local) | 19 |
| Cambio en el perfil | Se aplica otro tema de Windows (modo oscuro con otro fondo) | 20 y 21 |
| Cerrar sesión y volver a entrar | Windows vuelve a preparar el perfil (*Preparando todo para ti*), como en un primer inicio, porque el perfil obligatorio se carga de nuevo desde el servidor | 22 |
| Escritorio tras volver a entrar | Tema claro por defecto: el tema oscuro aplicado antes no se ha conservado | 23 |

El fondo de escritorio cambia entre inicios porque el tema por defecto usa *Windows destacado*, que pone una imagen distinta cada vez. Lo que demuestra la prueba es que vuelve el tema claro por defecto y desaparece el oscuro. Resultado: prueba 10 superada también con recepcion.bcn limitada a CN-PC01.

**Verificación completa de la infraestructura.**&#32;

Para cerrar la Fase 1 repasamos todos los servidores frente a lo que pide el enunciado. Lo hicimos desde la VM Ansible con playbooks que solo consultan (no cambian nada) y desde Checkmk. Todo dio el resultado esperado; solo quedan dos avisos menores de dcdiag que no afectan al servicio.

| Bloque | Qué comprobamos | Resultado | Figura |
| --- | --- | --- | --- |
| Red, cortafuegos y Proxmox | Todas las IP responden. La puerta de enlace 192.168.40.1 contesta con la MAC virtual de CARP (00:00:5e:00:01:28), es decir, la responde la VIP de FW01 y FW02. Hay salida a internet. Proxmox VE 9.2.2, con el orden de arranque FW → DC01 → DC02 → DHCP → FILES y BACKUP → Ansible y CMK → WEB y DB, 73 de 125 GB de RAM en uso y la hora sincronizada con chrony (estrato 2) | Correcto | 11.8.14 y 11.8.15 |
| Web, SFTP y rsync | WEB01 y WEB02 responden HTTP 200 desde la VLAN 40 y sirven el mismo contenido (mismo md5). El usuario deploy está enjaulado en SFTP. El rsync de cada 5 minutos se ejecutó 6 veces en la última media hora | Correcto | 11.8.14 y 11.8.15 |
| Bases de datos | MariaDB con binlog en DB01 y DB02, réplica en la posición GTID 0-1-8 en las dos y 0 s de retraso. Usuarios cibernova\_web@192.168.100.% y repl@192.168.40.41. WEB01 llega al puerto 3306 de las dos | Correcto | 11.8.14 y 11.8.15 |
| Linux en el dominio | DB01, DB02 y CMK unidos a cibernova.local, sudo solo para G\_Adm\_Sistemas, SSH sin contraseña, DNS en DC01 y DC02 y ninguna unidad fallida. | Correcto | 11.8.14 y 11.8.15 |
| Active Directory | • Dominio: nivel funcional Windows Server 2025, DC01 con los roles FSMO y los dos DC como catálogo global. DNS integrado en AD.<br>• Usuarios: 89 activos, todos con H: (Barcelona 65, Madrid 13, Valencia 11); 16 con perfil móvil y 6 cuentas adm.<br>• Casos especiales: recepcion.bcn limitada a CN-PC01 con perfil obligatorio; auditor.ext deshabilitada y con caducidad el 01/07/2027; los becarios también caducan el 01/07/2027.<br>• Grupos: 28 G\_ y 62 DL\_, todos con el ámbito correcto y ninguno vacío.<br>• Contraseñas: 12 caracteres, complejidad, historial de 10, 90 días y bloqueo a los 5 intentos durante 15 minutos; 15 caracteres para G\_Sistemas, G\_Direccion y G\_Adm\_Sistemas (PSO).<br>• GPO vinculadas: CN-U-Unidades, CN-U-Redireccion y CN-C-Puestos.<br>• Salud del AD: dcdiag con 28 pruebas superadas en cada DC, SYSVOL normal en los dos y repadmin sin errores. | Correcto, con 2 avisos menores (debajo) | 11.8.16 a 11.8.18 |
| DHCP | El DHCP reparte las direcciones de la 192.168.50.20 a la 250, y las presta durante 8 días. Con cada dirección entrega la puerta de enlace (192.168.50.1), los DNS (DC01 y DC02) y el dominio (cibernova.local). Los dos servidores DHCP se reparten el trabajo al 50 % (conmutación por error en equilibrio de carga) y, si uno falla, el otro atiende a todos; el estado es Normal. CN-PC01 ya ha recibido su dirección: 192.168.50.135. | Correcto | 11.8.17 |
| Ficheros | El recurso empresa del espacio DFS está en los dos servidores con enumeración basada en acceso, igual que Perfiles$ en FILES01. F: tiene 99,4 GB libres de 100 GB. DFS-R de la carpeta Empresa en estado normal, con conexiones en los dos sentidos. 89 cuotas FSRM (65 de 2 GB, 20 de 5 GB y 4 de 500 MB) con aviso al 90 %. Auditoría en Nominas, Expedientes y Sanitario, con un evento 4663 registrado ese mismo día. Herencia cortada en Intercambio, Comite\_Seguridad, Nominas y las carpetas personales | Correcto | 11.8.19 y 11.8.21 |
| Copias | Última copia correcta de FILES01 el 30/11 . F:\\copias de BACKUP con 19 ficheros (111,2 MB), herencia cortada, Modificar para G\_Svc\_Backup y Control total para G\_Adm\_Sistemas, además de SYSTEM y Administradores y lectura para Admins. del dominio y la cuenta de equipo de FILES01 | Correcto | 11.8.20 y 11.8.21 |
| Los 7 Windows Server | IP fija, puerta de enlace .40.1, DNS cruzados, en el dominio y con WinRM, el agente de Checkmk y el agente QEMU en marcha. Son versiones de evaluación con 164 a 171 días restantes | Correcto (la licencia, en 16.3) | 11.8.20 |
| Monitorización | 16 equipos en UP, 463 servicios en OK y 3 avisos conocidos ([sección 10](#10-monitorización-con-checkmk)) | Correcto | 10.8 a 10.14 |

Los dos avisos menores de dcdiag:

- **DC01, prueba DFSREvent.** Esta prueba de dcdiag revisa si el registro de eventos de Windows tiene errores de replicación (la copia automática de la carpeta SYSVOL entre los dos controladores de dominio). En DC01 salieron dos avisos, los eventos 5008 y 5014, que significan que DC01 no conseguía comunicarse con DC02. Pasó al arrancar: DC02 se enciende un poco después que DC01 y, durante ese rato, DC01 no lo encuentra. No es un problema real: una vez encendidos los dos, SYSVOL está en estado normal en ambos.
- **DC02, prueba SystemLog.** Esta prueba de dcdiag busca errores recientes en el registro de eventos del sistema. En DC02 salió un aviso, el evento 19 del KDC (el componente del controlador que gestiona las contraseñas y los inicios de sesión con Kerberos): alguien intentó iniciar sesión con una tarjeta inteligente (una tarjeta física con certificado) y el servidor no tenía el certificado necesario para ese tipo de inicio de sesión (PKINIT). Como en CiberNova no usamos tarjetas inteligentes, el aviso no afecta al funcionamiento.

![Figura 11.8.1](../img/fase1/02-12/11-revision-servicios/01-web01-web02-nginx-sftp-rsync.png)

*Figura 11.8.1.* WEB01 y WEB02: Nginx activo y HTTP 200, el usuario deploy con /usr/sbin/nologin y el cron de rsync de WEB01 a WEB02. Archivo: [`01-web01-web02-nginx-sftp-rsync.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/11-revision-servicios/01-web01-web02-nginx-sftp-rsync.png)

![Figura 11.8.2](../img/fase1/02-12/11-revision-servicios/02-mariadb-replica-db01-db02.png)

*Figura 11.8.2.* Réplica de MariaDB: DB01 principal (read\_only 0) y DB02 réplica (read\_only 1), la misma posición GTID y 0 s de retraso. Archivo: [`02-mariadb-replica-db01-db02.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/11-revision-servicios/02-mariadb-replica-db01-db02.png)

![Figura 11.8.3](../img/fase1/02-12/11-revision-servicios/03-linux-hora-sincronizada-dc.png)

*Figura 11.8.3.* DB01, DB02 y CMK sincronizados con dc01.cibernova.local, con RootDistanceMaxSec=30. Archivo: [`03-linux-hora-sincronizada-dc.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/11-revision-servicios/03-linux-hora-sincronizada-dc.png)

![Figura 11.8.4](../img/fase1/02-12/11-revision-servicios/04-linux-sssd-sin-sockets-fallidos.png)

*Figura 11.8.4.* SSSD activo, los tres sockets desactivados y ninguna unidad fallida; el grupo g\_adm\_sistemas sigue resolviendo sus 6 cuentas. Archivo: [`04-linux-sssd-sin-sockets-fallidos.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/11-revision-servicios/04-linux-sssd-sin-sockets-fallidos.png)

![Figura 11.8.5](../img/fase1/02-12/11-revision-servicios/07-diff-linux-01-dominio-y-config-alta.png)

*Figura 11.8.5.* Cambios en linux-01-dominio.yml (tarea de los sockets de SSSD) y en config-alta.psd1 (CN-PC01 para recepción y caducidad de auditor.ext). Archivo: [`07-diff-linux-01-dominio-y-config-alta.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/11-revision-servicios/07-diff-linux-01-dominio-y-config-alta.png)

![Figura 11.8.6](../img/fase1/02-12/11-revision-servicios/09-dc01-alta-segunda-pasada-recepcion-auditor-credenciales.png)

*Figura 11.8.6.* Segunda pasada del alta: 0 cambios, 0 avisos y 0 errores; recepcion.bcn limitada a CN-PC01, auditor.ext deshabilitada y ningún fichero en la carpeta de credenciales de DC01. Las fechas salen como mes/día/año. Archivo: [`09-dc01-alta-segunda-pasada-recepcion-auditor-credenciales.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/11-revision-servicios/09-dc01-alta-segunda-pasada-recepcion-auditor-credenciales.png)

![Figura 11.8.7](../img/fase1/02-12/11-prueba-10/18-prueba10-recepcion-escritorio-inicial.jpg)

*Figura 11.8.7.* Prueba 10: recepcion.bcn entra en CN-PC01 con la contraseña nueva. Archivo: [`18-prueba10-recepcion-escritorio-inicial.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/11-prueba-10/18-prueba10-recepcion-escritorio-inicial.jpg)

![Figura 11.8.8](../img/fase1/02-12/11-prueba-10/19-prueba10-sesion-recepcion-bcn.png)

*Figura 11.8.8.* Prueba 10: Configuración muestra la sesión de Recepción Barcelona. Archivo: [`19-prueba10-sesion-recepcion-bcn.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/11-prueba-10/19-prueba10-sesion-recepcion-bcn.png)

![Figura 11.8.9](../img/fase1/02-12/11-prueba-10/20-prueba10-cambio-de-tema.png)

*Figura 11.8.9.* Prueba 10: cambiamos el tema de Windows. Archivo: [`20-prueba10-cambio-de-tema.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/11-prueba-10/20-prueba10-cambio-de-tema.png)

![Figura 11.8.10](../img/fase1/02-12/11-prueba-10/21-prueba10-tema-aplicado-antes-de-cerrar-sesion.png)

*Figura 11.8.10.* Prueba 10: el tema oscuro aplicado, antes de cerrar sesión. Archivo: [`21-prueba10-tema-aplicado-antes-de-cerrar-sesion.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/11-prueba-10/21-prueba10-tema-aplicado-antes-de-cerrar-sesion.png)

![Figura 11.8.11](../img/fase1/02-12/11-prueba-10/22-prueba10-segundo-inicio-preparando-perfil.jpg)

*Figura 11.8.11.* Prueba 10: al volver a entrar, Windows prepara otra vez el perfil, porque el obligatorio se carga de nuevo desde el servidor. Archivo: [`22-prueba10-segundo-inicio-preparando-perfil.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/11-prueba-10/22-prueba10-segundo-inicio-preparando-perfil.jpg)

![Figura 11.8.12](../img/fase1/02-12/11-prueba-10/23-prueba10-tema-no-conservado.png)

*Figura 11.8.12.* Prueba 10: vuelve el tema claro por defecto; el cambio no se ha guardado. Archivo: [`23-prueba10-tema-no-conservado.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/11-prueba-10/23-prueba10-tema-no-conservado.png)

![Figura 11.8.13](../img/fase1/02-12/11-verificacion-final/14-proxmox-vms-almacenamiento-snapshots.jpg)

*Figura 11.8.13.* Estado de proxmoxAB: 16 VMs en marcha, local-lvm al 18,5 %, local al 33,9 % y los 22 snapshots pre-\* que quedan. Archivo: [`14-proxmox-vms-almacenamiento-snapshots.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/11-verificacion-final/14-proxmox-vms-almacenamiento-snapshots.jpg)

![Figura 11.8.14](../img/fase1/02-12/11-verificacion-final/31-verificacion-linux-red-proxmox.jpg)

*Figura 11.8.14.* Verificación de las Linux, la web, las bases de datos, Checkmk, la red y Proxmox (incluye pveversion y el orden de arranque). Archivo: [`31-verificacion-linux-red-proxmox.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/11-verificacion-final/31-verificacion-linux-red-proxmox.jpg)

![Figura 11.8.15](../img/fase1/02-12/11-verificacion-final/32-verificacion-rsync-bd-hora-proxmox-dns.png)

*Figura 11.8.15.* Verificación del rsync, el acceso de WEB01 al 3306 de las bases de datos, la hora de Proxmox y el DNS de las Linux. Archivo: [`32-verificacion-rsync-bd-hora-proxmox-dns.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/11-verificacion-final/32-verificacion-rsync-bd-hora-proxmox-dns.png)

![Figura 11.8.16](../img/fase1/02-12/11-verificacion-final/33-verificacion-dc01-ad-usuarios-politicas-gpo.jpg)

*Figura 11.8.16.* Verificación de Active Directory desde DC01: dominio, OU, usuarios, grupos, directivas, becarios, cuentas especiales y GPO. Archivo: [`33-verificacion-dc01-ad-usuarios-politicas-gpo.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/11-verificacion-final/33-verificacion-dc01-ad-usuarios-politicas-gpo.jpg)

![Figura 11.8.17](../img/fase1/02-12/11-verificacion-final/34-verificacion-dc02-dhcp01-dhcp02.png)

*Figura 11.8.17.* Verificación de DC02 y de DHCP01 y DHCP02: ámbito, opciones, concesión de CN-PC01 y conmutación por error en estado Normal. Archivo: [`34-verificacion-dc02-dhcp01-dhcp02.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/11-verificacion-final/34-verificacion-dc02-dhcp01-dhcp02.png)

![Figura 11.8.18](../img/fase1/02-12/11-verificacion-final/35-verificacion-dcdiag-sysvol-replicacion.png)

*Figura 11.8.18.* dcdiag, SYSVOL y repadmin en los dos DC, con los dos avisos menores. Archivo: [`35-verificacion-dcdiag-sysvol-replicacion.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/11-verificacion-final/35-verificacion-dcdiag-sysvol-replicacion.png)

![Figura 11.8.19](../img/fase1/02-12/11-verificacion-final/36-verificacion-files-estructura-auditoria-herencia.png)

*Figura 11.8.19.* FILES01: estructura de Empresa, auditoría en Nominas, Expedientes y Sanitario, herencia cortada y eventos de la copia. Archivo: [`36-verificacion-files-estructura-auditoria-herencia.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/11-verificacion-final/36-verificacion-files-estructura-auditoria-herencia.png)

![Figura 11.8.20](../img/fase1/02-12/11-verificacion-final/37-verificacion-backup-y-estado-windows.png)

*Figura 11.8.20.* BACKUP (contenido y permisos de la carpeta copias) y estado común de los 7 Windows Server, con los días de licencia de evaluación. Archivo: [`37-verificacion-backup-y-estado-windows.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/11-verificacion-final/37-verificacion-backup-y-estado-windows.png)

![Figura 11.8.21](../img/fase1/02-12/11-verificacion-final/38-verificacion-files-recursos-dfs-fsrm-dc02.png)

*Figura 11.8.21.* FILES01 y FILES02: recursos con ABE, espacio libre, DFS-R, cuotas FSRM y último evento 4663; y el evento 19 del KDC en DC02. Archivo: [`38-verificacion-files-recursos-dfs-fsrm-dc02.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/02-12/11-verificacion-final/38-verificacion-files-recursos-dfs-fsrm-dc02.png)

### 11.9 Pruebas de redundancia, GPO de inicio de sesión y movimientos de personal (03/12)

**Qué se nos pedía**

Antes de la entrega del 04/12 quedaban dos cosas: demostrar que los servicios duplicados aguantan la caída del servidor principal (criterio de cierre de S4) y cerrar dos apartados del Anexo I que no estaban hechos: que las cuentas adm. y de servicio no inicien sesión donde no deben (ap. 5) y el script de movimientos de personal (ap. 11).

**Qué hicimos**

Apagamos uno a uno WEB01, DB01 y FILES01 y paramos el DHCP de DHCP01: en los cuatro casos el otro servidor siguió dando servicio y todo volvió solo a la normalidad. Creamos dos GPO que impiden el inicio de sesión de las cuentas adm. en los puestos y de las cuentas de servicio en cualquier equipo, y dejamos el script de movimientos copiado en DC01 y simulado, sin aplicar. Todas las comprobaciones de las pruebas se hicieron desde el Shell del nodo proxmoxAB, con el agente QEMU (qm guest exec) y con qm shutdown (apagado ordenado, no corte de corriente).

**Prueba de redundancia (A1)**

| Servicio | Se apaga | Sigue el servicio | Resultado | Vuelta a la normalidad |
| --- | --- | --- | --- | --- |
| Web | WEB01 (VM 103) a las 15:14:55 | WEB02 (VM 105) | Las 5 peticiones a www.cibernova.local desde CN-ANSIBLE01 dan HTTP 200, servidas por 192.168.100.31 | WEB01 responde a los 21 s de arrancar (15:16:34) |
| Base de datos | DB01 (VM 106) a las 15:17:04 | DB02 (VM 107) | DB02 acepta conexiones en el 3306 y sirve la tabla cibernova.prueba\_replica en solo lectura; la réplica queda en Connecting, reintentando cada 60 s | La réplica se reanuda sola a las 15:19:10, mismo GTID 0-1-8 y 0 s de retraso |
| Ficheros | FILES01 (VM 108) a las 15:20:28 | FILES02 (VM 109) | \\\\cibernova.local\\empresa se sigue listando desde DC02; dfsutil cache referral muestra FILES01 con conexión perdida (0xc000020c) y FILES02 ACTIVE | A las 15:26:32, DFS-R en estado 4 (normal) y los dos destinos Online |

DB02 no se promociona a principal (DT45): con DB01 caída los datos siguen disponibles para consulta y las escrituras esperan a que vuelva DB01. El «Acceso denegado» de la captura de ficheros es al listar Comun con la cuenta de equipo DC02$, que no tiene permiso NTFS en esa carpeta: lo que importa es que el cliente DFS ya trabajaba contra FILES02.

**Conmutación del DHCP a través del relay (A4)**

Cliente: la VM 120 (cliente-prueba, VLAN 50), porque el agente QEMU de CN-PC01 no arranca (P47). Qué servidor responde se comprobó con el registro de auditoría del DHCP (DhcpSrvLog-Jue.log), Get-DhcpServerv4Failover y Get-DhcpServerv4Lease en cada servidor.

| Paso | Hora | Resultado |
| --- | --- | --- |
| Estado inicial | 15:31 | DHCP en marcha en los dos y failover CN-DHCP01-DHCP02 en Normal; el cliente tenía 192.168.50.20 de DHCP01 |
| Se para el DHCP de DHCP01 | 15:32:16 | net stop dhcpserver → STOPPED |
| Se reinicia el cliente | 15:32:26 | qm reboot 120: libera la IP al apagarse y la pide al arrancar |
| El cliente pide IP sin DHCP01 | 15:32:48 | DHCP02 registra Liberar y Renovar de 192.168.50.20 y pasa a CommunicationInterrupted; en DHCP01, ningún evento |
| El cliente tiene red | 15:34 | ping 192.168.50.20 desde proxmoxAB: 3/3 |
| Se arranca el DHCP de DHCP01 | 15:35 | El failover vuelve a Normal en los dos |

**GPO de inicio de sesión (Anexo I, ap. 5)**

El Anexo pide que las cuentas adm. no se usen para iniciar sesión en los equipos de usuarios y que las cuentas de servicio no tengan inicio de sesión interactivo. Lo resolvimos con un grupo y dos GPO (DT43):

| Elemento | Configuración |
| --- | --- |
| Grupo G\_Cuentas\_Servicio (global, seguridad, en Grupos\\Globales) | svc\_backup, svc\_bbdd, svc\_ia (deshabilitada hasta la Fase 2) y svc\_web |
| GPO CN-C-Puestos-Sin-Admin, vinculada a la OU Equipos (Puestos y Recepcion) | Denegar el inicio de sesión local: Invitados, G\_Cuentas\_Servicio y G\_Adm\_Sistemas. Denegar inicio de sesión a través de Servicios de Escritorio remoto: G\_Cuentas\_Servicio y G\_Adm\_Sistemas |
| GPO CN-C-Servicio-Sin-Inicio, vinculada a la OU Servidores y a Domain Controllers (por encima de Default Domain Controllers Policy) | Denegar el inicio de sesión local: G\_Cuentas\_Servicio e Invitados. Denegar inicio de sesión a través de Servicios de Escritorio remoto: G\_Cuentas\_Servicio. Las cuentas adm. sí pueden entrar en los servidores |

Comprobación: en PC01, tras gpupdate /force, una cuenta adm. recibe «El método de inicio de sesión que intentas usar no está permitido» y javier.lozano entra con normalidad; en DC01, tras gpupdate /force, secpol.msc muestra las dos directivas aplicadas. Invitados se mantiene en la lista porque es el valor por defecto de Windows y la directiva sustituye la lista completa. No afecta a la copia (svc\_backup accede por red) ni a Ansible (WinRM), y CIBERNOVA\\Administrador no está en esos grupos, así que sigue sirviendo de acceso de emergencia. A partir de ahora los puestos se administran en remoto o con el Administrador local.

**Movimientos de personal (Anexo I, ap. 11)**

El script scripts/movimientos-personal.ps1 lee scripts/datos/movimientos.csv con los cuatro movimientos del Anexo y llama a alta-usuarios.ps1, que ahora respeta los movimientos ya hechos gracias a la marca \[Mx\] en Notas (commit 649d69f; procedimiento en docs/movimientos-personal.md):

| Id | Movimiento | Qué hace el script |
| --- | --- | --- |
| M1 | Baja de ricardo.benito | Anota los grupos que tenía, deshabilita la cuenta, la saca de G\_Soporte y G\_Sede\_Barcelona, la mueve a OU=Bajas y la protege contra el borrado. jorge.prieto puede consultar su carpeta personal hasta el 02/01/2027 (30 días) y una tarea programada en FILES01 le quita el acceso el 03/01/2027 |
| M2 | yolanda.vera de Desarrollo a Soporte | La mueve a la OU Soporte, cambia el departamento y los grupos y baja la cuota de 5 GB a 2 GB en FILES01 y FILES02 |
| M3 | Alta de lidia.ortega | Consultora en Consultoría (Madrid), con G\_Proyecto\_Financiero; carpeta personal con cuota de 2 GB |
| M4 | kevin.lopez deja de ser becario | Pasa a Desarrollador júnior: sin caducidad ni horario, fuera de G\_Becarios\_Desarrollo, en G\_Desarrollo y con cuota de 5 GB |

Pasos del 03/12:

1. VM Ansible: ad-05-usuarios.yml -e simular=true copia los tres ficheros nuevos a DC01; el alta da 0 cambios, 0 avisos y 0 errores, así que el cambio en alta-usuarios.ps1 no afecta a lo ya aplicado.
2. DC01 (PowerShell como CIBERNOVA\\Administrador): .\\movimientos-personal.ps1 muestra los cuatro en Pendiente.
3. DC01: .\\movimientos-personal.ps1 -Id M1,M2,M3,M4 -WhatIf → 16 cambios simulados, 0 avisos y 0 errores; las cuotas se leen en FILES01 y FILES02 y los cuatro siguen en Pendiente. Log: C:\\CiberNova\\logs\\movimientos-personal-20261203-162110.log.

Se aplicarán cuando lo indique el profesorado, uno a uno, primero con -WhatIf y después sin él (DT44). Se lanzan desde el escritorio de DC01 porque desde Ansible la conexión a FILES01 falla por el doble salto (P64).

**Otros cambios del día**

- nerea.ruiz e izan.moreno vuelven a tener «El usuario debe cambiar la contraseña en el siguiente inicio de sesión» (se les había quitado para las pruebas del 01/12); la caducidad del 30/06/2027 se ve en la pestaña Cuenta.
- Escritorio remoto activado en DC01 desde la consola de Proxmox, con NLA (DT47, P63). Acceso desde el PC del aula: ssh -F NUL -N -L 33891:192.168.40.10:3389 root@192.168.202.7 y mstsc /v:localhost:33891.
- La VM 120 se mantiene como cliente de pruebas de la VLAN 50 (DT48 y sección 8).
- Diagramas del Anexo I (ou-cibernova-fase1 y anidamiento-grupos-fase1) hechos con Graphviz a partir del estado real de AD; pendientes de subir a docs/diagramas/.
- Capturas que faltaban (A5): pveversion (pve-manager 9.2.2, kernel 7.0.2-6-pve), qm config 115 (PC01 a las 15:38: 2 vCPU, 4 GB, TPM 2.0, UEFI, VLAN 50; la RAM pasó después a 8 GB), configuración efectiva de sshd para deploy en WEB01 y WEB02 (internal-sftp, chroot en /var/www, shell nologin) y los permisos del fichero restaurado el 30/11. Faltan la conexión SFTP real y la consola DFS.

Las capturas del día están debajo (figuras 11.9.1 a 11.9.46).

![Figura 11.9.1](../img/fase1/03-12/a1-redundancia/01-web-estado-inicial.png)

*Figura 11.9.1.* A1, web, estado inicial (15:14): WEB01 y WEB02 con HTTP 200 y www.cibernova.local resolviendo a las dos IP. Archivo: [`01-web-estado-inicial.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/a1-redundancia/01-web-estado-inicial.png)

![Figura 11.9.2](../img/fase1/03-12/a1-redundancia/02-web01-apagada-web02-responde.png)

*Figura 11.9.2.* WEB01 apagada: 192.168.100.30 no contesta y las 5 peticiones a www.cibernova.local las sirve WEB02 (192.168.100.31). Archivo: [`02-web01-apagada-web02-responde.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/a1-redundancia/02-web01-apagada-web02-responde.png)

![Figura 11.9.3](../img/fase1/03-12/a1-redundancia/03-proxmox-web01-parada.jpg)

*Figura 11.9.3.* Proxmox con la VM 103 (WEB01) parada y el resto en marcha. Archivo: [`03-proxmox-web01-parada.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/a1-redundancia/03-proxmox-web01-parada.jpg)

![Figura 11.9.4](../img/fase1/03-12/a1-redundancia/04-web01-encendida-de-nuevo.png)

*Figura 11.9.4.* WEB01 encendida de nuevo: las dos responden con HTTP 200. Archivo: [`04-web01-encendida-de-nuevo.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/a1-redundancia/04-web01-encendida-de-nuevo.png)

![Figura 11.9.5](../img/fase1/03-12/a1-redundancia/05-bbdd-estado-inicial.png)

*Figura 11.9.5.* A1, base de datos, estado inicial: DB02 en solo lectura, GTID 0-1-8 y réplica sin retraso. Archivo: [`05-bbdd-estado-inicial.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/a1-redundancia/05-bbdd-estado-inicial.png)

![Figura 11.9.6](../img/fase1/03-12/a1-redundancia/06-db01-apagada-db02-responde.png)

*Figura 11.9.6.* DB01 apagada: DB02 acepta conexiones en el 3306 y sirve la tabla cibernova.prueba\_replica; la réplica queda en Connecting. Archivo: [`06-db01-apagada-db02-responde.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/a1-redundancia/06-db01-apagada-db02-responde.png)

![Figura 11.9.7](../img/fase1/03-12/a1-redundancia/07-db01-encendida-replica-reanudada.png)

*Figura 11.9.7.* DB01 encendida: la réplica se reanuda sola, con el mismo GTID y 0 s de retraso. Archivo: [`07-db01-encendida-replica-reanudada.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/a1-redundancia/07-db01-encendida-replica-reanudada.png)

![Figura 11.9.8](../img/fase1/03-12/a1-redundancia/08-ficheros-estado-inicial.png)

*Figura 11.9.8.* A1, ficheros, estado inicial: el espacio de nombres \\\\cibernova.local\\empresa con FILES01 y FILES02 Online. Archivo: [`08-ficheros-estado-inicial.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/a1-redundancia/08-ficheros-estado-inicial.png)

![Figura 11.9.9](../img/fase1/03-12/a1-redundancia/09-files01-apagada-dfs-pasa-a-files02.png)

*Figura 11.9.9.* FILES01 apagada: el espacio de nombres se sigue listando y dfsutil cache referral muestra FILES02 como destino activo. Archivo: [`09-files01-apagada-dfs-pasa-a-files02.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/a1-redundancia/09-files01-apagada-dfs-pasa-a-files02.png)

![Figura 11.9.10](../img/fase1/03-12/a1-redundancia/10-files01-encendida-dfsr-normal.png)

*Figura 11.9.10.* FILES01 encendida: DFS-R en estado 4 (normal) y los dos destinos Online. Archivo: [`10-files01-encendida-dfsr-normal.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/a1-redundancia/10-files01-encendida-dfsr-normal.png)

![Figura 11.9.11](../img/fase1/03-12/a1-redundancia/11-proxmox-todo-en-marcha-final.jpg)

*Figura 11.9.11.* Estado final en Proxmox: las VMs de servicio en marcha. Archivo: [`11-proxmox-todo-en-marcha-final.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/a1-redundancia/11-proxmox-todo-en-marcha-final.jpg)

![Figura 11.9.12](../img/fase1/03-12/a4-relay-dhcp/01-dhcp-estado-inicial.png)

*Figura 11.9.12.* A4, estado inicial: DHCP en marcha en los dos servidores, failover en Normal y el cliente con 192.168.50.20 de DHCP01. Archivo: [`01-dhcp-estado-inicial.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/a4-relay-dhcp/01-dhcp-estado-inicial.png)

![Figura 11.9.13](../img/fase1/03-12/a4-relay-dhcp/02-dhcp01-servicio-parado-reinicio-cliente.png)

*Figura 11.9.13.* Se para el servicio DHCP de DHCP01 y se reinicia la VM 120. Archivo: [`02-dhcp01-servicio-parado-reinicio-cliente.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/a4-relay-dhcp/02-dhcp01-servicio-parado-reinicio-cliente.png)

![Figura 11.9.14](../img/fase1/03-12/a4-relay-dhcp/03-dhcp01-parado-dhcp02-renueva-cliente.jpg)

*Figura 11.9.14.* Con DHCP01 parado, DHCP02 registra Liberar y Renovar de 192.168.50.20 y pasa a CommunicationInterrupted. Archivo: [`03-dhcp01-parado-dhcp02-renueva-cliente.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/a4-relay-dhcp/03-dhcp01-parado-dhcp02-renueva-cliente.jpg)

![Figura 11.9.15](../img/fase1/03-12/a4-relay-dhcp/04-cliente-responde-ping.png)

*Figura 11.9.15.* La VM 120 responde al ping desde proxmoxAB (3/3). Archivo: [`04-cliente-responde-ping.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/a4-relay-dhcp/04-cliente-responde-ping.png)

![Figura 11.9.16](../img/fase1/03-12/a4-relay-dhcp/05-dhcp01-arrancado-failover-normal.png)

*Figura 11.9.16.* DHCP01 arrancado de nuevo: el failover vuelve a Normal en los dos. Archivo: [`05-dhcp01-arrancado-failover-normal.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/a4-relay-dhcp/05-dhcp01-arrancado-failover-normal.png)

![Figura 11.9.17](../img/fase1/03-12/gpo/gpo-01-grupo-cuentas-servicio.png)

*Figura 11.9.17.* Grupo G\_Cuentas\_Servicio en Grupos\\Globales. Archivo: [`gpo-01-grupo-cuentas-servicio.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/gpo/gpo-01-grupo-cuentas-servicio.png)

![Figura 11.9.18](../img/fase1/03-12/gpo/gpo-01a-seleccion-cuentas-servicio.png)

*Figura 11.9.18.* Selección de las cuatro cuentas svc\_ como miembros de G\_Cuentas\_Servicio. Archivo: [`gpo-01a-seleccion-cuentas-servicio.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/gpo/gpo-01a-seleccion-cuentas-servicio.png)

![Figura 11.9.19](../img/fase1/03-12/gpo/gpo-02a-nuevo-gpo-puestos.png)

*Figura 11.9.19.* Creación de la GPO CN-C-Puestos-Sin-Admin. Archivo: [`gpo-02a-nuevo-gpo-puestos.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/gpo/gpo-02a-nuevo-gpo-puestos.png)

![Figura 11.9.20](../img/fase1/03-12/gpo/gpo-02-puestos-derechos.png)

*Figura 11.9.20.* Derechos de usuario de CN-C-Puestos-Sin-Admin: denegar inicio local y por Escritorio remoto. Archivo: [`gpo-02-puestos-derechos.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/gpo/gpo-02-puestos-derechos.png)

![Figura 11.9.21](../img/fase1/03-12/gpo/gpo-03-servidores-ambito.png)

*Figura 11.9.21.* Ámbito de CN-C-Servicio-Sin-Inicio: vínculos a Servidores y Domain Controllers. Archivo: [`gpo-03-servidores-ambito.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/gpo/gpo-03-servidores-ambito.png)

![Figura 11.9.22](../img/fase1/03-12/gpo/gpo-03a-servidores-denegar-local.png)

*Figura 11.9.22.* CN-C-Servicio-Sin-Inicio: «Denegar el inicio de sesión local» con G\_Cuentas\_Servicio e Invitados. Archivo: [`gpo-03a-servidores-denegar-local.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/gpo/gpo-03a-servidores-denegar-local.png)

![Figura 11.9.23](../img/fase1/03-12/gpo/gpo-03b-servidores-denegar-rdp.png)

*Figura 11.9.23.* CN-C-Servicio-Sin-Inicio: «Denegar inicio de sesión a través de Servicios de Escritorio remoto» con G\_Cuentas\_Servicio. Archivo: [`gpo-03b-servidores-denegar-rdp.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/gpo/gpo-03b-servidores-denegar-rdp.png)

![Figura 11.9.24](../img/fase1/03-12/gpo/gpo-03c-domain-controllers-vinculos.png)

*Figura 11.9.24.* Domain Controllers antes de reordenar: Default Domain Controllers Policy en el orden 1 y CN-C-Servicio-Sin-Inicio en el 2. Archivo: [`gpo-03c-domain-controllers-vinculos.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/gpo/gpo-03c-domain-controllers-vinculos.png)

![Figura 11.9.25](../img/fase1/03-12/gpo/gpo-03d-domain-controllers-orden.png)

*Figura 11.9.25.* Domain Controllers después de reordenar: CN-C-Servicio-Sin-Inicio por encima de Default Domain Controllers Policy. Archivo: [`gpo-03d-domain-controllers-orden.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/gpo/gpo-03d-domain-controllers-orden.png)

![Figura 11.9.26](../img/fase1/03-12/gpo/gpo-03e-servidores-derechos.png)

*Figura 11.9.26.* Resumen de los derechos configurados en CN-C-Servicio-Sin-Inicio. Archivo: [`gpo-03e-servidores-derechos.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/gpo/gpo-03e-servidores-derechos.png)

![Figura 11.9.27](../img/fase1/03-12/gpo/gpo-04-pc01-gpupdate.png)

*Figura 11.9.27.* PC01: gpupdate /force. Archivo: [`gpo-04-pc01-gpupdate.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/gpo/gpo-04-pc01-gpupdate.png)

![Figura 11.9.28](../img/fase1/03-12/gpo/gpo-05-pc01-adm-denegado.png)

*Figura 11.9.28.* PC01: una cuenta adm. recibe «El método de inicio de sesión que intentas usar no está permitido». Archivo: [`gpo-05-pc01-adm-denegado.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/gpo/gpo-05-pc01-adm-denegado.png)

![Figura 11.9.29](../img/fase1/03-12/gpo/gpo-06-pc01-usuario-normal-ok.png)

*Figura 11.9.29.* PC01: javier.lozano inicia sesión con normalidad. Archivo: [`gpo-06-pc01-usuario-normal-ok.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/gpo/gpo-06-pc01-usuario-normal-ok.png)

![Figura 11.9.30](../img/fase1/03-12/gpo/gpo-07-dc01-gpupdate.png)

*Figura 11.9.30.* DC01: gpupdate /force. Archivo: [`gpo-07-dc01-gpupdate.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/gpo/gpo-07-dc01-gpupdate.png)

![Figura 11.9.31](../img/fase1/03-12/gpo/gpo-08-dc01-secpol-derechos.png)

*Figura 11.9.31.* DC01: secpol.msc con las dos directivas de denegación aplicadas. Archivo: [`gpo-08-dc01-secpol-derechos.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/gpo/gpo-08-dc01-secpol-derechos.png)

![Figura 11.9.32](../img/fase1/03-12/movimientos/02-movimientos-estado-inicial.png)

*Figura 11.9.32.* DC01: .\\movimientos-personal.ps1 muestra M1 a M4 en Pendiente. Archivo: [`02-movimientos-estado-inicial.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/movimientos/02-movimientos-estado-inicial.png)

![Figura 11.9.33](../img/fase1/03-12/movimientos/03-movimientos-simulacion.png)

*Figura 11.9.33.* DC01: simulación con -WhatIf de M1 a M4: 16 cambios, 0 avisos y 0 errores. Archivo: [`03-movimientos-simulacion.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/movimientos/03-movimientos-simulacion.png)

![Figura 11.9.34](../img/fase1/03-12/anexo-i/01-izan-moreno-cambio-contrasena-reactivado.png)

*Figura 11.9.34.* izan.moreno: cambio de contraseña obligatorio reactivado y caducidad el 30/06/2027. Archivo: [`01-izan-moreno-cambio-contrasena-reactivado.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/anexo-i/01-izan-moreno-cambio-contrasena-reactivado.png)

![Figura 11.9.35](../img/fase1/03-12/anexo-i/02-nerea-ruiz-cambio-contrasena-reactivado.png)

*Figura 11.9.35.* nerea.ruiz: cambio de contraseña obligatorio reactivado y caducidad el 30/06/2027. Archivo: [`02-nerea-ruiz-cambio-contrasena-reactivado.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/anexo-i/02-nerea-ruiz-cambio-contrasena-reactivado.png)

![Figura 11.9.36](../img/fase1/03-12/a5-capturas/01-pveversion-qm-config-115.png)

*Figura 11.9.36.* pveversion (pve-manager 9.2.2) y qm config 115: PC01 a las 15:38 con 2 núcleos, 4096 MB, UEFI, TPM 2.0 y red en la VLAN 50 (después de esta captura la RAM pasó a 8192 MB). Archivo: [`01-pveversion-qm-config-115.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/a5-capturas/01-pveversion-qm-config-115.png)

![Figura 11.9.37](../img/fase1/03-12/a5-capturas/02-sftp-config-deploy-web01-web02.png)

*Figura 11.9.37.* Configuración efectiva de sshd para deploy en WEB01 y WEB02: internal-sftp, chroot en /var/www y shell nologin. Archivo: [`02-sftp-config-deploy-web01-web02.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/a5-capturas/02-sftp-config-deploy-web01-web02.png)

![Figura 11.9.38](../img/fase1/03-12/a5-capturas/03-permisos-fichero-recuperado.png)

*Figura 11.9.38.* Permisos de prueba-restauracion.txt tras la restauración del 30/11, heredados de Intercambio. Archivo: [`03-permisos-fichero-recuperado.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/a5-capturas/03-permisos-fichero-recuperado.png)

**Pruebas 7 y 12 con nueva evidencia, copia de MariaDB e informes de las GPO**

El mismo 03/12 repetimos con nueva evidencia dos pruebas del Anexo I y dejamos programada la copia de la base de datos:

| Qué | Resultado | Figuras |
| --- | --- | --- |
| Prueba 7: buzón de documentación de RRHH | luis.alvarez y ester.guillen dejan cada uno un justificante en `RRHH\Buzon_Documentacion`; cada uno ve solo el suyo y Ester no puede abrir el de Luis | 11.9.39 a 11.9.41 |
| Prueba 12: aviso al 90 % de la cuota | Con 460 MB en la carpeta de `nerea.ruiz` (cuota de 500 MB), FSRM registra en FILES01 el evento 12325 «Cuota al 90 %» | 11.9.42 y 11.9.43 |
| Copia de MariaDB | Volcado de la base `cibernova` con `mariadb-dump --single-transaction` desde DB02, la réplica, para no cargar el primario; `/etc/cron.d/copia-mariadb` la repite cada día a las 02:30 y borra las de más de 7 días | 11.9.44 y 11.9.45 |
| Restauración de la copia | Restaurada en una base aparte: la fila de `cibernova.prueba_replica` es la misma en la tabla original y en la restaurada | 11.9.46 |
| Informes de las GPO | Exportados desde GPMC los informes HTML de CN-C-Puestos-Sin-Admin y CN-C-Servicio-Sin-Inicio, en [`docs/configuracion/gpo/`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/tree/main/docs/configuracion/gpo) | — |

El 04/12 la tarea de la copia pasó a estar gestionada con Ansible y se borró el fichero de 460 MB de la prueba 12 (apartado 11.10).

![Buzón de documentación visto por luis.alvarez](../img/fase1/03-12/anexo-i/p07-01-luis-buzon-solo-su-fichero.png)

*Figura 11.9.39.* Prueba 7: luis.alvarez ve en el buzón solo su `justificante-luis.txt`. Archivo: [`p07-01-luis-buzon-solo-su-fichero.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/anexo-i/p07-01-luis-buzon-solo-su-fichero.png)

![ester.guillen no puede abrir el fichero de Luis](../img/fase1/03-12/anexo-i/p07-02-ester-abrir-fichero-luis-denegado.png)

*Figura 11.9.40.* Prueba 7: ester.guillen no puede abrir el justificante de Luis. Archivo: [`p07-02-ester-abrir-fichero-luis-denegado.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/anexo-i/p07-02-ester-abrir-fichero-luis-denegado.png)

![Buzón de documentación visto por ester.guillen](../img/fase1/03-12/anexo-i/p07-03-ester-buzon-solo-su-fichero.png)

*Figura 11.9.41.* Prueba 7: ester.guillen ve en el buzón solo su `justificante-ester.txt`. Archivo: [`p07-03-ester-buzon-solo-su-fichero.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/anexo-i/p07-03-ester-buzon-solo-su-fichero.png)

![Cuota de nerea.ruiz al 92 %](../img/fase1/03-12/anexo-i/p12-01-fsrm-cuota-500mb-nerea-92-por-ciento.png)

*Figura 11.9.42.* Prueba 12: la carpeta de nerea.ruiz al 92 % de su cuota de 500 MB (plantilla CN-Personal-500MB). Archivo: [`p12-01-fsrm-cuota-500mb-nerea-92-por-ciento.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/anexo-i/p12-01-fsrm-cuota-500mb-nerea-92-por-ciento.png)

![Evento 12325 de aviso al 90 % de la cuota](../img/fase1/03-12/anexo-i/p12-02-visor-eventos-12325-aviso-90-por-ciento.png)

*Figura 11.9.43.* Prueba 12: evento 12325 de SRMSVC en FILES01, «Cuota al 90 %» con 460 MB de 500 MB. Archivo: [`p12-02-visor-eventos-12325-aviso-90-por-ciento.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/anexo-i/p12-02-visor-eventos-12325-aviso-90-por-ciento.png)

![Volcado de MariaDB en DB02](../img/fase1/03-12/bbdd/bbdd-01-mariadb-dump-db02.png)

*Figura 11.9.44.* Volcado de la base cibernova en DB02: `cibernova-2026-12-03.sql.gz` en `/var/backups/mariadb`. Archivo: [`bbdd-01-mariadb-dump-db02.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/bbdd/bbdd-01-mariadb-dump-db02.png)

![Tarea programada de la copia de MariaDB](../img/fase1/03-12/bbdd/bbdd-02-cron-copia-mariadb-db02.png)

*Figura 11.9.45.* Tarea programada `/etc/cron.d/copia-mariadb`: cada día a las 02:30, con borrado de las copias de más de 7 días. Archivo: [`bbdd-02-cron-copia-mariadb-db02.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/bbdd/bbdd-02-cron-copia-mariadb-db02.png)

![Fila de prueba igual en la tabla original y en la restaurada](../img/fase1/03-12/bbdd/bbdd-03-comprobacion-copia-restaurada.png)

*Figura 11.9.46.* La fila de prueba (id 1, cn-db01, 2026-11-24 15:24:33) es igual en la tabla original y en la restaurada. Archivo: [`bbdd-03-comprobacion-copia-restaurada.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/bbdd/bbdd-03-comprobacion-copia-restaurada.png)

### 11.10 Cierre de la Fase 1 (04/12)

**Qué se nos pedía**

El 04/12 era la entrega de la Fase 1: documentación y servidores. Quedaban la publicación real de la web por SFTP, la restauración cronometrada de las copias con su RTO y RPO, la consola DFS, la comprobación de los 44 permisos del Anexo I contra el servidor y dejar el repositorio sin secretos y cerrado.

**Qué hicimos**

Publicamos la web corporativa por SFTP y comprobamos que WEB02 la replica. Dejamos una sola contraseña DSRM en el vault y en los dos DC, y pasamos la administración de los Linux a la cuenta local `cnadmin`. Medimos una restauración de ficheros (37,8 s), activamos el cifrado SMB en las copias y comparamos la matriz P-01 a P-44 con las ACL reales de FILES01. El repositorio quedó cerrado con la etiqueta `fase1-entrega-2026-12-04`.

**Web corporativa publicada por SFTP**

La página es estática (`index.html` y `estilos.css`, en la carpeta [`web/`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/tree/main/web) del repositorio, con su README) y no usa recursos externos ni base de datos (DT46).

| Comprobación | Resultado | Figura |
| --- | --- | --- |
| Subida con `deploy` | `put index.html` (5.670 bytes) y `put estilos.css` (4.819 bytes) en `/cibernova` | 11.10.1 |
| WEB01 y WEB02 sirven la página | La misma página en los dos, por túnel SSH (`localhost:8081` y `localhost:8082`) | 11.10.2 y 11.10.3 |
| Jaula | `deploy` solo ve `cibernova`, `html` y `lost+found`: su raíz es `/var/www` | 11.10.4 y 11.10.5 |
| Sin shell | `ssh deploy@…` responde «This service allows sftp connections only.» | 11.10.6 |
| Sincronización | Los md5 de `index.html` y `estilos.css` son iguales en 192.168.100.30 y .31 | 11.10.7 |

**Credenciales y cuenta de administración de los Linux**

1. DSRM: en el vault había dos líneas `vault_dsrm_password` (P65). Dejamos una y fijamos esa contraseña con `ntdsutil` (`set dsrm password`) en DC01 y DC02 (figuras 11.10.8 a 11.10.10).
2. Vault: el fichero empieza por `$ANSIBLE_VAULT;1.1;AES256` y `ansible-vault view` solo enseña los nombres de las variables (figura 11.10.11). En la PR #31 se completaron las variables que faltaban; la lista y para qué sirve cada una están en el manual de operación, apartado 7.
3. Contraseñas iniciales: `C:\CiberNova\credenciales` ya no existe en DC01 (figura 11.10.12).
4. Cuenta `cnadmin` (DT49): Ansible entra en WEB01, WEB02, DB01, DB02 y CMK con la cuenta local `cnadmin`, por clave SSH y con sudo. También existe en la VM Ansible. La cuenta personal `alex` queda bloqueada y caducada en esos cinco servidores, y el inventario usa `ansible_user=cnadmin` (figuras 11.10.13 a 11.10.16).

**Copias: cifrado, restauración medida, RTO y RPO**

El recurso `copias` de BACKUP (`F:\copias`) tiene activado el cifrado SMB (`EncryptData = True`), así que las copias no viajan en claro (figura 11.10.17). En FILES01 restauramos con `wbadmin` la carpeta `F:\Empresa` de la copia del 30/11/2026 18:54 en `C:\Temp\restaurado`, sin tocar los datos reales: 135 elementos recuperados, 0 con errores, en **37,8 s** (figuras 11.10.18 y 11.10.19).

Ese tiempo incluye escribir las credenciales que pide `wbadmin`, y la copia del 30/11 tenía casi solo la estructura (133 carpetas y 1 fichero de 81 bytes). Demuestra que el procedimiento funciona, no es el RTO que tendríamos con los datos reales de 89 empleados.

| Servicio | Mecanismo | RPO | RTO | Cómo se ha obtenido |
| --- | --- | --- | --- | --- |
| Active Directory | DC01 y DC02 replicando | Casi 0 | Inmediato: el otro DC sigue autenticando | Diseño |
| DHCP | Failover 50/50 entre DHCP01 y DHCP02 | 0 | Inmediato | Diseño; conmutación probada el 03/12 (apartado 11.9) |
| Ficheros (alta disponibilidad) | DFS-N con FILES01 y FILES02 y DFS-R | Minutos (lo que tarde DFS-R) | Inmediato | Probado el 03/12 (apartado 11.9) |
| Ficheros (copia) | Copia de Windows Server de F: en `\\BACKUP\copias` | Desde la última copia manual (30/11 18:54) | 37,8 s para `F:\Empresa` | Medido el 04/12 |
| Web | WEB01 y WEB02, DNS round-robin y rsync | 5 min | Inmediato para quien no tenga la IP caída en caché (TTL de 5 min) | Diseño; probado el 03/12 |
| Base de datos | Réplica GTID; DB02 en solo lectura | 0 s de retraso medido | Sin medir: la promoción de DB02 es manual (DT45) | Retraso medido en la réplica |
| Copia de MariaDB | Volcado diario desde DB02 a las 02:30, 7 días | Hasta 24 h | Sin medir | Diseño; restauración comprobada el 03/12 |

La copia de MariaDB pasó a estar gestionada con Ansible: [`db-02-copia-mariadb.yml`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/db-02-copia-mariadb.yml) deja en DB02 la misma tarea de las 02:30 con retención de 7 días, con `pipefail` para que un volcado fallido no deje un fichero vacío como bueno y borrando solo los `cibernova-*.sql.gz`; una segunda pasada termina con `changed=0`. Falta decidir la retención de las copias de ficheros. El detalle está en [`docs/fase1/operacion/rto-rpo.md`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/fase1/operacion/rto-rpo.md).

**DFS en la consola**

La consola Administración de DFS confirma lo que montó Ansible el 27/11: el espacio de nombres `\\cibernova.local\empresa` (basado en dominio, modo Windows Server 2008) con sus cuatro carpetas y los dos servidores, FILES01 y FILES02, habilitados; y el grupo de replicación CN-Empresa con `F:\Empresa` en los dos miembros y una conexión en cada sentido (figuras 11.10.20 a 11.10.23).

**Matriz de permisos P-01 a P-44 contra el servidor**

En FILES01, sin cambiar nada, exportamos los permisos NTFS de `F:\Empresa` y tres niveles por debajo (137 carpetas) y los comparamos uno a uno con el diseño del Anexo I. El resultado completo, con sus figuras, está en [`matriz-permisos-p01-p44.md`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/fase1/anexos/matriz-permisos-p01-p44.md).

| Resultado | Requisitos |
| --- | --- |
| Comprobado (ACL y pertenencia de los grupos, o evidencia del 01/12 o el 02/12 para la auditoría) | 14 |
| Comprobado solo en NTFS (falta ver la pertenencia completa de los DL\_) | 22 |
| Parcial (la carpeta de una parte del requisito no existe) | 7 |
| Pendiente (la carpeta no existe) | 1 |

Hallazgos:

1. Faltan cinco carpetas del diseño: `Direccion\Actas`, `Administracion\Contabilidad`, `Comercial\Clientes`, `Marketing\Diseno` y `Sistemas\Privado`. No están en la lista de `files-01-dfs.yml`, así que nunca se crearon.
2. Los niveles L, D e I tienen el alcance correcto: las entradas `_L` y `_D` se aplican solo a su carpeta (`None;None`), y la de consulta de `DL_Comun_Intercambio_I` solo al contenido (`InheritOnly`) (figura 11.10.24).
3. `G_Empleados` tiene permiso directo en la raíz de `Personales`, sin un grupo DL\_: no sigue AGDLP. Mejora: `DL_Personales_L`.
4. `G_Svc_Backup` no tiene permisos en la estructura. Es lo decidido (DT50): la copia se hace por volumen (VSS) y su permiso está solo en el destino, `F:\copias` de BACKUP.

**Limpieza y estado final**

Borramos el fichero de 460 MB de la prueba 12: la cuota de `nerea.ruiz` vuelve al 0 % de 500 MB (figura 11.10.25). En Proxmox, todas las VMs de servidores, los dos firewalls y el puesto PC01 están en marcha; la VM 120 (cliente de pruebas) queda apagada (figura 11.10.26).

**Cierre del repositorio**

| PR | Contenido |
| --- | --- |
| #29 | Matriz de verificación P-01 a P-44 con 11 capturas de FILES01 |
| #30 | Memoria al 04/12 |
| #31 | Manual de operación, apartado 7 «Acceso y credenciales»; inventario con `cnadmin`; vault completo |
| #32 | Anexo I al día, RTO y RPO, capturas de DFS y de las copias |
| #33 | Web, playbook de la copia de MariaDB, capturas, README de la raíz, índice de capturas y `.gitignore` más estricto |

Revisamos que en el repositorio no quede ninguna contraseña en claro: los secretos están solo en el vault cifrado. La etiqueta `fase1-entrega-2026-12-04` marca el commit `dc61ade`, el estado entregado (figuras 11.10.27 a 11.10.31). Desde el 04/12 el repositorio pertenece a la cuenta alex-gutierrezz; la dirección anterior redirige a él, así que los enlaces antiguos siguen funcionando.

Las capturas del día están debajo (figuras 11.10.1 a 11.10.31).

![Subida por SFTP de index.html y estilos.css](../img/fase1/04-12/web/web-01-sftp-subida-index-estilos.png)

*Figura 11.10.1.* Subida por SFTP con `deploy`: `put index.html` y `put estilos.css` al 100 %. Archivo: [`web-01-sftp-subida-index-estilos.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/web/web-01-sftp-subida-index-estilos.png)

![Página corporativa servida por WEB01](../img/fase1/04-12/web/web-02-web01-pagina.png)

*Figura 11.10.2.* WEB01 sirve la página corporativa (túnel a `localhost:8081`). Archivo: [`web-02-web01-pagina.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/web/web-02-web01-pagina.png)

![Página corporativa servida por WEB02](../img/fase1/04-12/web/web-03-web02-sincronizada.png)

*Figura 11.10.3.* WEB02 sirve la misma página tras el rsync (túnel a `localhost:8082`). Archivo: [`web-03-web02-sincronizada.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/web/web-03-web02-sincronizada.png)

![ls en la jaula SFTP de deploy](../img/fase1/04-12/web/web-04-sftp-jaula-ls.png)

*Figura 11.10.4.* Jaula SFTP: `ls` en la raíz de `deploy` solo muestra `cibernova`, `html` y `lost+found`. Archivo: [`web-04-sftp-jaula-ls.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/web/web-04-sftp-jaula-ls.png)

![Jaula SFTP de deploy vista con WinSCP](../img/fase1/04-12/web/web-04b-sftp-jaula-winscp.png)

*Figura 11.10.5.* La misma jaula vista con WinSCP: `/` contiene solo esas tres carpetas. Archivo: [`web-04b-sftp-jaula-winscp.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/web/web-04b-sftp-jaula-winscp.png)

![deploy sin shell: solo SFTP](../img/fase1/04-12/web/web-05-deploy-sin-shell.png)

*Figura 11.10.6.* `deploy` no tiene shell: «This service allows sftp connections only.» Archivo: [`web-05-deploy-sin-shell.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/web/web-05-deploy-sin-shell.png)

![md5 iguales en WEB01 y WEB02](../img/fase1/04-12/web/web-06-md5-web01-web02.png)

*Figura 11.10.7.* md5 de `index.html` y `estilos.css` iguales en WEB01 (.30) y WEB02 (.31). Archivo: [`web-06-md5-web01-web02.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/web/web-06-md5-web01-web02.png)

![Contraseña DSRM fijada en DC01](../img/fase1/04-12/cierre/cierre-02a-dsrm-dc01.png)

*Figura 11.10.8.* Contraseña DSRM fijada en DC01. Archivo: [`cierre-02a-dsrm-dc01.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/cierre/cierre-02a-dsrm-dc01.png)

![ntdsutil set dsrm password en DC02](../img/fase1/04-12/cierre/cierre-02b-dsrm-dc02.png)

*Figura 11.10.9.* `ntdsutil` → `set dsrm password` en DC02: «La contraseña se estableció correctamente». Archivo: [`cierre-02b-dsrm-dc02.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/cierre/cierre-02b-dsrm-dc02.png)

![Commit del vault con una sola contraseña DSRM](../img/fase1/04-12/cierre/cierre-02c-vault-commit.png)

*Figura 11.10.10.* Último cambio del vault: commit `7e74a4c` «chore(vault): una sola contraseña DSRM». Archivo: [`cierre-02c-vault-commit.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/cierre/cierre-02c-vault-commit.png)

![Vault cifrado con solo los nombres de las variables](../img/fase1/04-12/cierre/cierre-02-vault-cifrado.png)

*Figura 11.10.11.* El vault está cifrado (AES256) y solo se ven los nombres de las variables. Archivo: [`cierre-02-vault-cifrado.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/cierre/cierre-02-vault-cifrado.png)

![Test-Path de la carpeta de credenciales en DC01](../img/fase1/04-12/cierre/cierre-01-dc01-credenciales-borradas.png)

*Figura 11.10.12.* En DC01, `Test-Path C:\CiberNova\credenciales` devuelve False. Archivo: [`cierre-01-dc01-credenciales-borradas.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/cierre/cierre-01-dc01-credenciales-borradas.png)

![cnadmin con sudo en los cinco servidores Linux](../img/fase1/04-12/cnadmin/01-cnadmin-entra-y-sudo-en-5-servidores.jpg)

*Figura 11.10.13.* `cnadmin` entra y tiene sudo (uid 0) en 192.168.100.30, .100.31, .40.40, .40.41 y .40.20 (WEB01, WEB02, DB01, DB02 y CMK). Archivo: [`01-cnadmin-entra-y-sudo-en-5-servidores.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/cnadmin/01-cnadmin-entra-y-sudo-en-5-servidores.jpg)

![cnadmin en la VM Ansible](../img/fase1/04-12/cnadmin/02-cnadmin-vm-ansible.jpg)

*Figura 11.10.14.* `cnadmin` en la VM Ansible: `/etc/sudoers.d/90-cnadmin` correcto y la cuenta en el grupo sudo. Archivo: [`02-cnadmin-vm-ansible.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/cnadmin/02-cnadmin-vm-ansible.jpg)

![Cuenta alex bloqueada en los servidores](../img/fase1/04-12/cnadmin/03-alex-bloqueado-en-los-servidores.jpg)

*Figura 11.10.15.* La cuenta `alex` está bloqueada (L) y caducada en los cinco servidores. Archivo: [`03-alex-bloqueado-en-los-servidores.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/cnadmin/03-alex-bloqueado-en-los-servidores.jpg)

![ansible ping a los Linux](../img/fase1/04-12/verificacion/ansible-ping-servidores-linux.jpg)

*Figura 11.10.16.* `ansible -m ping` responde SUCCESS en cn-web01, cn-web02, cn-db01, cn-db02, cn-cmk y localhost. Archivo: [`ansible-ping-servidores-linux.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/verificacion/ansible-ping-servidores-linux.jpg)

![Recurso copias con cifrado SMB](../img/fase1/04-12/dfs-backup/backup-01-smb-cifrado.png)

*Figura 11.10.17.* Recurso `copias` de BACKUP (`F:\copias`) con `EncryptData = True`. Archivo: [`backup-01-smb-cifrado.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/dfs-backup/backup-01-smb-cifrado.png)

![Restauración de F:\1mpresa con wbadmin](../img/fase1/04-12/dfs-backup/backup-02-restauracion-rto.png)

*Figura 11.10.18.* Restauración de `F:\Empresa` con `wbadmin` en `C:\Temp\restaurado`: 135 elementos, 0 errores, 37,8 s. Archivo: [`backup-02-restauracion-rto.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/dfs-backup/backup-02-restauracion-rto.png)

![Recuento de lo restaurado](../img/fase1/04-12/dfs-backup/backup-03-recuento-restaurado.png)

*Figura 11.10.19.* Recuento de lo restaurado: versión 11/30/2026-17:54 (UTC), 37,8 s y 1 fichero. Archivo: [`backup-03-recuento-restaurado.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/dfs-backup/backup-03-recuento-restaurado.png)

![Espacio de nombres DFS con sus carpetas](../img/fase1/04-12/dfs-backup/dfs-00b-namespace-carpetas.png)

*Figura 11.10.20.* Espacio de nombres `\\cibernova.local\empresa` con sus cuatro carpetas: Comun, Departamentos, Personales y Proyectos. Archivo: [`dfs-00b-namespace-carpetas.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/dfs-backup/dfs-00b-namespace-carpetas.png)

![Servidores del espacio de nombres DFS](../img/fase1/04-12/dfs-backup/dfs-01-namespace-servidores.png)

*Figura 11.10.21.* Servidores del espacio de nombres: FILES01 y FILES02 habilitados. Archivo: [`dfs-01-namespace-servidores.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/dfs-backup/dfs-01-namespace-servidores.png)

![Miembros de la replicación CN-Empresa](../img/fase1/04-12/dfs-backup/dfs-02-replicacion-miembros.png)

*Figura 11.10.22.* Replicación CN-Empresa: `F:\Empresa` en FILES01 y FILES02, los dos habilitados. Archivo: [`dfs-02-replicacion-miembros.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/dfs-backup/dfs-02-replicacion-miembros.png)

![Conexiones de replicación DFS](../img/fase1/04-12/dfs-backup/dfs-03-replicacion-conexiones.png)

*Figura 11.10.23.* Conexiones de replicación en los dos sentidos: FILES01 → FILES02 y FILES02 → FILES01. Archivo: [`dfs-03-replicacion-conexiones.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/dfs-backup/dfs-03-replicacion-conexiones.png)

![Alcance de las entradas L, D e I](../img/fase1/04-12/12-matriz-permisos/13-alcance-niveles-l-d-i.png)

*Figura 11.10.24.* Alcance de las entradas `_L`, `_D` e `_I` en FILES01: `None;None` en las de listar y depositar, y `InheritOnly` en la de consulta de Intercambio. Archivo: [`13-alcance-niveles-l-d-i.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/12-matriz-permisos/13-alcance-niveles-l-d-i.png)

![Cuota de nerea.ruiz tras la limpieza](../img/fase1/03-12/anexo-i/p12-03-nerea-cuota-tras-limpieza.png)

*Figura 11.10.25.* Tras la limpieza de la prueba 12, la carpeta de `nerea.ruiz` está al 0 % de su cuota de 500 MB. Archivo: [`p12-03-nerea-cuota-tras-limpieza.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/03-12/anexo-i/p12-03-nerea-cuota-tras-limpieza.png)

![VMs en marcha en Proxmox al cierre](../img/fase1/04-12/cierre/cierre-03-proxmox-vms.png)

*Figura 11.10.26.* Proxmox al cierre: VMs de servidores, firewalls y PC01 en marcha; la VM 120 y la plantilla 9000 apagadas. Archivo: [`cierre-03-proxmox-vms.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/cierre/cierre-03-proxmox-vms.png)

![Raíz de main tras el cierre](../img/fase1/04-12/repo/repo-01-raiz-main-tras-el-cierre.jpg)

*Figura 11.10.27.* Raíz de `main` tras el cierre (merge de la PR #33, commit `dc61ade`). Archivo: [`repo-01-raiz-main-tras-el-cierre.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/repo/repo-01-raiz-main-tras-el-cierre.jpg)

![Etiqueta fase1-entrega-2026-12-04](../img/fase1/04-12/repo/repo-02-etiqueta-fase1-entrega-2026-12-04.jpg)

*Figura 11.10.28.* Etiqueta `fase1-entrega-2026-12-04` sobre `dc61ade`. Archivo: [`repo-02-etiqueta-fase1-entrega-2026-12-04.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/repo/repo-02-etiqueta-fase1-entrega-2026-12-04.jpg)

![Pull requests combinadas](../img/fase1/04-12/repo/repo-03-pull-requests-combinadas.jpg)

*Figura 11.10.29.* Pull requests combinadas: de la #24 a la #33, sin ninguna abierta. Archivo: [`repo-03-pull-requests-combinadas.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/repo/repo-03-pull-requests-combinadas.jpg)

![PR 31 combinada](../img/fase1/04-12/repo/repo-04-pr31-manual-acceso-credenciales.jpg)

*Figura 11.10.30.* PR #31: apartado de acceso y credenciales en el manual y cuenta local `cnadmin` en el inventario. Archivo: [`repo-04-pr31-manual-acceso-credenciales.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/repo/repo-04-pr31-manual-acceso-credenciales.jpg)

![PR 33 combinada](../img/fase1/04-12/repo/repo-05-pr33-cierre-del-repositorio.jpg)

*Figura 11.10.31.* PR #33, cierre del repositorio, combinada en `main`. Archivo: [`repo-05-pr33-cierre-del-repositorio.jpg`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/04-12/repo/repo-05-pr33-cierre-del-repositorio.jpg)

## 12. Problemas encontrados y soluciones

**Qué se nos pedía**

El enunciado pide que el cuaderno de bitácora sea un registro continuo de decisiones, problemas, soluciones y desfases. También valora que la documentación refleje la evolución real del proyecto, en vez de escribirse al final.

**Qué hicimos**

Hemos anotado 65 problemas ([P1](#12-problemas-encontrados-y-soluciones) a P65), y de cada uno el síntoma, la causa, la solución y cómo comprobamos que quedó resuelto. Cuando hay captura, la fila remite a la figura de su apartado; de momento solo [P2](#12-problemas-encontrados-y-soluciones) tiene su detalle debajo de la tabla.

| # | Fecha | Síntoma | Causa | Solución | Estado |
| --- | --- | --- | --- | --- | --- |
| P1 | 06/10 – 15/10 | Instalación de Proxmox fallida y servidor muy lento, reinicios eternos | El RAID estaba mal configurado y la instalación se reiniciaba sola; además no sabíamos entrar en la BIOS y cada reinicio tardaba de 10 a 15 minutos | Configuramos el RAID 10 en la controladora el 13/10 y reinstalamos Proxmox el 15/10 | Resuelto |
| P2 | 22/10 | VMs DHCP y FILES02 creadas con disco de 0 GB | El disco existe (scsi0 de 40 y 60 GB), pero scsi0 no está en el orden de arranque (boot: order=ide2;net0); queda además un disco antiguo como unused0 | VMs recreadas con [proxmox-vms-windows.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/proxmox-vms-windows.yml) el 12/11, con el disco en el orden de arranque. Verificado con qm list: 102 muestra 40 GB y 109, 60 GB | Resuelto |
| P3 | — | La plantilla venía con el DNS 8.8.8.8 (el público de Google), que no conoce cibernova.local: las VMs Linux no podían resolver los nombres del dominio | El DNS iba fijo en la plantilla cloud-init 9000, así que toda VM clonada nacía con él | Cambiado el 23/11 con Ansible: las Linux apuntan ahora a DC01 (192.168.40.10) y DC02 (192.168.40.11) | Resuelto el 23/11 |
| P4 | — | WEB y DB tenían un segundo disco añadido, pero sin formatear ni montar: el sistema no podía usarlo | — | Particionados y montados el 23/11 con Ansible y LVM en `/var/www`, `/var/lib/mysql`, con los grupos de volumen vg\_web/lv\_www y vg\_db/lv\_mysql | Resuelto el 23/11 |
| P5 | 05/11 | wget en Proxmox: Temporary failure in name resolution | El DNS del centro (192.168.200.254) no respondía; había Internet (ping a 8.8.8.8 correcto) | DNS 8.8.8.8, 1.1.1.1 y 192.168.200.254 en /etc/resolv.conf y en Sistema → DNS. Verificado con ping a cloud-images.ubuntu.com | Resuelto |
| P6 | 05/11 | La VM de Ansible se queda sin red tras ifreload -a | ifreload -a, que en Proxmox vuelve a aplicar /etc/network/interfaces sin reiniciar el nodo, movió la IP 192.168.40.1 a vmbr1.40; la VM iba sin etiqueta VLAN y dejó de ver su puerta de enlace | qm set 111 con tag=40 conservando la MAC. Verificado con ping a 192.168.40.1, 192.168.100.1 y 8.8.8.8 | Resuelto |
| P7 | 05/11 | Playbook [checkmk-agente.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/checkmk-agente.yml) incompleto y con líneas mezcladas | El heredoc (cat > … << 'EOF') se cortó al pegarlo por SSH | Ficheros largos con nano. Verificado con tail del fichero | Resuelto |
| P8 | 05/11 | No se puede leer automation.secret (el fichero donde Checkmk guarda la contraseña de la cuenta automation, la que usa Ansible para dar de alta hosts por su API) y la API de Checkmk responde 401 Wrong credentials | En Checkmk versión 2.5.0p18 el usuario automation no existe por defecto (solo agent\_registration y cmkadmin) | Crear automation con secreto de automatización y rol Administrator, activar cambios y guardar el secreto en Vault. Verificado con curl a /api/1.0/version | Resuelto |
| P9 | 05/11 | New-NetRoute (comando de PowerShell que añade una ruta estática en Windows; lo probamos para llegar desde el PC del aula a la VLAN 40 sin pasar por Proxmox): Acceso denegado en el PC del aula | No tenemos permisos de administrador en el PC | SSH con ProxyJump por Proxmox (opción de SSH que hace escala en Proxmox para llegar a las VMs, que desde el aula no se ven) y túneles SSH para Checkmk y RDP. Verificado entrando en DB01 sin contraseña de alex | Resuelto con alternativa |
| P10 | 12/11 | ssh root@192.168.40.1 desde la VM Ansible: Permission denied | La clave de Ansible solo estaba en /root/ansible.pub (para la plantilla cloud-init), no en authorized\_keys de root | ssh-copy-id -i \~/.ssh/id\_ed25519.pub root@192.168.40.1, que copia la clave pública de Ansible al authorized\_keys de root en Proxmox. Verificado de dos formas: ssh -o BatchMode=yes root@192.168.40.1 hostname, que prohíbe pedir contraseña y solo funciona si la clave ya está aceptada (contestó proxmoxAB), y ansible proxmox -m ping, el módulo con el que Ansible comprueba que entra y que hay Python en el destino: cuando sale bien responde pong | Resuelto |
| P11 | 12/11 | [proxmox-vms-windows.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/proxmox-vms-windows.yml) no arranca: error de sintaxis YAML en la línea 95 | Un when: con «: » dentro de la expresión y sin comillas; YAML lo interpreta como otra clave | Poner la expresión entre comillas dobles. Verificado al ejecutar el playbook completo | Resuelto |
| P12 | 16/11 | DC01 sin ninguna tarjeta de red después de instalar Windows | Faltaban los drivers VirtIO: la VM usa tarjeta de red VirtIO y Windows no trae ese driver | Instalar virtio-win-guest-tools.exe desde el CD virtio-win-0.1.302 en cada Windows. Verificado con ping a la VM Ansible (192.168.40.5) y a 8.8.8.8. Captura: figura 11.2.3 | Resuelto en las 7 Windows: DC01 el 16/11, DC02 y los DHCP el 19/11, FILES y BACKUP el 23/11 |
| P13 | 16/11 | En la consola noVNC los símbolos salen cambiados (- sale como ', \| como ç) y no salen mayúsculas | El navegador envía la distribución de teclado inglesa y la VM la interpreta como española | Usar SConfig (solo números); en PowerShell, la tecla / escribe -. Para Ansible, usar la Shell del nodo Proxmox (xterm.js), que no tiene el problema. Captura: figura 11.2.10 | Resuelto con alternativa |
| P14 | 16/11 | dcdiag (el comando de Windows que revisa la salud de un controlador de dominio) sacó un aviso de DFSREvent sobre SYSVOL en DC01 | Aviso de arranque, no un fallo. SYSVOL es la carpeta que todos los DC comparten y replican (dentro van las GPO y los scripts de inicio) y DFSR es el servicio que hace esa replicación; en un DC recén promovido avisa mientras termina de publicarla | Ninguna acción correctora. Al repetir [ad-99-verificar.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/ad-99-verificar.yml) --limit cn-dc01 el aviso ya no salía, así que se cerró el 23/11. Captura del aviso: figura 11.2.20 | Resuelto el 23/11 |
| P15 | 16/11 | dcdiag: evento 5516 (0x158C) "DC01 y CIBERNOVA tienen el mismo SID", a las 18:14:49. Un SID es el identificador único que Windows da a cada equipo, usuario y dominio, y ese aviso dice que el del equipo DC01 y el del dominio CIBERNOVA son el mismo | Se registró durante la promoción y es lo normal: en el primer DC de un bosque, el SID del dominio se crea a partir del SID de la máquina, así que coinciden. Solo sería un problema si dos equipos distintos tuvieran el mismo SID, porque entonces el dominio no podría distinguirlos al dar permisos | 19/11 (capturas en las figuras [11.2.20](#112-preparación-de-dc01-y-creación-del-dominio-1611) y [11.3.2](#113-dc02-estructura-de-ad-y-dhcp-con-failover-1911)): el SID de máquina de DC02 es distinto del de DC01, y DC02 se promovió y replica sin errores ([apartado 11.3](#113-dc02-estructura-de-ad-y-dhcp-con-failover-1911)) | Resuelto |
| P16 | 16/11 | El agente QEMU de la VM 111 (Ansible) no responde al apagarla desde Proxmox | qemu-guest-agent no está instalado en la VM, aunque el agente esté activado en Proxmox | Instalarlo en la VM Ansible: sudo apt install qemu-guest-agent. Captura: figura 11.2.23 | Resuelto el 23/11 |
| P17 | 17/11 | El modo live de OPNsense (el sistema arrancado desde la ISO, funcionando en memoria y antes de instalarlo en el disco) asignó la LAN a vtnet0, que es la red del aula, con un DHCP que habría repartido IPs a otros equipos del aula | Asignación de interfaces por defecto del modo live | Pusimos link\_down=1 en la WAN (net0) de las VMs 113 y 114 mientras se instalaba, que es como desenchufar el cable virtual de esa tarjeta: así el OPNsense del modo live no podía repartir IPs en la red del aula aunque tuviera la LAN mal asignada. Al acabar, con la LAN ya en vtnet1, se volvió a conectar. Verificado en la consola: WAN → vtnet0 y LAN → vtnet1. Capturas: figuras [6.4.4](#64-firewalls-opnsense-en-alta-disponibilidad-1711) y [6.4.5](#64-firewalls-opnsense-en-alta-disponibilidad-1711) | Resuelto |
| P18 | 17/11 | FW01 dio errores de lectura después de expulsar la ISO | Se expulsó la ISO antes de reiniciar, con el sistema live (el que arranca desde la propia ISO, sin instalar) todavía en marcha: seguía leyendo ficheros de un CD que ya no estaba | qm stop y qm start de la VM 113: arrancó desde el disco. En FW02 se comprobó antes con df -h / (muestra de qué dispositivo cuelga la raíz del sistema) que ya corría desde el disco y no desde la ISO | Resuelto |
| P19 | 17/11 | La IP de LAN de FW02 no se guardó | Con la WAN estática, la consola cambia el orden de las preguntas | Se repitió la configuración paso a paso. Verificado en el menú de consola: LAN 192.168.40.3/24 | Resuelto |
| P20 | 17/11 | FW02 cogió una IP del DHCP del aula (192.168.200.67) | Seguían vivos procesos dhclient antiguos (dhclient es el cliente DHCP, el que pide IP automáticamente) en vtnet0 y vtnet1 | Reinicio limpio de los dos firewalls. Verificado en la consola: FW01 con 192.168.40.2 y 192.168.202.84, FW02 con 192.168.40.3 y 192.168.202.85 | Resuelto |
| P21 | 17/11 | La URL clásica de reglas (firewall\_rules.php) da error 404 | OPNsense 26.x ha movido esa pantalla a su interfaz nueva, con otra dirección de página: la antigua firewall\_rules.php ya no existe | Usar Firewall → Rules de la nueva interfaz. Verificado con las reglas SYNC y TEMPORAL aplicadas | Resuelto con alternativa |
| P22 | 19/11 | Al entrar en la web de FW02 se cerraba la sesión de FW01 | Los dos se abrían como localhost y el navegador comparte la cookie de sesión: las cookies van por nombre de host, no por puerto | FW01 por https://127.0.0.1:8441 y FW02 por https://localhost:8442. Verificado con las dos sesiones abiertas a la vez | Resuelto con alternativa |
| P23 | 19/11 | La sincronización a FW02 no se lanzó a la primera | Se pulsó el botón antes de que cargara la página | Repetir «Synchronize and reconfigure all» y comprobar los cambios en FW02 | Resuelto |
| P24 | 19/11 | Avisos post-down … No chain/target/match al aplicar la red nueva en Proxmox | Las reglas MASQUERADE ya se habían borrado y el post-down (las órdenes que se ejecutan al bajar la interfaz) intentaba borrarlas otra vez | Ninguna: son inofensivos. Verificado con vmbr1.40 en la .4 y POSTROUTING sin reglas | Sin impacto |
| P25 | 19/11 | En noVNC el punto y coma sale como ñ y Ctrl+C no llega | Mapa de teclado de la consola (el mismo origen que [P13](#12-problemas-encontrados-y-soluciones)) | Configurar las Windows con qm guest exec desde el shell de Proxmox y entrar en las Linux por SSH desde ese shell | Resuelto con alternativa |
| P26 | 19/11 | [dhcp-01-failover.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/dhcp-01-failover.yml) se cortó a mitad: rol DHCP instalado, pero sin ámbitos | La consola web de Proxmox se reconectó y cerró la sesión SSH con el ansible-playbook dentro | Relanzar solo ese playbook (es idempotente) dentro de tmux en la VM Ansible, que deja el proceso corriendo en el servidor aunque se corte la sesión SSH. Verificado con el failover en estado Normal. Desde entonces, los playbooks largos se lanzan en tmux | Resuelto |
| P27 | 19/11 | ansible \<host> -m shell pedía el vault para una simple comprobación | group\_vars/all/vault.yml, el fichero cifrado con Ansible Vault donde guardamos las contraseñas, se carga siempre y para todos los hosts, así que Ansible pide la clave del vault aunque la tarea no la necesite | Para comprobaciones rápidas en las Linux se usa ssh con la clave del usuario alex | Resuelto con alternativa |
| P28 | 23/11 | FILES01 dejó de responder después del snapshot pre-dominio: agente caído, pantalla en negro y sin hacer caso al apagado por ACPI | La congelación del sistema de ficheros del snapshot (fsfreeze) se quedó a medias al cortarse la consola del shell de Proxmox | Reset desde Proxmox, sin pérdida de datos porque había snapshot, y repetir la unión al dominio con djoin /reuse | Resuelto |
| P29 | 23/11 | qm guest exec daba timeout en DHCP01 y DHCP02 | Las dos VMs iban lentas mientras instalaban el MSI del agente de Checkmk | La instalación terminó igualmente; se comprobó desde Checkmk, no por el agente de QEMU | Resuelto |
| P30 | 23/11 | DHCP01 y DHCP02 salían DOWN en Checkmk aunque el agente sí respondía | No tenían la regla de entrada de ICMP y Checkmk comprueba el host con ping | Enable-NetFirewallRule FPS-ICMP4-ERQ-In en las dos | Resuelto |
| P31 | 23/11 | El relay DHCP no apareció en FW02 a la primera | La sincronización de configuración no se lanzó, como ya había pasado al montar la alta disponibilidad | Repetir Synchronize and restart all services en FW01 y comprobarlo en FW02 | Resuelto |
| P32 | 23/11 | Windows time service en CRIT, con estrato 5, en DHCP02 | DC01, que lleva el rol de PDC, tomaba la hora de su propio reloj, así que los miembros del dominio quedaban en estrato 5 | DC01 sincronizado con es.pool.ntp.org (w32tm /config) y regla en Checkmk que marca crítico a partir del estrato 8. Ahora DC01 está en estrato 3 | Resuelto |
| P33 | 23/11 | La consola web del shell de Proxmox se cierra sola y corta las tareas largas | Tiempo de inactividad de la sesión de xterm.js | Las tareas largas se lanzan con nohup y dejan el log en /tmp. Fue la causa indirecta de [P28](#12-problemas-encontrados-y-soluciones) | Resuelto con alternativa |
| P34 | 23/11 | La instalación del agente de QEMU falló en DB01 | La VM se estaba reiniciando justo en ese momento | Relanzar el playbook solo contra cn-db01 | Resuelto |
| P35 | 24/11 | En la prueba, al cambiar a una usuaria de departamento, el script la movía de OU pero fallaba al actualizarla («No se encuentra el objeto de directorio») y se quedaba sin los grupos nuevos | Después de Move-ADObject, el objeto que el script tenía en memoria seguía apuntando al DN (la ruta del objeto dentro del directorio) anterior, que ya no existía | Volver a leer la cuenta después de moverla. Repetido el cambio en los dos sentidos: 0 errores y segunda pasada sin cambios | Resuelto |
| P36 | 24/11 | ad-99-verificar.yml intentaba entrar en los DC por SSH (puerto 22) y se quedaba esperando hasta agotar el tiempo | Ansible busca group\_vars junto al inventario. En el repositorio estaban en ansible/ y el inventario en ansible/inventory/, así que no cargaba windows.yml y con él la conexión por WinRM | git mv de group\_vars y host\_vars a ansible/inventory/. Verificado: DC01, DC02, DHCP01 y DHCP02 responden ok, 0 fallos | Resuelto |
| P37 | 24/11 | El repositorio de la VM Ansible no tenía remoto y su último commit era del 12/11: todo lo posterior estaba sin subir | Se trabajó en local y el push del 12/11 no llegó a completarse. Además la estructura de la VM y la de GitHub no coincidían, así que tampoco se podía hacer git pull | Copia de seguridad de la carpeta, clon nuevo de GitHub en \~/cibernova/repo y paso de los ficheros que solo estaban en la VM o eran más nuevos. Desde el 24/11 se trabaja en el clon | Resuelto |
| P38 | 24/11 | Los ficheros subidos por la web de GitHub quedaron en scripts/scripts/ y scripts/ansible/ | La subida se hizo estando dentro de la carpeta scripts/, y la web crea las carpetas colgando de donde estás | git mv a su sitio desde la VM (commit 3c4bba4) | Resuelto |
| P39 | 24/11 | git push desde la VM: primero «Password authentication is not supported» y después error 403 | GitHub ya no acepta contraseña por HTTPS, y el primer token no tenía permiso de escritura sobre el contenido del repositorio | Token fine-grained (limitado a un repositorio y a unos permisos concretos) solo para este repositorio, con Contents en lectura y escritura y caducidad a los 30 días | Resuelto |
| P40 | 24/11 | Tras el snapshot pre-usuarios, el agente QEMU de DC01 no respondió durante unos segundos | Al hacer el snapshot se congela el sistema de ficheros de la VM y el agente deja de contestar mientras dura, como en P16 | Esperar: el snapshot terminó bien y el agente volvió a responder sin reiniciar nada | Sin impacto |
| P41 | 26/11 | Los permisos NTFS por grupos DL\_ de files-01-dfs.yml salían mal | Una variable $r sobrescribía a $R, porque PowerShell no distingue mayúsculas de minúsculas | Corregir la variable en el script | El 27/11 relanzamos files-01-dfs.yml completo y los permisos por grupos DL\_ quedaron aplicados, con el mismo resultado en FILES01 y FILES02 |
| P42 | 26/11 | El grupo DFS-R CN-Empresa se creó, pero Update-DfsrConfigurationFromAD falló (evento 6104) | El servicio DFSR había arrancado sin su proveedor WMI (la interfaz con la que se gestiona) | Reiniciar el servicio DFSR en los dos servidores y añadir al playbook que lo reinicie si esa orden falla | FILES02 terminó la replicación inicial (evento 4104) y el 27/11 DFSR figuraba en ejecución en los dos servidores |
| P43 | 26/11 | Las rutas UNC pasadas con -e a ansible-playbook llegaban con una barra de menos, y \\f se convertía en otro carácter | Entre comillas dobles, bash quita una barra y interpreta algunas secuencias | Pasarlas en JSON entre comillas simples: -e '{"ruta\_personales": "\\\\\\\\cibernova.local\\\\empresa\\\\Personales", "ruta\_perfiles": "\\\\\\\\files01.cibernova.local\\\\Perfiles$"}' | El 27/11 ad-05-usuarios.yml con las dos rutas en JSON terminó con Errores: \[\] y las 89 carpetas personales quedaron creadas |
| P44 | 26/11 | sshd -t falla en Ubuntu 24.04 al validar la configuración de SSH | No existe /run/sshd, porque en Ubuntu 24.04 sshd arranca por socket | Crear /run/sshd antes de validar |  |
| P45 | 26/11 | Las cuentas especiales no recibían el ProfilePath de config-alta.psd1 | alta-usuarios.ps1 no se lo asignaba&#32; | Corregir alta-usuarios.ps1 para que lo aplique también a las cuentas especiales | El 27/11, tras relanzar ad-05-usuarios.yml, el ProfilePath de recepcion.bcn apunta a ...\\Perfiles$\\Obligatorio\\recepcion y el de Dirección y Comercial a \\\\files01.cibernova.local\\Perfiles$\\\<usuario> |
| P46 | 27/11 | Las cuotas FSRM especiales (500 MB y 5 GB) no se aplicaban: todas las carpetas se quedaban con la automática de 2 GB | Set-FsrmQuota no admite -Template y el error no paraba el script. Además, las carpetas se creaban después de esa tarea y heredaban la cuota automática | En files-01-dfs.yml se borra la cuota heredada y se crea otra desde la plantilla que toca; el script se detiene ante cualquier error ($ErrorActionPreference = 'Stop') | Mismo resultado en FILES01 y FILES02: 4 carpetas de 500 MB, 20 de 5 GB y 65 de 2 GB, con aviso al 90 % |
| P47 | 27/11 | El agente de QEMU de PC01 no arranca tras la actualización de Windows | Solo sabemos que ocurrió después de que Windows instalara actualizaciones al reiniciar | Previsto: revisar el servicio QEMU-GA desde la sesión local (Servicios, inicio Automático, Iniciar) | Abierto, sin resolver |
| P48 | 30/11 | Acceso denegado al examinar la copia durante la restauración (figura 11.6.39) | Para leer el fichero .vhdx de la copia, Windows usa la cuenta de equipo FILES01$ y la del administrador conectado, no svc\_backup, y ninguna tenía acceso | Dar lectura, en el recurso compartido y en NTFS, a FILES01$ y a Admins. del dominio | Resuelto: examinamos la copia y recuperamos el fichero (figuras 11.6.40 a 11.6.44) |
| P49 | 01/12 | Al cambiar la contraseña inicial de un becario por la tarde, Windows dice «usuario o contraseña incorrectos» aunque sea correcta | Los becarios solo pueden iniciar sesión de lunes a viernes de 8:00 a 15:00, y ese horario también bloquea el cambio de contraseña. Windows lo muestra con un mensaje genérico | Hacer por la mañana las pruebas interactivas con becarios. En esta sesión quitamos temporalmente el cambio obligatorio a izan.moreno y nerea.ruiz, y lo volvimos a activar al acabar (18:15) | Explicado: fuera de horario, el inicio de sesión de izan.moreno se rechaza con el aviso de restricción de horario (figuras 11.7.18 y 11.7.19) |
| P50 | 01/12 | Algunas contraseñas iniciales no se aceptan al escribirlas en la consola de Proxmox | La consola noVNC no transmite bien algunos símbolos, como #, igual que en P13 | Restablecimos desde Usuarios y equipos de Active Directory las contraseñas de izan.moreno, nerea.ruiz, javier.lozano y recepcion.bcn a unas sin símbolos. javier.lozano la cambió en su primer inicio; recepcion.bcn no puede cambiarla porque es una cuenta compartida | javier.lozano y recepcion.bcn iniciaron sesión en CN-PC01 (figuras 11.7.13 a 11.7.17) |
| P51 | 01/12 | En la prueba 8, crear un fichero en Comun\\Intercambio con New-Item -Force sale denegado | -Force pide también permiso para sobrescribir, y la ACL de Intercambio solo da crear ficheros y carpetas (DL\_Comun\_Intercambio\_I) y modificar lo propio (CREATOR OWNER) | Repetir la prueba con una creación normal del fichero | Creación permitida; Eva lo lee pero no lo puede borrar (figura 11.7.12) |
| P52 | 02/12 | En la consola noVNC de la VM Ansible, los símbolos y las mayúsculas llegan cambiados (; sale como ñ, - como ' y " como '), incluso después de loadkeys us | noVNC no transmite la tecla Mayúsculas desde el navegador | Trabajar desde el Shell del nodo Proxmox (xterm.js, sin problemas de teclado) y entrar por SSH en la VM Ansible (ssh alex@192.168.40.5) | Los comandos se escribieron sin cambios desde el Shell del nodo |
| P53 | 02/12 | DB01, DB02 y CMK no sincronizaban la hora: timesyncd rechazaba a los DC con «Server has too large root distance» | El servicio de hora de Windows anuncia una distancia raíz mayor que el límite por defecto de timesyncd (5 s) | RootDistanceMaxSec=30 en /etc/systemd/timesyncd.conf.d/cibernova.conf, en las tres máquinas y en linux-01-dominio.yml | Las tres sincronizan con dc01.cibernova.local en estrato 3 (captura 03 del 02/12) |
| P54 | 02/12 | sssd-pam-priv.socket fallido en DB01, DB02 y CMK (en CMK, también sssd-nss.socket), visible en Checkmk | sssd.conf ya arranca nss y pam dentro de sssd (services = nss, pam) y los sockets de systemd chocan con ellos al arrancar | Desactivar sssd-nss.socket, sssd-pam.socket y sssd-pam-priv.socket en las tres máquinas; añadido a linux-01-dominio.yml como tarea nueva | sssd activo, 0 unidades fallidas y g\_adm\_sistemas sigue devolviendo las 6 cuentas adm. (captura 04 del 02/12) |
| P55 | 02/12 | La regla de jitter de timesyncd no se aplicaba | En Checkmk 2.5 el conjunto de reglas se llama timesyncd\_time, no timesyncd (se comprobó en check\_ruleset\_name del plugin) | Corregir el nombre en rules.mk y recargar el núcleo | El servicio de hora de las Linux deja de avisar con jitter de 220-240 ms; 0 servicios en WARN al cierre (capturas 08 y 11 del 02/12) |
| P56 | 02/12 | lq devolvió «cannot connect to UNIX-socket» justo después de cmk -O | Nagios se estaba recargando y el socket de livestatus todavía no existía | Esperar unos segundos antes de consultar | omd status con todo en running y lq responde |
| P57 | 02/12 | Al abrir desde el PC del aula el túnel SSH hacia la web de Checkmk, ssh no aceptaba el fichero config de la carpeta .ssh por sus permisos | Ese config lo puede modificar otra cuenta del equipo y OpenSSH no usa un config con esos permisos. Sin ser administradores del PC del aula no podemos corregirlos | Lanzar ssh con -F NUL, que no lee ningún config: ssh -F NUL -L 8080:192.168.40.20:80 root@192.168.202.7 | La web de Checkmk abre en http://localhost:8080/cibernova/ (figuras 10.8 a 10.14) |
| P58 | 03/12 | En la prueba de redundancia, una consulta a DB02 mostró solo\_lectura = 0 con DB01 apagada | La consulta mezclaba @@read\_only con un COUNT(\*) sobre information\_schema y devolvió un valor incorrecto; DB02 no cambió en ningún momento | Comprobar con SELECT @@global.read\_only y con /etc/mysql/mariadb.conf.d/60-cibernova.cnf (read\_only = ON) | @@global.read\_only = 1 en DB02; la captura válida es la 06 de la prueba A1 (apartado 11.9) |
| P59 | 03/12 | El recuento de ficheros de F:\\Empresa en FILES02 dio timeout del agente QEMU | El recorrido recursivo tarda más que el tiempo de espera del agente | Se descartó: no hacía falta para la prueba | La conmutación de ficheros se comprobó con dfsutil cache referral y el listado del espacio de nombres |
| P60 | 03/12 | El bucle de espera until qm guest ping 108 se quedó colgado al volver a encender FILES01 | qm guest ping no tiene tiempo de espera mientras el agente de Windows arranca (tarda unos 3 minutos) | Parar con Ctrl+C y repetir la comprobación a mano cuando el agente ya responde | A las 15:26:32, DFS-R en estado 4 y los dos destinos Online (captura 10 de A1) |
| P61 | 03/12 | qm guest exec daba «guest-exec-status failed - got timeout» con los comandos de DHCP en DHCP01 y DHCP02 | El módulo DhcpServer de PowerShell tarda en cargar la primera vez y la consulta de estado del agente se agota antes | Lanzar el comando con la API de Proxmox (agent/exec), consultar exec-status cada 3 s y guardar la salida en un fichero en cada servidor | Estado del failover, concesiones y registro de auditoría leídos en los dos servidores (capturas 01 a 05 de A4) |
| P62 | 03/12 | No se podía consultar la IP de la VM 120 desde Proxmox | La plantilla del cliente no tiene el agente QEMU configurado | Comprobarlo desde los servidores DHCP (registro de auditoría y concesiones) y con ping desde Proxmox | DHCP02 registra la renovación de 192.168.50.20 y el ping responde 3/3 (capturas 03 y 04 de A4) |
| P63 | 03/12 | El túnel RDP a DC01 daba «channel 2: open failed: Connection timed out» | El Escritorio remoto estaba desactivado en DC01 y su firewall descartaba el 3389 | Activarlo desde la consola de Proxmox (Configuración → Sistema → Escritorio remoto, con NLA) y entrar con ssh -F NUL -N -L 33891:192.168.40.10:3389 root@192.168.202.7 y mstsc /v:localhost:33891 | nc -zv 192.168.40.10 3389 → open |
| P64 | 03/12 | La primera simulación del script de movimientos (15:49) acabó con «Error de conexión al servidor remoto FILES01 … Acceso denegado» al llegar a la cuota de M2 | Lanzado en remoto (desde Ansible/WinRM), el script tiene que abrir otra sesión de DC01 a FILES01 y las credenciales no pasan ese segundo salto (doble salto) | Lanzarlo desde el escritorio de DC01 (PowerShell como administrador, cuenta de Admins. del dominio); Ansible solo copia los ficheros (ad-05-usuarios.yml -e simular=true) | Simulación de M1 a M4 desde DC01 a las 16:21: 16 cambios, 0 avisos y 0 errores, con las cuotas leídas en FILES01 y FILES02 |
| P65 | 04/12 | Dos líneas vault\_dsrm\_password en el vault de Ansible | Se añadió una segunda línea sin quitar la primera; en YAML gana la última, que podía no ser la contraseña que tenían los DC | Dejar una sola línea y fijar esa contraseña con ntdsutil (set dsrm password) en DC01 y en DC02 | ntdsutil responde «La contraseña se estableció correctamente» en los dos DC (capturas cierre-02a y cierre-02b del 04/12) |

**P2 — antes del cambio (12/11/2026).** `qm list` en proxmoxAB muestra el problema: DHCP (102) y FILES02 (109) tienen el disco de arranque a 0 GB porque `scsi0` no está en el orden de arranque. Además, en `/var/lib/vz/template/iso/` falta la ISO de instalación de Windows Server 2025; solo están la de idiomas y características (LOF) y la de Ubuntu 24.04.

![qm list y ISOs disponibles antes de corregir P2](../img/fase1/12-11/12-p2-qm-list-antes.png)

*Figura 12.1.* `qm list` antes del cambio: BOOTDISK a 0.00 GB en DHCP y FILES02, y solo las ISO de LOF y Ubuntu disponibles en el datastore. Archivo: [`12-p2-qm-list-antes.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/12-11/12-p2-qm-list-antes.png)

La ISO de idiomas y características (LOF) es una imagen de disco oficial de Microsoft que junta todos los paquetes de idioma y funciones adicionales de Windows en un solo archivo, para instalarlos sin conexión a internet. [\[1\]](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/features-on-demand-v2--capabilities?view=windows-11) [\[2\]](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/languages-overview?view=windows-11) [\[3\]](https://www.youtube.com/watch?v=svF4lrOVKt8)

![12-p2-qm-config-antes.png](../img/fase1/12-11/12-p2-qm-config-antes.png)

*Figura 12.2.* `qm config` de DHCP y FILES02 antes del cambio: `scsi0` existe (discos de 40 y 60 GB), pero no aparece en `boot: order=...`. Archivo: [`12-p2-qm-config-antes.png`](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/img/fase1/12-11/12-p2-qm-config-antes.png)

Después de ejecutar el playbook, ya no queda ninguna máquina con el disco de arranque a 0 GB.

## 13. Redundancia y puntos únicos de fallo

**Qué se nos pedía**

El enunciado pide redundar toda la infraestructura y eliminar los puntos únicos de fallo, y Dirección lo repite entre sus requisitos no negociables. En esta sección tenemos que enseñar qué hemos duplicado y qué no.

**Qué hicimos**

Duplicamos todo lo que se puede duplicar dentro de un solo servidor físico: los discos van en RAID 10, los firewalls (FW01 y FW02), los controladores de dominio (DC01 y DC02) y los servidores DHCP (DHCP01 y DHCP02) trabajan en pareja, y el 19/11 probamos que si cae uno el otro sigue. El 03/12 apagamos uno a uno WEB01, DB01 y FILES01 y paramos el DHCP de DHCP01: en los cuatro casos el otro servidor siguió dando servicio y todo volvió solo a la normalidad al encenderlos (apartado 11.9). La web ya está en WEB01 y WEB02, con reparto por DNS. Como puntos únicos de fallo (piezas cuya caída deja sin servicio) siguen abiertos el propio host de Proxmox, la red del aula y las copias de seguridad, que de momento están en un disco de ese mismo host y sin programar. En cambio, la base de datos ya se replica y DFS-R (la replicación de carpetas) mantiene iguales los dos servidores de ficheros, con sus permisos y cuotas (límites de espacio) aplicados.

**Redundancia** significa tener un elemento duplicado (otro disco, otra VM, otro servidor) para que, si uno falla, el servicio siga funcionando con el otro. Un **punto único de fallo** es justo lo contrario: un elemento sin duplicar cuya caída tira abajo el servicio, aunque todo lo demás esté redundado.

El enunciado exige que no haya puntos únicos de fallo, pero con un solo servidor físico el propio hipervisor lo es: si falla, cae toda la infraestructura. Lo reconocemos aquí y, en la tabla siguiente, explicamos cómo mitigamos el riesgo en cada componente.

| Componente | ¿Es punto único de fallo? | Mitigación actual | ¿Mitigado? | Mitigación ideal |
| --- | --- | --- | --- | --- |
| Discos | No. Cada disco tiene su espejo en el RAID 10: si falla uno, el otro sigue sirviendo los datos sin que se pare nada | RAID 10 | Sí, con el RAID 10 | — |
| Servidor físico / Proxmox | Sí. Es el único host: si se para, se paran a la vez todas las VMs. Los backups permiten recuperar después, pero no evitan el corte | Backups de VMs | No: los backups recuperan, pero no evitan el corte | Clúster Proxmox de 3 nodos con HA |
| Red del aula / NAT | Sí. Solo hay un camino hacia el aula y no lo gestionamos nosotros: si cae, por dentro todo sigue vivo, pero queda incomunicado | El NAT de salida lo hacen FW01 y FW02 con la VIP de la WAN desde el 19/11, así que ya no depende de Proxmox; el enlace hacia el aula sigue siendo uno solo | En parte: el NAT ya es redundante, el enlace del aula no, y no es nuestro | Dos enlaces y router redundante |
| Router y firewall entre VLAN | No ante la caída de una VM: FW02 asume las VIP y en el failover del 19/11 no se perdió ningún paquete. Sí ante la del host, porque los dos firewalls corren sobre el mismo Proxmox | FW01 + FW02 con CARP, pfsync y XMLRPC, en servicio desde el 19/11 | Sí a nivel de VM, probado el 19/11; no a nivel de host | Firewalls en hosts físicos distintos o appliances dedicados |
| Identidades | No. DC01 y DC02 son controladores equivalentes y replican sin errores: si cae uno, el otro sigue autenticando y resolviendo DNS | DC01 + DC02 replicando sin errores (19/11) | Sí, probado el 19/11 | — |
| DHCP | No. El ámbito está repartido 50/50 entre DHCP01 y DHCP02: reiniciamos primero uno y luego el otro y los clientes siguieron recibiendo IP | Failover 50/50 en estado Normal (19/11); probado en el redimensionado, reiniciando uno y después el otro | Sí, probado el 19/11 y de nuevo el 03/12 a través del relay: con DHCP01 parado, el cliente de la VLAN 50 recibe IP de DHCP02 | — |
| Web | En parte. WEB01 y WEB02 sirven el mismo contenido, pero el reparto por DNS no detecta la caída: si cae uno, quien lo tenga en caché falla hasta que caduca el registro (TTL de 5 minutos) | WEB01 + WEB02 con el mismo contenido (rsync de WEB01 a WEB02 cada 5 minutos) y dos registros DNS para `www.cibernova.local` (round-robin) | En parte: probado el 03/12 (WEB01 apagada, WEB02 responde las 5 peticiones), pero no hay conmutación automática | keepalived (VRRP) con una IP virtual compartida por WEB01 y WEB02 (explicación debajo de la tabla) |
| Base de datos | No para los datos: DB02 tiene una copia al día de DB01. Sí para la escritura: si cae DB01, DB02 solo admite lectura hasta que se convierte en principal a mano | Réplica MariaDB DB01 → DB02 por GTID, sin retraso (comprobada el 02/12) | En parte: los datos están duplicados, pero la conmutación es manual (DT45). Probado el 03/12: con DB01 apagada, DB02 sirve los datos en solo lectura y la réplica se reanuda sola al volver DB01 | Conmutación automática (MaxScale, o un clúster Galera de 3 nodos) |
| Ficheros | No. DFS-N da una sola ruta (`\\cibernova.local\empresa`) que apunta a FILES01 y FILES02, y DFS-R mantiene iguales las dos copias: si cae uno, los clientes usan el otro | DFS-N + DFS-R entre FILES01 y FILES02, con los mismos permisos NTFS y cuotas FSRM (27/11); DFS-R en estado normal el 02/12 | Sí, probado el 03/12: con FILES01 apagada, el espacio de nombres pasa a FILES02 y al volver DFS-R queda en estado normal | — |
| Backups | Sí. La copia está en la VM BACKUP, dentro del mismo servidor físico: si cae el host, se pierden a la vez los datos y su copia | Copia de FILES01 en `\\BACKUP\copias` (disco F: de 100 GB), restaurada con éxito el 30/11 y de nuevo el 04/12, cronometrada (37,8 s); recurso cifrado con SMB desde el 04/12; copia diaria de MariaDB desde DB02. La de ficheros sigue siendo manual | No: la copia no está programada y no hay ninguna fuera del host | Copia programada y otra fuera del host (regla 3-2-1) |
| Ansible / Checkmk | Sí, pero no afecta al servicio: si caen, el usuario no nota nada; solo perdemos automatización y monitorización hasta reconstruirlas desde Git | Configuración en Git, se reconstruyen | No hace falta: su caída no corta el servicio | — |

**Por qué el reparto por DNS de la web no es alta disponibilidad.** `www.cibernova.local` tiene dos registros, uno con la IP de WEB01 (.30) y otro con la de WEB02 (.31). El DNS los va entregando por turnos (round-robin), así que reparte las visitas entre los dos servidores. Pero el DNS no comprueba si un servidor está vivo: si cae WEB01, sigue entregando su IP, y los clientes que la tengan guardada fallan hasta que caduca el registro (5 minutos). Es reparto de carga, no conmutación por error. En la prueba del 03/12, el cliente (curl desde CN-ANSIBLE01) recibía las dos IP y, al fallar la de WEB01, probaba la de WEB02: ninguna de las 5 peticiones falló, aunque algunas tardaron unos segundos más. Un cliente que solo use la primera IP sí fallaría.

**Mejora propuesta: keepalived con una IP virtual.** keepalived usa VRRP, la misma idea que CARP en los firewalls: WEB01 y WEB02 comparten una IP virtual libre de la DMZ y el registro DNS apunta solo a ella. WEB01 la tiene como principal; keepalived comprueba cada pocos segundos que Nginx responde y, si deja de hacerlo, WEB02 asume la IP en uno o dos segundos sin que los clientes cambien nada. Haría falta instalar y configurar keepalived en el playbook `web-01-nginx-sftp.yml` y cambiar el registro DNS. Antes habría que revisar el sentido del rsync, que hoy solo copia de WEB01 a WEB02.

**¿Están resueltos todos los puntos únicos de fallo? No, y con un solo servidor físico no pueden estarlo.** Siguen abiertos el host de Proxmox, la red del aula, la ubicación de los backups y el cortafuegos a nivel de host, porque los dos corren sobre el mismo hipervisor. Los asumimos como riesgo y en la última columna está lo que haría falta en producción.

Ansible y Checkmk son la excepción que aceptamos a propósito: son punto único de fallo, pero su caída no corta ningún servicio y se reconstruyen desde Git.

## 14. Plan para lo que queda de trimestre

**Qué se nos pedía**

El enunciado pide un calendario inicial entregado al profesorado y versionado en Git, y que documentemos cada desfase respecto a él: qué se planificó, qué pasó, por qué, qué medidas tomamos y qué impacto tuvo. También hay que justificar las replanificaciones. La gestión del calendario y los desfases pesa un 10 % de la nota de la Fase 1.

**Qué hicimos**

El calendario del 22/09, el que hicimos al principio con los cinco hitos del enunciado, se queda sin tocar en la [sección 2](#2-calendario-original) para poder comparar lo previsto con lo que pasó. Aquí va el plan de lo que queda, que actualizamos cada vez que cambia. Lo rehicimos el 10/11, con clase los martes y jueves (es la replanificación que justifica el desfase [D4](#4-desfases-respecto-al-calendario)), y lo ajustamos el 12/11 ([D7](#4-desfases-respecto-al-calendario)). Nuestro objetivo es tenerlo todo terminado el 4/12 y dejar desde esa fecha hasta el 14/12 (presentación final) como margen y ensayo de la defensa. Las semanas 1 a 4 están hechas: cómo se cerró cada una está en la columna «Hecho cuando» y en el apartado 14.1.

| # | Semana | Sesiones | Objetivo | Hecho cuando |
| --- | --- | --- | --- | --- |
| S1 | 1 | 10/11, 12/11 | Corregir discos de DHCP y FILES02; instalar Windows Server en DC01 y DC02; promover el dominio | `dcdiag` sin errores en ambos DC |
| S2 | 2 | 17/11, 19/11 | DHCP con failover; red de clientes; DNS de las Linux apuntando a los DC; formatear discos de WEB/DB | La IP, hecha el 23/11: el cliente de prueba recibió 192.168.50.20 por el relay. La unión al dominio con un cliente Windows también está probada |
| S3 | 3 | 24/11, 26/11 | Script de alta desde el CSV (OU, grupos, usuarios, carpetas personales); GPO de contraseñas y perfiles. También lanzar los playbooks de web y MariaDB, que quedaron escritos el 23/11. Estado a 26/11: el script y el alta están hechos, y la parte de contraseñas se cubrió con la PSO de 15 caracteres; el playbook de web se lanzó el 24/11 y el 26/11 y el 27/11 se hicieron las GPO, los perfiles, la réplica de MariaDB y las carpetas personales | 89 usuarios creados y segunda ejecución sin duplicados: hecho el 24/11, con 101 cuentas y una segunda pasada de 0 cambios |
| S4 | 4 | 01/12, 03/12 | 01/12: FILES01 y FILES02 con DFS-N y DFS-R, carpetas y permisos NTFS y ABE según P-01 a P-44. 03/12: WEB01/WEB02, réplica DB01 → DB02 y backups con una restauración de prueba | Pruebas 1 a 15 del Anexo I correctas y, al apagar el servidor principal de cada servicio, el otro responde. Las 15 pruebas se superaron el 01/12 (la 10 se repitió el 02/12) y la revisión final del 02/12 salió correcta; quedan por hacer las pruebas de apagar DB01 y uno de los servidores de ficheros |
| S5 | 4 (viernes) | 04/12, fuera de clase | Cierre: memoria terminada, capturas pegadas, inventario al día y todo subido al repositorio | Documentación completa y entregada el 4/12 |
| S6 | 5 y 6 | 08/12 a 14/12 | Margen para lo que se haya quedado suelto y ensayo de la defensa | Demo ensayada y defensa preparada |

Mientras uno instala, el otro documenta esa misma sesión: así la memoria no se queda para el final. En cada sesión actualizamos la bitácora y el inventario.

### 14.1 Qué es cada tarea del plan y por qué está ahí

Esto es el detalle de la tabla de arriba: un bloque por cada fila, con qué es cada tarea, por qué va donde va y cuándo se da por hecha. Cada tarea está en ese orden porque depende de la anterior: sin dominio no hay usuarios, sin usuarios no hay permisos y sin permisos no se pueden hacer las pruebas del Anexo I.

**Semana 1 (10/11, 12/11) · hecha**

- *Corregir los discos de DHCP y FILES02.* Las dos VMs aparecen con disco de arranque de 0 GB (problema [P2](#12-problemas-encontrados-y-soluciones)). Sin disco no se puede instalar Windows en ellas.
- *Windows Server en DC01 y DC02 y promover el dominio.* Active Directory es la base de todo el Anexo I: usuarios, grupos, GPO y permisos. Se montan dos DC para que la autenticación y el DNS no sean un punto único de fallo.
- *Hecho cuando `dcdiag` no da errores.* `dcdiag` comprueba la salud del dominio, incluidos el DNS y la replicación entre los dos DC. Es la prueba objetiva de que el dominio funciona.

**Semana 2 (17/11, 19/11) · hecha: lo que quedó colgando (red de clientes, DNS de las Linux y discos de datos de WEB y DB) se cerró el 23/11**

- *DHCP con failover.* Dos servidores DHCP que comparten las concesiones, para que si cae uno los equipos sigan recibiendo IP sin repetir direcciones.
- *Red de clientes.* Hace falta para probar el DHCP, unir un equipo al dominio y hacer las pruebas del Anexo I con usuarios reales. Es la VLAN 50 (192.168.50.0/24), ya decidida: el 23/11 se montó el relay en OPNsense y un cliente de prueba recibió IP.
- *DNS de las Linux hacia los DC.* La plantilla usa 8.8.8.8 (problema [P3](#12-problemas-encontrados-y-soluciones)). Con el dominio en marcha, las Linux tienen que resolver los nombres internos, así que se cambia con Ansible.
- *Formatear los discos de datos de WEB y DB* (problema [P4](#12-problemas-encontrados-y-soluciones)). Separa los datos del sistema: se puede ampliar, copiar o restaurar el disco de datos sin tocar el sistema operativo.

**Semana 3 (24/11, 26/11) · hecha**

- *Script de alta desde el CSV.* Es obligatorio en el Anexo I: crea OU, grupos, los 89 usuarios y sus carpetas personales, y tiene que poder relanzarse sin duplicados (idempotente).
- *GPO de contraseñas y perfiles.* El Anexo I pide 12 caracteres en general y 15 para Dirección, Sistemas y cuentas adm. Como un dominio solo tiene una directiva general, los 15 caracteres se hacen con directivas específicas (PSO) por grupo. Los perfiles son móviles para Dirección y Comercial, locales con redirección para el resto y obligatorio para recepcion.bcn.

**Semana 4, primera sesión (01/12) · hecha**

- *FILES01/02 con DFS-N y DFS-R.* DFS-N da el espacio de nombres único `\\<dominio>\empresa` que exige el Anexo I; DFS-R replica los datos entre los dos servidores para que no haya un solo servidor de ficheros.
- *Permisos NTFS y ABE según P-01 a P-44.* Traducen los requisitos de negocio a grupos DL\_ en las ACL. ABE hace que nadie vea las carpetas a las que no tiene acceso.
- *Hecho cuando pasan las pruebas 1 a 8 del Anexo I,* que son las que comprueban permisos de carpetas.

**Semana 4, segunda sesión (03/12) · hecha: la web, la réplica y la primera copia se adelantaron (24/11, 26/11 y 30/11)**

- *Web + SFTP con redundancia y MariaDB con réplica.* Cubren los servicios web y de base de datos del enunciado, duplicados en dos máquinas cada uno.
- *Copias con restauración de prueba.* Una copia que no se ha restaurado nunca no demuestra nada; la restauración es la evidencia.
- *Hecho cuando se apaga el servidor principal y el servicio sigue.* Es la forma de demostrar que no hay punto único de fallo en ese servicio.

**Cierre (04/12) y margen (del 08/12 al 14/12)**

- *Pruebas 9 a 15, capturas y memoria cerrada el 04/12.* Son las pruebas de perfiles, horarios, cuotas y auditoría, que dependen de todo lo anterior. Se hicieron el 01/12 (la 10 se repitió el 02/12), así que el 04/12 queda solo la entrega de la memoria.
- *Del 08/12 al 14/12, día de la presentación,* *solo margen y ensayo.* Si algo se retrasa, se recorta aquí y no en la memoria.

### 14.2 Reparto y entregas semanales

Alex ejecuta la automatización y los servicios Linux (discos, WinRM, DNS de las Linux, script del CSV, agente de Checkmk en Windows, web y BBDD). Berta ejecuta Windows y el Anexo I (DC, DHCP, red de clientes, OU y matriz de permisos, GPO, DFS y copias). En cada tarea, quien no ejecuta documenta esa misma sesión.

A partir de la semana del 16/11 la documentación se entrega y actualiza cada semana: los jueves, al final de la sesión, se revisan bitácora, problemas, desfases e inventario y se hace el commit `docs: bitácora semana N`.

## 15. Anexos

**Qué se nos pedía**

Además de la memoria, el enunciado pide una guía de instalación reproducible del hipervisor, un manual de operación y plan de recuperación, un inventario de servicios, usuarios y grupos, y un anexo de necesidades de IA con las métricas que genera la infraestructura, las tareas repetitivas y las ideas para la Fase 2.

**Qué hicimos**

El manual de operación y las referencias tienen su propia pestaña en este documento y su fichero en el repositorio; el diseño de usuarios y grupos y el script de alta están también en el repositorio. La guía de instalación reproducible del hipervisor, paso a paso, está en la sección 7. Del anexo de necesidades de IA, el documento está en el repositorio: [docs/fase1/anexos/anexo-ia-fase1.md](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/fase1/anexos/anexo-ia-fase1.md).

Documentos que el enunciado pide como entregables propios:

- **Manual de operación y plan de recuperación:** cómo arrancar y parar la infraestructura en orden (DC antes que el resto), y cómo restaurar una VM desde backup. Más información en la pestaña Manual de operación. En GitHub: [docs/fase1/manual-operacion-fase1.md](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/fase1/manual-operacion-fase1.md).
- **Inventario de usuarios y grupos (Anexo I):** diagrama de OU y de anidamiento AGDLP, matriz de permisos (carpetas en filas, grupos en columnas), script de alta y movimientos de personal, evidencias de las 15 pruebas. En GitHub: [docs/fase1/anexos/anexo-i-usuarios-grupos-permisos.md](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/fase1/anexos/anexo-i-usuarios-grupos-permisos.md) (diseño) y [scripts/alta-usuarios.ps1](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/scripts/alta-usuarios.ps1) (script de alta).
- **Anexo de necesidades de IA:** métricas que genera Checkmk, tareas repetitivas detectadas e ideas para la Fase 2. En GitHub: [docs/fase1/anexos/anexo-ia-fase1.md](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/fase1/anexos/anexo-ia-fase1.md).
- **Referencias:** documentación oficial consultada (Proxmox, Ansible, Checkmk, Microsoft). Más información en Referencias. En GitHub: [docs/fase1/referencias-fase1.md](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/fase1/referencias-fase1.md).

Documentos de apoyo añadidos el 04/12:

- **Matriz de verificación P-01 a P-44:** los 44 permisos del Anexo I comparados con las ACL reales de FILES01, con sus figuras y hallazgos. En GitHub: [docs/fase1/anexos/matriz-permisos-p01-p44.md](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/fase1/anexos/matriz-permisos-p01-p44.md).
- **RTO y RPO por servicio:** restauración medida, cifrado de las copias y política de retención. En GitHub: [docs/fase1/operacion/rto-rpo.md](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/fase1/operacion/rto-rpo.md).
- **Web corporativa:** la página y cómo se publica. En GitHub: [web/](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/tree/main/web).

## 16. Aprendizajes, pendientes y riesgos

**Qué se nos pedía**

El enunciado pide documentación viva en Git, que toda decisión técnica quede justificada por escrito y que las fases se construyan unas sobre otras, de modo que podamos defender la coherencia del conjunto. El anexo de IA, además, pide identificar tareas repetitivas e ideas para la Fase 2.

**Qué hicimos**

Esta sección junta lo que se nos queda para después: una treintena de aprendizajes ([16.1](#161-aprendizajes)), una veintena de pendientes con las capturas que nos faltan ([16.2](#162-pendientes-al-cierre-de-la-fase-1)) y unos 25 riesgos y mejoras que pasan a las Fases 2 y 3 ([16.3](#163-riesgos-y-mejoras-para-las-fases-2-y-3)). Algunos riesgos ya están resueltos y lo dicen en su propia línea.

### 16.1 Aprendizajes

- Ansible no instala sistemas: necesita una máquina con SO, red, SSH, Python y su clave autorizada. La plantilla cloud-init resuelve todo eso de una vez.
- Cambiar la red de Proxmox afecta a las VMs al instante: hay que copiar la configuración antes (`/root/interfaces.bak`) y aplicar la etiqueta VLAN justo después.
- Los ficheros largos se escriben con `nano`, no con heredoc: pegados por SSH se cortan.
- Ante un error de API, primero probamos la credencial a mano (`curl`) para separar si falla la herramienta o la cuenta.
- Haríamos distinto: documentar cada sesión el mismo día; algunas filas de la bitácora se nos quedaron con poco detalle.
- Copiar la clave pública a un fichero no da acceso: para entrar por SSH tiene que estar en authorized\_keys (ssh-copy-id). BatchMode=yes lo comprueba sin pedir contraseña.
- Como group\_vars/all/vault.yml se carga para todos los hosts, cualquier comando de Ansible necesita --ask-vault-pass, incluso contra Proxmox.
- En YAML, una expresión con «: » dentro de un when: va entre comillas.
- Drivers VirtIO: con disco y red VirtIO, Windows no ve la tarjeta de red hasta instalar las guest tools de virtio-win ([P12](#12-problemas-encontrados-y-soluciones)).
- El primer DC de un bosque recibe todos los roles FSMO (PDC, RID, Esquema...) y actúa como fuente de hora del dominio; por eso DC01 se sincroniza con NTP externo.
- Doble salto de NTLM: desde un servidor no se pueden usar las credenciales para tocar otro equipo (autorizar el DHCP en AD, crear el failover). Se resuelve con become runas y la cuenta del dominio.
- USN rollback: restaurar un snapshot de un DC que ya replica con otro rompe el dominio. Los snapshots de los DC solo sirven antes de la replicación.
- --limit se aplica a todos los plays de un playbook: los plays cuyos hosts no están en el límite no se ejecutan.
- En los scripts de win\_powershell, la idempotencia se consigue comprobando el estado antes de cambiarlo y poniendo $Ansible.Changed = $false cuando no hay nada que hacer.
- CARP: dos firewalls comparten una IP virtual (VIP). El MASTER la anuncia y, si deja de hacerlo, el BACKUP la asume. El VHID identifica el grupo y no puede repetirse en la misma red: por eso escaneamos el aula antes de elegir el 7.
- pfsync sincroniza el estado de las conexiones (no se cortan al cambiar de firewall) y XMLRPC sincroniza la configuración. Los dos van por una red dedicada (VLAN 99).
- El modo live de un firewall puede levantar un DHCP en la interfaz equivocada. Con link\_down=1 en Proxmox se desconecta el cable virtual sin quitar la tarjeta ([P17](#12-problemas-encontrados-y-soluciones)).
- No hay que expulsar la ISO de un sistema live antes de reiniciar: el sistema en marcha sigue leyendo de ella ([P18](#12-problemas-encontrados-y-soluciones)).
- Bloquear las redes RFC1918 en la WAN solo tiene sentido si la WAN es pública; en el aula la WAN es una red privada.
- Las cookies van por nombre de host, no por puerto: dos webs en localhost con puertos distintos comparten la sesión ([P22](#12-problemas-encontrados-y-soluciones)).
- Con el agente QEMU instalado, qm guest exec configura una Windows desde el shell de Proxmox sin depender del teclado de la consola.
- Un playbook lanzado desde una consola web muere si la consola se reconecta; dentro de tmux sigue en marcha ([P26](#12-problemas-encontrados-y-soluciones)).
- En un corte de red conviene guardar sin aplicar lo que chocaría (las VIP) y tener listo el script de vuelta atrás: el corte se queda en unos segundos.
- Los cambios de RAM y CPU de una VM solo se aplican apagándola y encendiéndola; con servicios redundantes se hace de uno en uno sin cortar el servicio.
- El broadcast DHCP no cruza routers: un servidor DHCP solo reparte IPs fuera de su VLAN a través de un relay.
- AGDLP en la práctica: el permiso se da al grupo local de dominio (DL\_) y las personas entran por su grupo global (G\_). Cambiar a alguien de departamento es cambiarle el G\_, sin tocar ninguna carpeta.
- Una PSO es una directiva de contraseñas que se aplica a unos grupos concretos: así se piden 15 caracteres a Dirección, Sistemas y las cuentas `adm.` sin endurecer todo el dominio.
- Para comprobar permisos hay que mirar la pertenencia efectiva, la que cuenta los grupos anidados; la pestaña «Miembro de» sola se deja fuera lo que se hereda de otro grupo.
- Después de mover una cuenta de OU hay que volver a leerla: la que está en memoria sigue apuntando a la ruta anterior ([P35](#12-problemas-encontrados-y-soluciones)).
- Ansible carga `group_vars` y `host_vars` desde la carpeta del inventario. Si están en otro sitio no avisa: simplemente no aplica esas variables, y la conexión se va por donde no toca ([P36](#12-problemas-encontrados-y-soluciones)).
- GitHub ya no acepta contraseña por HTTPS. Hace falta un token, y conviene que sea fine-grained: limitado a un repositorio, con los permisos justos y con caducidad ([P39](#12-problemas-encontrados-y-soluciones)).
- Un script que crea cuentas se estrena en un dominio aislado, no en el bueno: clonar el DC desde un snapshot anterior a la promoción y ponerlo en una VLAN sin nadie cuesta una clase y evita un desastre.
- La idempotencia no se afirma, se demuestra: la segunda pasada tiene que salir con 0 cambios.
- systemd-timesyncd rechaza los servidores con una distancia raíz mayor de 5 s, y el servicio de hora de Windows anuncia más: para que una Linux del dominio se sincronice con los DC hay que subir RootDistanceMaxSec (P53).
- Si sssd.conf ya arranca nss y pam dentro de sssd (services = nss, pam), los sockets de systemd de SSSD sobran: chocan al arrancar y salen como unidades fallidas (P54).
- En Checkmk, una regla solo se aplica si es del conjunto que usa el servicio: el estrato de Windows va en w32time\_status (no en ntp\_time) y el jitter de las Linux en timesyncd\_time. El nombre se comprueba en check\_ruleset\_name del plugin (P55).
- La consola noVNC no transmite la tecla Mayúsculas desde el navegador, ni con loadkeys: para escribir comandos es mejor el Shell del nodo (xterm.js) y entrar por SSH en la VM (P52).
- Un CRIT no siempre es un problema del servidor: el contador *Global* de DotNet Memory Management de DC01 se quedaba con el valor de los PowerShell de corta duración. Antes de cambiar umbrales, hay que mirar qué procesos hay realmente.
- Para leer una copia guardada en una carpeta compartida, Windows monta el fichero .vhdx con la cuenta de equipo del servidor y con la del administrador conectado, así que las dos necesitan lectura en el recurso, no solo la cuenta que hizo la copia (P48).
- Con WindowsIdentity e Impersonate (una sesión S4U) se puede ejecutar una operación con el token de otro usuario del dominio sin conocer su contraseña. Windows la evalúa con sus grupos reales y, como no es un inicio de sesión interactivo, no le afecta el horario.
- La pestaña Acceso efectivo (Seguridad → Opciones avanzadas) calcula lo que puede hacer un usuario sumando todos sus grupos y los permisos del recurso compartido. Es la forma más rápida de demostrar AGDLP sin conocer la contraseña del usuario.
- El horario de inicio de sesión también bloquea el cambio de contraseña: fuera de horario, Windows responde «usuario o contraseña incorrectos» aunque la contraseña sea correcta (P49).
- Un perfil móvil se guarda en una carpeta con el sufijo de la versión del perfil (javier.lozano.V6). En un perfil obligatorio, el fichero NTUSER.MAN no se modifica al cerrar sesión, y por eso los cambios no se guardan.
- New-Item -Force pide también permiso para sobrescribir, así que en una carpeta donde solo se pueden crear ficheros falla aunque crear esté permitido (P51).
- OpenSSH se niega a usar un fichero config que otra cuenta del equipo puede modificar. En un PC donde no somos administradores, -F NUL hace que ssh no lea ningún config y nos deja abrir el túnel igualmente (P57).
- Un aviso de Checkmk no siempre habla del servicio: en el NTP Time de proxmoxAB la hora era correcta y solo avisaba del tiempo desde la última sincronización. Hay que leer el texto del aviso antes de tocar nada.
- Probar la redundancia de verdad (apagar el principal) enseña cosas que el diseño no dice: la web por DNS round-robin no falla, pero algunas peticiones tardan unos segundos porque el cliente espera a que caiga la primera IP; DB02 sigue sirviendo, pero solo para leer; y el cliente DFS cambia solo a FILES02 (se ve con dfsutil cache referral).
- Las directivas de «Denegar el inicio de sesión» sustituyen la lista entera, no la amplían: si no se vuelve a poner Invitados, se pierde el valor por defecto de Windows. Y un «denegar» gana siempre a un «permitir».
- El doble salto también aparece con WinRM y Kerberos: un script lanzado en remoto en DC01 no puede abrir a su vez una sesión en FILES01 con las mismas credenciales. Por eso el script de movimientos se lanza desde el escritorio de DC01 (P64).
- Con el relay DHCP, el registro de auditoría de cada servidor (DhcpSrvLog) es la forma más directa de saber quién ha respondido a un cliente, incluso cuando el cliente no tiene agente.
- Comprobar contra el servidor y no contra el diseño: al comparar la matriz P-01 a P-44 con las ACL reales salieron cinco carpetas que el playbook nunca creó. Y una captura con las primeras filas de una exportación no demuestra que algo exista.
- Una variable repetida en el vault no da ningún error: Ansible usa la última sin avisar (P65).
- Separar la cuenta de la automatización (cnadmin) de las personas evita que Ansible dependa de la cuenta personal de un integrante (DT49).

### 16.2 Pendientes al cierre de la Fase 1

- [x] Anotar en [D9](#4-desfases-respecto-al-calendario) por qué se montaron los firewalls el 17/11 en lugar de DC02.
- [ ] Repetir el failback (encender FW01 después de la prueba) y capturar *Virtual IPs: Status* en FW01 con las cuatro VIP en MASTER y en FW02 otra vez en BACKUP. La captura del failback que había se borró porque era idéntica a la 34.
- [x] Hecho: anotar en la [sección 7](#7-hipervisor-proxmox-guía-de-instalación-reproducible) los datos de la instalación de Proxmox que siguen sin anotar (número de interfaces de red, ISO, USB, BIOS/UEFI, disco y sistema de ficheros); el RAID ya está anotado.
- [ ] Pegar en [la 6.3](#63-configuración-en-proxmox) el /etc/network/interfaces actual de proxmoxAB en lugar del esquema, comprobar si sigue activo ip\_forward (sysctl net.ipv4.ip\_forward) y subir la copia a docs/configuracion/proxmox/interfaces, donde ya hay una versión que hay que comparar con la actual ([sección 6.3](#63-configuración-en-proxmox)).
- [ ] Probar la conmutación del relay DHCP: apagar FW01, comprobar que FW02 toma la VIP .50.1, arrancar la VM 120 y ver que recibe IP, y volver a encender FW01. Corta un par de minutos el tráfico que pasa por los firewalls (internet y entre VLAN); la consola de Proxmox no se ve afectada.
- [x] VM 120 (cliente de prueba de la VLAN 50): decidido el 03/12 no borrarla y mantenerla como cliente de pruebas (DT48).
- [x] Hecho: todas las contraseñas (root de FW01 y FW02, CARP, Administrador y DSRM) están cifradas en el vault y ninguna está en claro en el repositorio.

  Las de FW01, FW02, CARP y DSRM se añadieron con el commit chore(vault) del 03/12. vault-nuevas-variables.txt era solo una plantilla de trabajo y no está en el repositorio. El 04/12 había dos líneas vault\_dsrm\_password: se dejó una sola y esa contraseña se fijó con ntdsutil en DC01 y DC02 (P65).
- [ ] Revisar la batería (BBU) de la controladora PERC H710 desde Ctrl+R o iDRAC.
- [ ] Vigilar la temperatura de proxmoxAB: el 02/12 las zonas 0 y 1 estaban en 70-71 °C (aviso a 70 °C y crítico a 80 °C). El nodo no tiene lm-sensors, así que solo se ve en Checkmk. La ventilación del aula no se puede mejorar: queda como limitación del entorno y, si se acerca a 80 °C, hay que apagar las VMs que no hagan falta.
- [ ] Después de la entrega, cuando todo lleve unos días estable, borrar los 22 snapshots pre-\* de noviembre (pre-ad, instalado-limpio, pre-dc02, pre-promocion, pre-dominio y pre-usuarios) por el riesgo de USN rollback.
- [ ] Fase 3: permitir el DNS de la DMZ hacia los DC al sustituir la regla temporal.
- [ ] Comprobar en GitHub que el token antiguo de la VM Ansible aparece como revocado. Desde el 02/12 se sube con uno nuevo, que también hay que revocar cuando deje de hacer falta.
- [ ] Arrancar el agente de QEMU de PC01 (servicio QEMU-GA: Servicios, inicio Automático, Iniciar) desde la sesión local; opcionalmente, subir PC01 a 6 GB de RAM y 4 vCPU (ver [P47](#12-problemas-encontrados-y-soluciones)).
- [x] Apagar el servidor principal de la web (WEB01), la base de datos (DB01) y los ficheros (FILES01) y comprobar que el otro responde, con captura del antes y el después. Es el criterio de cierre de S4 (sección 14). Hecho el 03/12 (apartado 11.9).
- [ ] Vigilar el servicio DotNet Memory Management de DC01, reconocido en Checkmk el 02/12: si vuelve a subir fuera de las ejecuciones de Ansible o de los scripts, revisarlo.
- [ ] Con nuria.sala (Administración): gpresult /r para ver las tres GPO, las unidades G:, S: y H:, la redirección de Documentos y Escritorio a su carpeta personal y la prueba 5 (no ve Nóminas).
- [ ] Documentar en su apartado la unión offline (djoin) de PC01 al dominio.
- [ ] Programar la copia de FILES01 y guardar otra fuera del host Proxmox (apartado 11.6).
- [ ] Después de la demostración, borrar de FILES01 los ficheros de prueba y el perfil javier.lozano.V6 (la lista está en el apartado 11.7).
- [ ] Añadir al manual de operación cómo se promueve DB02 a mano si cae DB01. El resto ya está hecho: matriz de permisos (Anexo I, apartado 4), plan de recuperación (manual de operación, apartados 5 y 6), referencias, script de movimientos (docs/fase1/anexos/movimientos-personal.md) y diagramas de OU y AGDLP.
- [x] Aviso de hora de DC01 en Checkmk: decidido el 03/12 dejarlo como está, porque es secundario (desfase de 0,2-0,3 s, sección 10).
- [ ] Después de la entrega, aplicar las actualizaciones pendientes de DB01, DB02 y CMK (entre 15 y 39 paquetes cada una), con un snapshot antes.
- [ ] Antes de mediados de mayo de 2027, ampliar o sustituir la licencia de evaluación de los 7 Windows Server (sección 16.3).
- [x] Alex, antes de la entrega: prueba 7 tal como la escribe el Anexo, con luis.alvarez y ester.guillen (restablecer sus contraseñas con cambio obligatorio y dejar un documento cada uno en RRHH\\Buzon\_Documentacion). Hecho el 03/12 (apartado 11.9).
- [x] Alex, antes de la entrega: prueba 12, evidencia del aviso al 90 % de la cuota. Hecho el 03/12 (apartado 11.9) y fichero de prueba borrado el 04/12.
- [x] Alex, antes de la entrega: informes HTML de CN-C-Puestos-Sin-Admin y CN-C-Servicio-Sin-Inicio (GPMC → Guardar informe) en docs/configuracion/gpo/. Hecho el 03/12.
- [x] Alex, antes de la entrega: subir la página corporativa estática por SFTP con deploy (DT46), con captura de la conexión SFTP real y de ssh deploy@192.168.100.30 denegado. Hecho el 04/12 (apartado 11.10).
- [x] Alex, antes de la entrega: copia de MariaDB con mysqldump y prueba de restauración. Hecho el 03/12 con mariadb-dump desde DB02; gestionada con Ansible desde el 04/12.
- [ ] Berta: decidir la política de retención de las copias de ficheros. El resto está hecho el 04/12: cifrado SMB en el recurso de copias, restauración cronometrada y RTO/RPO por servicio (apartado 11.10).
- [ ] Subir a docs/diagramas/ los diagramas del Anexo I (OU y anidamiento de grupos). Las capturas de la consola DFS están hechas (04/12, apartado 11.10).
- [ ] Berta: actualizar [docs/fase1/anexos/anexo-i-usuarios-grupos-permisos.md](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/docs/fase1/anexos/anexo-i-usuarios-grupos-permisos.md) (hecho el 04/12: cabecera, svc\_backup y apartado 7) y actualizar el mapa de decisiones (figura 5.1), que tiene 41, con DT42 a DT50.
- [ ] Berta, opcional si hay tiempo: clúster anidado con QDevice en VMs nuevas, sin tocar proxmoxAB.
- [ ] Subir las 19 capturas del 03/12 que todavía no están en el repositorio: a1-redundancia (11), a4-relay-dhcp (5) y a5-capturas (3), en docs/img/fase1/03-12/. Son las figuras 11.9.1 a 11.9.16 y 11.9.36 a 11.9.38, cuyos enlaces ya apuntan ahí.
- [ ] Aplicar los movimientos M1 a M4 cuando lo indique el profesorado, uno a uno, con -WhatIf primero (docs/fase1/anexos/movimientos-personal.md).
- [ ] Crear en files-01-dfs.yml las cinco carpetas del diseño que faltan (Direccion\\Actas, Administracion\\Contabilidad, Comercial\\Clientes, Marketing\\Diseno y Sistemas\\Privado), o justificar que no se crean (matriz P-01 a P-44, hallazgo 1).
- [ ] Revisar la pertenencia completa de los DL\_ (C:\\Temp\\agdlp-miembros-dl.csv en FILES01) para pasar a «Comprobado» los 22 permisos comprobados solo en NTFS, probar con un becario en PC01 que el denegar de Proyectos funciona y comparar las ACL de FILES02 con las de FILES01 (DFS-R las replica, pero no lo hemos comprobado).
- [ ] Crear DL\_Personales\_L con G\_Empleados dentro, para que la raíz de Personales siga AGDLP.
- [ ] Después de la entrega, rotar todas las credenciales, empezando por la contraseña del vault (manual de operación, apartado 7).

**Capturas que nos faltan** (se guardan en `docs/img/fase1/`):

- [ ] Proxmox: controladora RAID con el volumen RAID 10 y resumen del nodo (CPU, RAM y versión 9.2.2). Las VMs, el almacenamiento y los snapshots ya están en la captura de la verificación final del 02/12.
- [ ] Problemas: el mensaje de error de cada uno, cuando lo tengamos, y la misma pantalla funcionando.
- [ ] [P27](#12-problemas-encontrados-y-soluciones): en la VM Ansible, `ansible <host> -m shell` pidiendo la contraseña del Vault y, al lado, la misma comprobación hecha con `ssh alex@<host>` sin pedirla.

### 16.3 Riesgos y mejoras para las Fases 2 y 3

- Tráfico entre VLAN 40 y DMZ sin filtrar: limitar la DMZ a DB01/DB02 en el puerto de la base de datos.
- `host_key_checking = False` en Ansible y clave SSH sin contraseña: aceptados en laboratorio, a revisar en la Fase 3.
- El secreto de automation se compartió fuera del entorno durante una sesión de ayuda: rotarlo.
- Resuelto el 02/12: el agente de Checkmk funcionaba sin TLS y la salida viajaba sin cifrar. Ahora el Agent Controller está registrado con checkmk-02-registro-tls.yml (sección 10).
- Sobreasignación del almacenamiento thin (unos 1,6 TiB asignados sobre 1,49 TiB): vigilar el uso real con Checkmk.
- Fase 2: Checkmk ya genera métricas de todos los hosts Linux, base para las alertas predictivas.
- [proxmox-vms-windows.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/proxmox-vms-windows.yml) borra las VMs Windows sin la etiqueta ws2025: si alguien quita la etiqueta a una VM ya instalada, el playbook la destruiría. Mejora: pedir una variable de confirmación antes de borrar.
- El repositorio de Ansible solo existe en la VM Ansible (resuelto el 24/11: la VM trabaja ya sobre un clon de GitHub, así que los playbooks están también fuera del servidor).
- Resuelto el 19/11: DC02 replica con DC01, así que DC01 ya no es un punto único de fallo para la autenticación ni el DNS interno.
- Snapshots de los DC: restaurarlos después de la replicación provoca un USN rollback. Mitigación: borrarlos tras promover DC02 y usar el servidor BACKUP para las copias de AD.
- WinRM por HTTP con NTLM: el contenido va cifrado, pero no se verifica la identidad del servidor. Fase 3: WinRM por HTTPS con certificado.
- Contraseña del vault en /dev/shm: legible por quien acceda a la VM Ansible con ese usuario o con root mientras dura la sesión. Mitigación: permisos 600 y borrarla al terminar.
- [cibernova-dominio.yml](https://github.com/alex-gutierrezz/Proyecto-Intermodular-Berta-Sipek-Alex-Gutierrez/blob/main/ansible/playbooks/cibernova-dominio.yml) cambiaba la red de Proxmox para poner en él el relay de la VLAN 50, y la zona inversa 50 ya estaba creada en DC01. Resuelto: ese paso está comentado y el relay de la VLAN 50 está en OPNsense.
- La sincronización XMLRPC tiene «Verify peer» desactivado: FW01 no comprueba el certificado de FW02. Va por la VLAN 99 dedicada; Fase 3: certificados propios y verificación activada.
- Proxmox llega a las VLAN 50 y 100 por rutas estáticas hacia la VIP 192.168.40.1: si caen los dos firewalls, pierde esas redes, aunque conserva su acceso por vmbr0.
- FW01 y FW02 corren en el mismo Proxmox: la HA cubre la caída de una VM o de OPNsense, no la del host ([sección 13](#13-redundancia-y-puntos-únicos-de-fallo)).
- Regla flotante TEMPORAL que permite todo desde CLIENTES y DMZ: cuando los firewalls den servicio, la DMZ podrá llegar a los servidores. Fase 3: reglas mínimas por servicio y origen.
- La regla SYNC permite todo entre FW01 y FW02 y la sincronización XMLRPC usa la cuenta root. Mejora: limitar la regla a pfsync y HTTPS y usar un usuario dedicado a la sincronización.
- La web de OPNsense se administra por la LAN de servidores con un certificado autofirmado. Fase 3: limitar el acceso a la web a la máquina de administración.
- Las contraseñas iniciales de las 101 cuentas están en un CSV dentro de DC01 (`C:\CiberNova\credenciales\`), con la herencia cortada y acceso solo para Administradores y SYSTEM. Mientras exista, quien sea administrador del dominio puede leerlas. Mitigación: borrarlo al terminar las pruebas 1 a 15. Fase 3: entregarlas por otro medio y no dejar fichero. Resuelto el 02/12: el CSV se borró y en C:\\CiberNova\\credenciales no queda ningún fichero. El 04/12 la carpeta ya no existe (Test-Path devuelve False).
- El token de GitHub de la VM Ansible permite escribir en el repositorio y caduca a los 30 días. Mitigación: revocarlo en cuanto deje de hacer falta y no copiarlo a ningún otro sitio. El 02/12 se sustituyó por un token nuevo; falta comprobar en GitHub que el antiguo aparece revocado.
- Los snapshots `pre-usuarios` de DC01 y DC02 tienen el mismo riesgo de USN rollback que los anteriores: solo sirven como vuelta atrás inmediata, y hay que borrarlos cuando el dominio lleve unos días estable.
- `auditor.ext` está deshabilitada y caduca el 1/7/2027, cuando acaba la Fase 3. Así, si alguien olvida deshabilitarla al terminar la auditoría, deja de funcionar sola. Solo hay que habilitarla cuando empiece la auditoría.
- La web no conmuta sola: el reparto es por DNS, con dos registros `www.cibernova.local` (.30 y .31) y TTL de 5 minutos. Si cae un servidor, los clientes que lo tengan en caché fallan hasta que caduca el registro. Mejora: keepalived con una IP flotante.
- El rsync de WEB01 a WEB02 va en un solo sentido y con `--delete`: lo que se suba por SFTP a WEB02 se borra a los 5 minutos. Mitigación: subir siempre a `web01`. Mejora: copia bidireccional.
- Temperatura del servidor: el 02/12 las zonas 0 y 1 estaban en 70-71 °C, con el crítico a 80 °C, y el nodo no tiene lm-sensors, así que solo se ve en Checkmk. La ventilación del aula no depende de nosotros. Mitigación: vigilarla y, si se acerca a 80 °C, apagar las VMs que no hagan falta.
- La copia de FILES01 solo conserva la última versión y está en un disco del mismo host Proxmox. Mitigación: programarla y guardar otra fuera del host. Mejora para la Fase 3: valorar cómo conservar varias versiones.
- recepcion.bcn es una cuenta compartida que no puede cambiar su contraseña, y ahora tiene la de prueba que le pusimos para poder escribirla en la consola (P50). Además, mientras no se limite con LogonWorkstations, puede iniciar sesión en cualquier puesto. Mitigación: cambiarle la contraseña al cerrar las pruebas y decidir si solo puede entrar en CN-PC01.
- En FILES01 quedan ficheros de prueba, uno de ellos en Proyectos\\Sanitario. No tienen datos reales, pero hay que borrarlos después de la demostración para que no se confundan con documentos de la empresa.
- Los 7 Windows Server usan la licencia de evaluación. El 02/12 les quedaban entre 164 y 171 días, así que caducan hacia el 15-22 de mayo de 2027, antes de que acabe la Fase 3 (01/07/2027). Al caducar, Windows empieza a apagarse solo cada cierto tiempo. Mitigación: comprobar antes de mayo si se puede ampliar el periodo de evaluación y, si no, decidir con el profesorado qué licencia usar.
- Escritorio remoto activado en DC01 (DT47): en la Fase 3, limitar el 3389 a la IP de gestión y revisar quién puede entrar por RDP en los DC.
- CIBERNOVA\\Administrador queda fuera de las GPO de inicio de sesión como acceso de emergencia (DT43): en la Fase 3, contraseña larga guardada en el vault, auditoría de sus inicios de sesión y, si se puede, renombrarlo.
- Base de datos sin conmutación automática (DT45): si en la Fase 2 la web o la IA escriben en MariaDB, hace falta promoción automática (MaxScale u Orchestrator) o un clúster Galera.
- Script de movimientos solo desde DC01 (DT44): para lanzarlo desde Ansible, configurar delegación Kerberos restringida hacia FILES01 y FILES02.
- La cuenta cnadmin la comparten los dos integrantes y tiene sudo en todos los Linux (DT49), y la cuenta alex sigue activa en la VM Ansible. Mitigación: rotar su clave y su contraseña tras la entrega. Fase 3: auditar su uso y quitar alex de la VM Ansible.
- El repositorio es público y contiene el vault cifrado: su seguridad depende solo de la contraseña del vault. Mitigación: rotar todas las credenciales tras la entrega, la del vault la primera.
- En FILES01 faltan cinco carpetas del diseño: si alguien las crea a mano, sin el playbook, heredarán permisos que nadie ha revisado. Mitigación: crearlas solo con files-01-dfs.yml.
- La raíz de Personales da permiso directo a G\_Empleados, fuera de AGDLP. Mejora: DL\_Personales\_L.
