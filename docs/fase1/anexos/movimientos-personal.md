# Movimientos de personal (Anexo I, apartado 11)

**Grupo 7:** Berta Sipek y Alex Gutiérrez · **Dominio:** `cibernova.local`

El Anexo I pide aplicar cuatro movimientos de personal cuando lo indique el profesorado, documentar el procedimiento y, a ser posible, hacerlo por script. Este documento explica cómo los hemos resuelto, cómo se lanzan y qué capturas demuestran que han funcionado.

| Id | Movimiento | Qué pide el Anexo |
| --- | --- | --- |
| M1 | Baja de `ricardo.benito` | Cuenta deshabilitada (no borrada), sin grupos y en la ubicación de bajas. Su responsable, `jorge.prieto`, consulta su carpeta personal durante 30 días |
| M2 | `yolanda.vera` pasa de Desarrollo a Soporte | Pierde todo acceso a Desarrollo, gana el de Soporte y conserva su carpeta personal |
| M3 | Alta de Lidia Ortega Fuentes | Consultora en Madrid, asignada al proyecto financiero |
| M4 | `kevin.lopez` deja de ser becario | Desarrollador júnior: sin horario, sin caducidad, cuota y permisos normales |

## 1. Cómo lo hemos resuelto

### Ficheros

| Fichero | Para qué sirve |
| --- | --- |
| [`scripts/datos/movimientos.csv`](../../../scripts/datos/movimientos.csv) | Un movimiento por fila. Las columnas son las del CSV de la plantilla más `Id`, `Tipo`, `AccesoTemporal` y `DiasAcceso` |
| [`scripts/movimientos-personal.ps1`](../../../scripts/movimientos-personal.ps1) | Aplica los movimientos indicados con `-Id`. Sin `-Id` solo enseña el estado |
| [`scripts/alta-usuarios.ps1`](../../../scripts/alta-usuarios.ps1) | El mismo script del alta. Ahora tiene en cuenta los movimientos ya hechos |

### Decisiones

| Tema | Elegido | Alternativa descartada | Por qué |
| --- | --- | --- | --- |
| Dónde se describen los movimientos | `movimientos.csv`, aparte de la plantilla | Editar `usuarios_cibernova.csv` | El CSV del profesorado no se toca: así siempre se puede comparar con el original |
| Cambio de departamento, alta y fin de beca | `movimientos-personal.ps1` lanza `alta-usuarios.ps1` con el movimiento incluido | Escribir otra vez la lógica de grupos, OU, caducidad y horario | El alta ya está probado y es idempotente: la OU, los grupos AGDLP, el responsable, la carpeta personal y la contraseña inicial salen del mismo código |
| Cómo se sabe que un movimiento está hecho | Marca `[Id] fecha ...` en el atributo *info* de la cuenta (pestaña **Teléfonos > Notas**) | Una columna "Aplicado" en el CSV | Si alguien vuelve a lanzar el alta (por ejemplo desde Ansible), ve la marca y no deshace el movimiento: yolanda no vuelve a Desarrollo ni kevin a becario. La marca está en AD, así que no depende de qué copia del CSV tenga cada uno |
| Baja | Deshabilitar, quitar todos los grupos, mover a `OU=Bajas` y proteger contra el borrado accidental | Borrar la cuenta | Lo pide el Anexo (ap. 6 y 11). La marca guarda qué grupos tenía, por si hay que reincorporarlo |
| Acceso de `jorge.prieto` a la carpeta de `ricardo.benito` | Permiso de consulta directo a `jorge.prieto` en esa carpeta y tarea programada en FILES01 que lo retira el día 31 | Un grupo DL_ para una sola carpeta | El Anexo permite permisos a usuarios en las carpetas personales. La tarea programada hace que el permiso caduque solo, aunque nadie se acuerde |
| Cuotas | El script ajusta la cuota FSRM en FILES01 y en FILES02 | Relanzar `files-01-dfs.yml` | FSRM no se replica. Además, el playbook no baja la cuota de quien deja Desarrollo (yolanda pasa de 5 GB a 2 GB) |
| Ficheros de yolanda en Desarrollo | Su propietario pasa a ser Administradores | Dejarlos como están | El propietario de un fichero puede cambiar sus permisos aunque ya no esté en el grupo. Así pierde de verdad todo acceso a Desarrollo, como pide el Anexo |

