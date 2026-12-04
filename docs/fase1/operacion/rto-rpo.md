# RTO y RPO de los servicios · Fase 1 (04/12/2026)

## Qué significan

- **RPO (Recovery Point Objective):** cuántos datos se pueden perder si un servicio cae. Es el tiempo que pasa entre el último punto recuperable (réplica o copia) y el fallo.
- **RTO (Recovery Time Objective):** cuánto se tarda en volver a tener el servicio funcionando después del fallo.

Ejemplo: si la última copia de los ficheros es del 30/11 y el servidor se pierde el 04/12, el RPO de esa copia son 4 días de cambios. Si restaurarla tarda 40 segundos, ese es su RTO.

## Tabla por servicio

| Servicio | Mecanismo | RPO | RTO | Cómo se ha obtenido |
|---|---|---|---|---|
| Active Directory | 2 DC (DC01 y DC02) con replicación | Casi 0 (los cambios se replican entre los dos DC) | Inmediato para autenticar: el otro DC sigue respondiendo | Diseño; no medido hoy |
| DHCP | Failover 50/50 entre DHCP01 y DHCP02 | 0 | Inmediato (el otro servidor sigue concediendo IP) | Diseño; no medido hoy |
| Ficheros (alta disponibilidad) | DFS-N con FILES01 y FILES02 + DFS-R | Minutos (lo que tarde DFS-R en replicar) | Inmediato: el espacio de nombres envía al otro servidor | Capturas [`dfs-01` a `dfs-03`](../../img/fase1/04-12/dfs-backup/) y prueba de redundancia del 03/12 (memoria, apartado 11.9) |
| Ficheros (copia) | Copia de Windows Server de F: en `\\BACKUP\copias` | Desde la última copia manual (30/11/2026 18:54) | **37,8 s** para restaurar `F:\Empresa` | **Medido el 04/12** (ver abajo) |
| Web | WEB01 y WEB02, DNS round-robin y rsync | 5 min | Inmediato | Diseño; no medido hoy |
| Base de datos | Réplica GTID; DB02 en solo lectura | 0 s de retraso medido | No medido hoy (la promoción de DB02 es manual) | Retraso medido en la sesión de la réplica |
| Copia de MariaDB | Volcado diario desde DB02 a las 02:30, 7 días (`ansible/playbooks/db-02-copia-mariadb.yml`) | Hasta 24 h | No medido hoy | Diseño; restauración comprobada el 03/12 |

## Restauración medida de los ficheros (04/12/2026)

- **Dónde:** FILES01, con `wbadmin`.
- **Qué se restauró:** `F:\Empresa` desde la copia del 30/11/2026 18:54 (identificador `11/30/2026-17:54`, en UTC), en una carpeta aparte (`C:\Temp\restaurado`), sin tocar los datos reales.
- **Resultado:** completado sin errores. 135 elementos recuperados según `wbadmin` (133 carpetas y 1 fichero en el destino, más la carpeta raíz), 0 con errores.
- **Tiempo:** 37,8 segundos.

**Limitaciones de la medida:**

1. El tiempo incluye los segundos que se tardó en escribir las credenciales que pide `wbadmin`. El RTO real es algo menor.
2. El 30/11 `F:\Empresa` tenía sobre todo la estructura de carpetas: se restauraron 133 carpetas y 1 fichero (81 bytes). Con los datos reales de 89 empleados, la restauración tardaría más. El valor sirve para demostrar que el procedimiento funciona, no como RTO de producción.
3. Para leer `\\BACKUP\copias` hace falta una cuenta con permiso de lectura en el recurso (se usó la cuenta de administración del dominio). Es intencionado: el recurso está restringido a la cuenta de copias y a los administradores (mínimo privilegio).
4. **Ejemplo real de RPO:** el 04/12 `F:\Empresa` ya tiene al menos 13 ficheros visibles para el administrador (216 bytes), frente al único fichero de la copia del 30/11. Si FILES01 y FILES02 se perdieran hoy, esos cambios posteriores al 30/11 no se podrían recuperar desde la copia.

Evidencias: [`backup-02-restauracion-rto.png`](../../img/fase1/04-12/dfs-backup/backup-02-restauracion-rto.png) y [`backup-03-recuento-restaurado.png`](../../img/fase1/04-12/dfs-backup/backup-03-recuento-restaurado.png) (memoria, figuras 11.10.18 y 11.10.19).

## Cifrado del recurso de copias

El recurso `copias` de BACKUP (`F:\copias`) tiene activado el cifrado SMB (`EncryptData = True`) desde el 04/12/2026. Así, las copias no viajan en claro por la red. Evidencia: [`backup-01-smb-cifrado.png`](../../img/fase1/04-12/dfs-backup/backup-01-smb-cifrado.png) (memoria, figura 11.10.17).

## Política de retención

| Qué | Retención |
|---|---|
| Copias de ficheros (Windows Server Backup) | **[PENDIENTE DE DECIDIR]** |
| Volcados de MariaDB | 7 días |
| Snapshots `pre-*` de Proxmox | Se borran después de la entrega de la Fase 1 |

## Mejoras previstas

1. Programar la copia de ficheros (ahora es manual), para que el RPO sea de horas y no de días.
2. Copia fuera del host Proxmox: ahora BACKUP está en el mismo servidor físico.
3. Medir el RTO de la promoción de DB02 y de la restauración de MariaDB.
