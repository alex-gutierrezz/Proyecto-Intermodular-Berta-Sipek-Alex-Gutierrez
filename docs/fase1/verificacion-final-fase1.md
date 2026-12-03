# Verificación final de la infraestructura · Fase 1

Revisión de todos los servidores frente a los requisitos de la Fase 1, hecha el 02/12/2026 antes de la entrega. La hicimos desde la VM Ansible (CN-ANSIBLE01) con playbooks que solo consultan, sin cambiar nada, y desde Checkmk. Las capturas están en [`img/fase1/02-12/11-verificacion-final/`](../img/fase1/02-12/11-verificacion-final/) y son las figuras 11.8.13 a 11.8.21 de la [memoria](memoria-fase1.md) (apartado 11.8).

## Resumen

| Bloque | Resultado |
| --- | --- |
| Red, cortafuegos y Proxmox | Correcto |
| Web (WEB01 y WEB02), SFTP y rsync | Correcto |
| Bases de datos (DB01 y DB02) | Correcto |
| Linux en el dominio (DB01, DB02 y CMK) | Correcto |
| Active Directory (DC01 y DC02) | Correcto, con 2 avisos menores |
| DHCP (DHCP01 y DHCP02) | Correcto |
| Ficheros (FILES01 y FILES02) | Correcto |
| Copias (BACKUP) | Correcto |
| Monitorización (Checkmk) | 16 de 16 equipos en UP, 463 servicios en OK y 3 avisos conocidos |

## 1. Red y Proxmox

Capturas: [`31-verificacion-linux-red-proxmox.jpg`](../img/fase1/02-12/11-verificacion-final/31-verificacion-linux-red-proxmox.jpg) y [`32-verificacion-rsync-bd-hora-proxmox-dns.png`](../img/fase1/02-12/11-verificacion-final/32-verificacion-rsync-bd-hora-proxmox-dns.png).

- Todas las IP responden. La puerta de enlace 192.168.40.1 contesta con la MAC virtual de CARP (`00:00:5e:00:01:28`), es decir, por la VIP de FW01 y FW02. La salida a internet funciona.
- Proxmox VE 9.2.2 (`pve-manager/9.2.2/b9984c6d90a4bd80`, núcleo 7.0.2-6-pve). Orden de arranque FW → DC01 → DC02 → DHCP → FILES y BACKUP → Ansible y CMK → WEB y DB. RAM: 73 de 125 GB. Hora sincronizada con chrony (estrato 2).

## 2. Web, SFTP y rsync

- WEB01 y WEB02 responden HTTP 200 desde la VLAN 40 y sirven el mismo contenido (mismo md5).
- El usuario `deploy` está enjaulado en SFTP. El rsync de cada 5 minutos se ejecutó 6 veces en la última media hora.

## 3. Bases de datos

- MariaDB con binlog en DB01 y DB02.
- Usuarios `cibernova_web@192.168.100.%` y `repl@192.168.40.41`.
- Réplica en la posición GTID 0-1-8 en las dos y 0 segundos de retraso. WEB01 llega al puerto 3306 de las dos.

## 4. Linux en el dominio

- DB01, DB02 y CMK unidos a `cibernova.local`; `sudo` solo para G_Adm_Sistemas; SSH sin contraseña.
- DNS apuntando a DC01 y DC02. Tienen actualizaciones pendientes (entre 15 y 39 paquetes por equipo), que se aplicarán después de la entrega.

## 5. Active Directory

Capturas: [`33-verificacion-dc01-ad-usuarios-politicas-gpo.jpg`](../img/fase1/02-12/11-verificacion-final/33-verificacion-dc01-ad-usuarios-politicas-gpo.jpg), [`34-verificacion-dc02-dhcp01-dhcp02.png`](../img/fase1/02-12/11-verificacion-final/34-verificacion-dc02-dhcp01-dhcp02.png) y [`35-verificacion-dcdiag-sysvol-replicacion.png`](../img/fase1/02-12/11-verificacion-final/35-verificacion-dcdiag-sysvol-replicacion.png).