### Qué hace cada movimiento

- **M1 Baja:**
  1. Anota la baja y los grupos que tenía.
  2. Deshabilita la cuenta y le quita todos los grupos. *Usuarios del dominio* es el grupo principal y Windows no deja quitarlo.
  3. La mueve a `OU=Bajas` y la protege contra el borrado accidental.
  4. Cambia la descripción a «Baja dd/mm/aaaa - puesto».
  5. Da a `jorge.prieto` permiso de consulta sobre `Personales\ricardo.benito` y crea en FILES01 la tarea `\CiberNova\Fin acceso jorge.prieto a carpeta de ricardo.benito`, que retira el permiso el día 31.
- **M2, M3 y M4:**
  1. Lanzan `alta-usuarios.ps1` con el movimiento incluido. El alta mueve de OU, cambia los grupos y el responsable, quita la caducidad y el horario (M4) y, en el alta (M3), crea la cuenta, su carpeta personal y la contraseña inicial.
  2. Ajustan la cuota en los dos servidores: M2 a 2 GB, M3 a 2 GB y M4 a 5 GB.
  3. En M2 pasan a Administradores la propiedad de los ficheros de yolanda en `Departamentos\Desarrollo`.
  4. Dejan la marca en Notas.

Si algo falla, el movimiento no se marca como hecho. Se corrige y se vuelve a lanzar: el script es idempotente y solo hace lo que falte.

## 2. Antes de empezar

1. **Solo cuando lo indique el profesorado.** Antes se puede enseñar el estado y la simulación (`-WhatIf`), que no cambian nada.
2. **Copiar los ficheros a DC01** desde la VM Ansible, con la simulación del alta (no cambia nada en AD):
   ```
   cd ~/cibernova/repo && git pull
   cd ansible && ansible-playbook playbooks/ad-05-usuarios.yml --ask-vault-pass -e simular=true
   ```
   El resumen tiene que salir con **0 cambios y 0 errores**. Si sale algún cambio, se para aquí y se revisa antes de seguir.
3. **Snapshots** en Proxmox de FILES01 y FILES02 (`pre-movimientos`). Los DC ya tienen los suyos. Si alguna vez hay que restaurarlos, se restauran **DC01 y DC02 a la vez**, nunca uno solo.
4. **Abrir la sesión en DC01** con `Administrador` o una cuenta `adm.`, y abrir **Windows PowerShell como administrador**:
   ```
   cd C:\CiberNova\scripts
   ```

## 3. Procedimiento y capturas

Las capturas van en `docs/img/fase1/<dd-mm>/12-movimientos/`. Siempre que se puede, la comprobación se hace con la consola gráfica (Usuarios y equipos de AD, el Explorador, el Administrador de recursos del servidor de archivos o el Programador de tareas) y no con comandos.

### 3.1 Estado inicial (todos)

```
.\movimientos-personal.ps1
```
Saca una tabla con los cuatro movimientos en **Pendiente** y, debajo, cómo está ahora cada cuenta: OU, grupos, caducidad, horario y cuota en FILES01 y FILES02. Es la foto del «antes».

- `01-estado-inicial.png`: la ventana de PowerShell con la tabla y el detalle.

### 3.2 Para cada movimiento

Se repite lo mismo con `M1`, `M2`, `M3` y `M4`:

```
.\movimientos-personal.ps1 -Id M1 -WhatIf
.\movimientos-personal.ps1 -Id M1
```

