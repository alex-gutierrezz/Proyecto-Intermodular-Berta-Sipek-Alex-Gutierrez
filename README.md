# Proyecto Intermodular · CiberNova Solutions · Grupo 7

Infraestructura virtualizada, redundante y documentada para CiberNova Solutions (89 empleados, sedes en Barcelona, Madrid y Valencia).

**Equipo:** Berta Sipek y Alex Gutiérrez (ASIR)
**Fase actual:** Fase 1 · Infraestructura (entrega interna 4/12/2026)

## Índice del repositorio

| Ruta | Contenido |
| --- | --- |
| [`Fase 1 — Infraestructura CiberNova (Documentación).pdf`](<Fase 1 — Infraestructura CiberNova (Documentación).pdf>) | La memoria de la Fase 1 en PDF, para leerla o imprimirla sin GitHub |
| [`docs/fase1/memoria-fase1.md`](docs/fase1/memoria-fase1.md) | Memoria de la Fase 1: calendario, bitácora, desfases, decisiones técnicas, inventario, problemas y soluciones |
| [`docs/fase1/guia-ad-dns-dhcp.md`](docs/fase1/guia-ad-dns-dhcp.md) | Guía de Active Directory, DNS y DHCP con Ansible: orden de ejecución, seguridad y problemas típicos |
| [`docs/fase1/anexos/anexo-i-usuarios-grupos-permisos.md`](docs/fase1/anexos/anexo-i-usuarios-grupos-permisos.md) | Diseño del Anexo I: OUs, grupos AGDLP y matriz de permisos |
| [`docs/fase1/manual-operacion-fase1.md`](docs/fase1/manual-operacion-fase1.md) | Manual de operación de la Fase 1 |
| [`docs/fase1/anexos/anexo-ia-fase1.md`](docs/fase1/anexos/anexo-ia-fase1.md) | Anexo de necesidades de IA: datos que genera la infraestructura, tareas repetitivas e ideas para la Fase 2 |
| [`docs/fase1/verificacion-final-fase1.md`](docs/fase1/verificacion-final-fase1.md) | Verificación final de todos los servidores frente a los requisitos de la Fase 1 (02/12) |
| [`docs/fase1/referencias-fase1.md`](docs/fase1/referencias-fase1.md) | Referencias consultadas |
| [`docs/img/fase1/`](docs/img/fase1/) | Capturas que se enlazan desde la memoria |
| [`docs/historico/propuesta-inicial.pdf`](docs/historico/propuesta-inicial.pdf) | Propuesta inicial de la Fase 1, superada por el diseño actual (ver [«Propuesta inicial» en la sección 4 de la memoria](docs/fase1/memoria-fase1.md#4-desfases-respecto-al-calendario)) |
| [`ansible/`](ansible/) | Inventario, variables y playbooks de Ansible (secretos cifrados con Ansible Vault) |
| [`docs/configuracion/proxmox/`](docs/configuracion/proxmox/) | Copia de la configuración de red de proxmoxAB (bridges y VLANs), con la versión anterior en `docs/historico/` |
| [`scripts/`](scripts/) | Scripts del Anexo I: alta de usuarios desde el CSV (`alta-usuarios.ps1`) y GPO (`gpo-cibernova.ps1`) |

## Diagrama de red

![Red de la Fase 1 de CiberNova en proxmoxAB](docs/diagramas/red-fase1.svg)

> Fuente editable: [`docs/diagramas/red-fase1.dot`](docs/diagramas/red-fase1.dot) (Graphviz).
> Para regenerarlo: `dot -Tsvg docs/diagramas/red-fase1.dot -o docs/diagramas/red-fase1.svg`

## Estado de la Fase 1

| Bloque | Estado |
| --- | --- |
| Hipervisor Proxmox con RAID | Hecho |
| Red: VLAN 40, 50, 99 y DMZ (VLAN 100) y NAT | Hecho |
| Firewalls OPNsense FW01 y FW02 en alta disponibilidad (CARP) | Hecho (19/11), con failover probado |
| Plantilla Ubuntu 24.04 con cloud-init | Hecho |
| Ansible + Vault | Hecho |
| Monitorización con Checkmk (alta automática) | Hecho: 16 equipos, agentes registrados con TLS (02/12) |
| VMs Windows Server 2025 | Hecho; licencia de evaluación hasta mediados de mayo de 2027 |
| Active Directory + DNS | Hecho: DC01 y DC02 replican, estructura de OU, usuarios del Anexo I, grupos AGDLP, PSO, GPO y perfiles |
| DHCP con failover | Hecho (19/11), con relay para la VLAN 50 |
| Ficheros con DFS | Hecho (27/11): DFS-N y DFS-R entre FILES01 y FILES02, permisos NTFS y cuotas FSRM |
| Web (Nginx y SFTP) y base de datos (réplica MariaDB DB01 → DB02) | Desplegadas con Ansible |
| Servidores Linux en el dominio (DB01, DB02 y CMK) | Hecho (26/11) con realmd y SSSD |
| Puesto cliente PC01 (Windows 11) | En el dominio desde el 27/11 |
| Pruebas del Anexo I | Hechas (01/12): 15 de 15 superadas; la prueba 10 se repitió el 02/12 |
| Copias de seguridad | Copia manual de FILES01 en BACKUP, restaurada con éxito (30/11); falta programarla y guardar otra fuera del host |
| Verificación final | Hecha (02/12): todo correcto, ver [`docs/fase1/verificacion-final-fase1.md`](docs/fase1/verificacion-final-fase1.md) |

## Cómo se trabaja en este repositorio

- Commit al final de cada sesión de clase, con [Conventional Commits](https://www.conventionalcommits.org/es/) (`feat:`, `fix:`, `docs:`, `chore:`).
- Ningún secreto en claro: las contraseñas van en `ansible/inventory/group_vars/all/vault.yml`, cifrado con Ansible Vault.
- Las capturas se guardan en `docs/img/fase1/`, en una carpeta por sesión (`dd-mm/`) y dentro, una subcarpeta por tema.