- Nivel funcional Windows Server 2025; DC01 tiene los roles FSMO y los dos DC son catálogo global.
- 89 usuarios activos, todos con H:; 16 con perfil móvil; por sede, Barcelona 65, Madrid 13 y Valencia 11.
- 6 cuentas `adm.`; recepcion.bcn activa, limitada a CN-PC01 y con perfil obligatorio; auditor.ext deshabilitada (caduca el 01/07/2027); cuentas de servicio correctas; OU Bajas vacía.
- 28 grupos G_ y 62 DL_, todos con el ámbito correcto y ninguno vacío.
- Directiva de contraseñas: 12 caracteres, complejidad, historial de 10, 90 días y bloqueo a los 5 intentos durante 15 minutos. PSO de 15 caracteres para G_Sistemas, G_Direccion y G_Adm_Sistemas.
- Becarios: caducan el 01/07/2027, tienen 35 horas por semana y no están en los grupos de su departamento.
- GPO CN-U-Unidades, CN-U-Redireccion y CN-C-Puestos vinculadas.
- DNS integrado en AD con reenviadores 8.8.8.8 y 1.1.1.1.
- dcdiag: 28 pruebas superadas en cada DC; SYSVOL en estado normal en los dos; repadmin sin errores.

**Avisos menores:**

- DC01, prueba DFSREvent: eventos 5008 y 5014 del arranque, porque DC02 arranca después que DC01. No afecta: SYSVOL está en estado normal.
- DC02, prueba SystemLog: un evento 19 del KDC (no hay certificado para PKINIT, el inicio de sesión con tarjeta inteligente). No usamos tarjetas inteligentes, así que no afecta.

## 6. DHCP

- Ámbito 192.168.50.20-250; opciones 3 = .50.1, 6 = .10 y .11, 15 = `cibernova.local`; concesión de 8 días.
- Conmutación por error en equilibrio de carga al 50 %, estado Normal. CN-PC01 tiene concesión (192.168.50.135).

## 7. Servidores de ficheros

Capturas: [`36-verificacion-files-estructura-auditoria-herencia.png`](../img/fase1/02-12/11-verificacion-final/36-verificacion-files-estructura-auditoria-herencia.png) y [`38-verificacion-files-recursos-dfs-fsrm-dc02.png`](../img/fase1/02-12/11-verificacion-final/38-verificacion-files-recursos-dfs-fsrm-dc02.png).

- Recurso `empresa` (espacio de nombres DFS) en los dos servidores, con enumeración basada en acceso; `Perfiles$` en FILES01, también con ABE.
- F: con 99,4 GB libres de 100 GB.
- DFS-R de la carpeta Empresa en estado 4 (normal), con conexiones entrantes y salientes entre FILES01 y FILES02.
- 89 cuotas FSRM: 65 de 2 GB, 20 de 5 GB y 4 de 500 MB, con aviso al 90 %; plantillas CN-Personal-500MB, 2GB y 5GB.
- Estructura Comun, Departamentos, Personales (89 carpetas) y Proyectos.
- Auditoría (Todos, correcto y error) en Nominas, Expedientes y Sanitario; se registran accesos auditados (evento 4663 ese mismo día a las 18:00).
- Herencia cortada en Intercambio, Comite_Seguridad, Nominas y en las carpetas personales.

## 8. Copias

Captura: [`37-verificacion-backup-y-estado-windows.png`](../img/fase1/02-12/11-verificacion-final/37-verificacion-backup-y-estado-windows.png).

- Última copia correcta de FILES01 el 30/11 a las 18:56 (eventos 4 y 14).
- `F:\copias` en BACKUP: 19 ficheros, 111,2 MB; herencia cortada; Modificar para G_Svc_Backup y Control total para G_Adm_Sistemas, además de SYSTEM y Administradores, y lectura para Admins. del dominio y la cuenta de equipo de FILES01.

## 9. Estado común de los Windows

- Los 7 servidores con IP fija, puerta de enlace .40.1, DNS cruzados, en el dominio y con WinRM, el agente de Checkmk y el agente QEMU en marcha.
- Licencia de evaluación con 164 a 171 días restantes.

## 10. Monitorización

Checkmk: 16 de 16 equipos en UP, 463 servicios en OK y 3 avisos:

1. Temperatura de proxmoxAB: depende de la ventilación del aula, que no podemos cambiar.
2. NTP Time de proxmoxAB: solo avisa del tiempo desde la última sincronización; la hora es correcta.
3. Desfase horario de DC01 frente a es.pool.ntp.org (unos -0,2 s). Falta decidir si se sube el umbral o se acorta el intervalo de sincronización.

## Pendiente

- Decidir qué se hace con el aviso de hora de DC01.
- Aplicar las actualizaciones de las Linux después de la entrega.
- Después de la entrega: borrar los snapshots `pre-*` y revisar la batería de la PERC.
- Antes de mediados de mayo de 2027: resolver la licencia de evaluación de los Windows Server, que caduca antes del fin de la Fase 3.