1. **Simulación.** Las líneas `[SIMULADO]` dicen lo que se haría. Tiene que acabar con `errores: 0` y no debe aparecer ningún usuario que no sea el del movimiento. Captura `M1-01-simulacion.png`.
2. **Ejecución.** Las líneas `[CAMBIO]` (en azul) son lo que se ha hecho. Al final vuelve a salir el estado, ya en **Aplicado**. Captura `M1-02-ejecucion.png`, con el final a la vista (estado y `errores: 0`).
3. **Segunda ejecución** (la misma orden otra vez). Tiene que salir `Cambios: 0`, porque el script es idempotente. Captura `M1-03-segunda-ejecucion.png`.
4. Comprobaciones gráficas (siguiente apartado).

Los cambios de grupo se aplican en el **siguiente inicio de sesión** del usuario. Si estaba con la sesión abierta en PC01, hay que cerrarla antes de probar.

Para iniciar sesión con `jorge.prieto`, `yolanda.vera` o `kevin.lopez` en las pruebas hace falta una contraseña que conozcamos. Se pone en Usuarios y equipos de AD: clic derecho sobre la cuenta, **Restablecer contraseña**, con **El usuario debe cambiar la contraseña en el siguiente inicio de sesión** marcado. Lidia recibe la suya en `C:\CiberNova\credenciales\credenciales-<fecha>.csv`, que hay que borrar después de usarla.

### 3.3 Comprobaciones gráficas

**M1, baja de `ricardo.benito`**

| Captura | Dónde | Qué tiene que verse |
| --- | --- | --- |
| `M1-04-aduc-ou-bajas.png` | DC01, Usuarios y equipos de AD, `CiberNova > Bajas` | `ricardo.benito` en la OU Bajas, con el icono de cuenta deshabilitada (flecha hacia abajo) |
| `M1-05-aduc-miembro-de.png` | Propiedades > **Miembro de** | Solo *Usuarios del dominio* |
| `M1-06-aduc-notas.png` | Propiedades > **Teléfonos** > Notas | La marca `[M1] ... Baja. Grupos que tenía: G_Sede_Barcelona, G_Soporte. ...` |
| `M1-07-aduc-proteccion.png` | Menú Ver > **Características avanzadas**; Propiedades > **Objeto** | **Proteger objeto contra eliminación accidental** marcado |
| `M1-08-files01-seguridad.png` | FILES01, Explorador, `F:\Empresa\Personales\ricardo.benito` > Propiedades > **Seguridad** | `jorge.prieto` con **Lectura y ejecución** |
| `M1-09-files01-tarea.png` | FILES01, **Programador de tareas** > `CiberNova` | La tarea *Fin acceso jorge.prieto a carpeta de ricardo.benito*, con el desencadenador del día 31 y la cuenta SYSTEM |
| `M1-10-pc01-ricardo-denegado.png` | PC01, iniciar sesión como `ricardo.benito` | Windows avisa de que la cuenta está deshabilitada |
| `M1-11-pc01-jorge-consulta.png` | PC01 con `jorge.prieto`, Explorador en `\\cibernova.local\empresa\Personales` | Ve `ricardo.benito`, la abre y lee los ficheros |
| `M1-12-pc01-jorge-no-escribe.png` | Lo mismo, intentando crear un documento dentro | Acceso denegado: solo tiene consulta |

**M2, `yolanda.vera` de Desarrollo a Soporte**

| Captura | Dónde | Qué tiene que verse |
| --- | --- | --- |
| `M2-04-aduc-ou-soporte.png` | Usuarios y equipos de AD, `CiberNova > Usuarios > Soporte` | `yolanda.vera` en la OU Soporte |
| `M2-05-aduc-miembro-de.png` | Propiedades > **Miembro de** | `G_Soporte` y `G_Sede_Barcelona`; ya no está `G_Desarrollo` |
| `M2-06-aduc-organizacion.png` | Propiedades > **Organización** | Departamento *Soporte* y jefe `jorge.prieto` |
| `M2-07-fsrm-cuota.png` | FILES01, **Administrador de recursos del servidor de archivos** > Administración de cuotas > Cuotas | `F:\Empresa\Personales\yolanda.vera` con 2 GB (CN-Personal-2GB). Repetir en FILES02 |
| `M2-08-pc01-g-sin-desarrollo.png` | PC01 con `yolanda.vera`, unidad **G:** | No ve la carpeta Desarrollo (ABE) y sí ve Soporte |
| `M2-09-pc01-crea-incidencias.png` | `G:\Soporte\Incidencias` | Puede crear un documento |
| `M2-10-pc01-h-conservada.png` | Unidad **H:** | Su carpeta personal, con sus ficheros de antes |

**M3, alta de `lidia.ortega`**

| Captura | Dónde | Qué tiene que verse |
| --- | --- | --- |
| `M3-04-aduc-consultoria.png` | Usuarios y equipos de AD, `Usuarios > Consultoria` | `lidia.ortega` |
| `M3-05-aduc-miembro-de.png` | Propiedades > **Miembro de** | `G_Consultoria`, `G_Sede_Madrid` y `G_Proyecto_Financiero` |
| `M3-06-aduc-perfil.png` | Propiedades > **Perfil** | Carpeta particular **H:** en `\\cibernova.local\empresa\Personales\lidia.ortega` |
| `M3-07-fsrm-cuota.png` | FILES01 y FILES02, Administración de cuotas | `lidia.ortega` con 2 GB |
| `M3-08-pc01-primer-inicio.png` | PC01, primer inicio de `lidia.ortega` | Windows obliga a cambiar la contraseña |
| `M3-09-pc01-unidades.png` | Explorador, **Este equipo** | Unidades H:, G:, P: y S: |
| `M3-10-pc01-p-financiero.png` | Unidad **P:** | Solo ve Financiero (no Sanitario) y puede crear un documento |

**M4, `kevin.lopez` deja de ser becario**

| Captura | Dónde | Qué tiene que verse |
| --- | --- | --- |
| `M4-04-aduc-cuenta.png` | Propiedades > **Cuenta** | **La cuenta caduca: Nunca** |
| `M4-05-aduc-horas.png` | Propiedades > Cuenta > **Horas de inicio de sesión...** | Todo el cuadro en azul (permitido siempre) |
| `M4-06-aduc-miembro-de.png` | Propiedades > **Miembro de** | `G_Desarrollo` y `G_Sede_Barcelona`; ya no está `G_Becarios_Desarrollo` |
| `M4-07-fsrm-cuota.png` | FILES01 y FILES02, Administración de cuotas | `kevin.lopez` con 5 GB (CN-Personal-5GB) |
| `M4-08-pc01-inicio-tarde.png` | PC01, iniciar sesión como `kevin.lopez` **después de las 15:00** | Entra (como becario no podía) |
| `M4-09-pc01-borra-codigo.png` | `G:\Desarrollo\Codigo` | Puede crear y borrar un fichero (lo contrario de la prueba 1 de un becario) |

### 3.4 Estado final

```
.\movimientos-personal.ps1
```
- `05-estado-final.png`: los cuatro movimientos en **Aplicado**, con su fecha y su detalle.

Para terminar, la prueba de que el alta ya no deshace nada: desde la VM Ansible se vuelve a lanzar la simulación del alta (`ad-05-usuarios.yml -e simular=true`). Tiene que salir con **0 cambios**, y en el log de DC01 aparecen las líneas `Movimiento Mx (...) aplicado a la plantilla`.

- `06-alta-sin-cambios.png`

## 4. Registros

- Cada ejecución deja su log en `C:\CiberNova\logs\movimientos-personal-<fecha>.log` (DC01). El alta que lanza deja el suyo, `alta-usuarios-<fecha>.log`.
- La tarea de FILES01 escribe en `C:\CiberNova\logs\fin-acceso-temporal.log` cuando retira el permiso.
- La marca de cada movimiento queda en las Notas de la cuenta, así que el historial se ve desde Usuarios y equipos de AD sin abrir ningún log.
