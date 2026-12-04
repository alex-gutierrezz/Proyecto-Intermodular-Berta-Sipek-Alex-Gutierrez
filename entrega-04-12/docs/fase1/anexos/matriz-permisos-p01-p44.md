# Comprobación de la matriz de permisos P-01 a P-44 (04/12/2026)

## Qué se pedía y qué se ha hecho

El Anexo I define 44 requisitos de acceso (P-01 a P-44) sobre la estructura de carpetas de `\\cibernova.local\empresa`. El diseño está en el apartado 4 de [`anexo-i-usuarios-grupos-permisos.md`](anexo-i-usuarios-grupos-permisos.md): qué grupo tiene qué nivel en cada carpeta.

Este documento comprueba que **los permisos NTFS reales de FILES01 coinciden con ese diseño**. El método:

1. En FILES01 se exportaron los permisos **explícitos** (no heredados) de `F:\Empresa` hasta tres niveles de profundidad con `Get-Acl` (solo lectura).
2. Para cada P-xx se compara la carpeta del diseño con el grupo `DL_` y el nivel que aparecen en la ACL real.
3. Lo que no se puede ver en una ACL (auditoría, pertenencia a grupos) se enlaza a otra evidencia o queda como pendiente.

Comando usado (FILES01, PowerShell como administrador):

```powershell
Get-ChildItem F:\Empresa -Directory -Recurse -Depth 2 -ErrorAction SilentlyContinue | ForEach-Object { $p=$_.FullName; (Get-Acl $p -ErrorAction SilentlyContinue).Access | Where-Object { -not $_.IsInherited } | ForEach-Object { "{0};{1};{2};{3}" -f $p, $_.IdentityReference, $_.FileSystemRights, $_.AccessControlType } } | Out-File C:\Temp\acl-explicitos.txt -Encoding UTF8
```

Evidencia: [`matriz-01-acl-exportada.png`](../../img/fase1/04-12-berta/matriz-01-acl-exportada.png).

**Cómo leer los permisos reales:** `Modify` = M (modificación) · `ReadAndExecute` = C (consulta) o L (listar, según el grupo) · `FullControl` = CT · `Deny` = X (denegar). Una carpeta sin entradas explícitas hereda de la carpeta superior.

**Leyenda del resultado:**
- ✅ La ACL coincide con el diseño.
- 🔎 La ACL coincide, pero queda una comprobación abierta (ver «Comprobaciones pendientes»).
- 📄 Se comprueba con otra evidencia, no con la ACL.

## Matriz

| Id | Carpeta | Diseño (Anexo I, ap. 4) | ACL real en FILES01 (04/12) | Resultado |
|---|---|---|---|---|
| P-01 | Direccion | Dir M · Resp y Empl L | `DL_Direccion_M` Modify · `DL_Direccion_L` ReadAndExecute | ✅ |
| P-02 | Direccion\Actas, Direccion\Estrategia | Dir M · Resp C en Estrategia | Actas sin explícitos (hereda `DL_Direccion_M`) · `DL_Direccion_Estrategia_C` | ✅ |
| P-03 | Direccion\Comunicados | Dir M · Empl C | `DL_Direccion_Comunicados_C` | ✅ |
| P-04 | Administracion, Contabilidad | Adm M · Dir C · Com y Leg L | `DL_Administracion_M`, `_C`, `_L`; Contabilidad hereda | ✅ |
| P-05 | Contabilidad, Facturacion, Presupuestos | Adm M · Dir C · Com M en Presupuestos | Heredado + `DL_Administracion_Presupuestos_M` | ✅ |
| P-06 | Administracion\Facturacion | Leg C | `DL_Administracion_Facturacion_C` | ✅ |
| P-07 | RRHH | RRHH M · Dir, RespAdm y Empl L | `DL_RRHH_M` · `DL_RRHH_L` | ✅ |
| P-08 | RRHH\Nominas | Nóm M · RespAdm C · herencia cortada | `DL_RRHH_Nominas_M`, `_C`; SYSTEM, Administradores y G_Adm_Sistemas explícitos (herencia cortada) | ✅ |
| P-09 | RRHH\Expedientes, RRHH\Seleccion | RRHH M · Dir C | `DL_RRHH_Expedientes_C` · `DL_RRHH_Seleccion_C`; M heredado | ✅ |
| P-10 | RRHH\Buzon_Documentacion | RRHH M · Empl D (depósito) | CREATOR OWNER Modify · `DL_RRHH_Buzon_Documentacion_D` CreateFiles, AppendData, ReadAndExecute | ✅ |
| P-11 | Auditoría en Nominas y Expedientes | SACL | No aparece en `Get-Acl` (es SACL, no DACL) | 📄 Verificación del 02/12, ap. 7: auditoría configurada y evento 4663 registrado |
| P-12 | Comercial, Comercial\Clientes | Com M · Dir y Mkt C | `DL_Comercial_M`, `_C`; Clientes hereda | ✅ |
| P-13 | Comercial | Cons L | `DL_Comercial_L` | ✅ · prueba 13 del Anexo (hugo.pascual no modifica Comercial) |
| P-14 | Comercial\Clientes, Comercial\Ofertas | Cons C en Ofertas | `DL_Comercial_Ofertas_C` | ✅ |
| P-15 | Marketing | Mkt M · Dir y BecMkt C · Com L | `DL_Marketing_M`, `_C`, `_L` | ✅ |
| P-16 | Marketing\Campanas, Marketing\Diseno | Com y BecMkt M en Campanas; Diseno hereda | `DL_Marketing_Campanas_M`; Diseno sin explícitos | ✅ |
| P-17 | Marketing (becarios) | BecMkt C en Marketing y M en Campanas | `DL_Marketing_C` · `DL_Marketing_Campanas_M` | 🔎 (2) |
| P-18 | Consultoria | Cons y Des M · Dir y Sop C | `DL_Consultoria_M`, `_C` | ✅ |
| P-19 | Consultoria (subcarpetas) | Igual que P-18, heredado | Sin explícitos en subcarpetas (hereda) | ✅ |
| P-20 | Desarrollo | Des M · Cons, Sis, Sop y BecDes L | `DL_Desarrollo_M`, `_L` | ✅ |
| P-21 | Codigo, Releases, Becarios | BecDes C, C y M | `DL_Desarrollo_Codigo_C`, `_Releases_C`, `_Becarios_M` | ✅ · prueba 1 (nerea.ruiz no borra en Codigo y sí crea en Becarios) |
| P-22 | Desarrollo\Releases | Sis y Sop C | `DL_Desarrollo_Releases_C` | ✅ |
| P-23 | Desarrollo\Codigo | Cons C | `DL_Desarrollo_Codigo_C` | ✅ |
| P-24 | Sistemas | Sis CT · Sop y Audit L | `DL_Sistemas_CT` FullControl · `DL_Sistemas_L` | ✅ |
| P-25 | Sistemas\Documentacion, Sistemas\Software | Sop C | `DL_Sistemas_Documentacion_C` · `DL_Sistemas_Software_C` | ✅ |
| P-26 | Sistemas\Privado | Solo Sis CT | Sin explícitos (hereda `DL_Sistemas_CT`) | ✅ |
| P-27 | Sistemas\Documentacion | Audit C | `DL_Sistemas_Documentacion_C` | ✅ |
| P-28 | Soporte | Sis y Sop M · BecSop C · Cons, Des y Empl L | `DL_Soporte_M`, `_C`, `_L` | ✅ |
| P-29 | Soporte\Incidencias | BecSop M · Cons y Des C | `DL_Soporte_Incidencias_M`, `_C` | ✅ |
| P-30 | Soporte\Base_Conocimiento | BecSop y Empl C | `DL_Soporte_Base_Conocimiento_C`; M heredado | ✅ |
| P-31 | Soporte, Soporte\Incidencias | Ver P-28 y P-29 | Ver P-28 y P-29 | ✅ |
| P-32 | Legal | Leg M · Dir, Adm, Com, Sis, Comité, Empl y Audit L | `DL_Legal_M`, `_L` | ✅ |
| P-33 | Legal\Contratos | Dir, Adm y Com C | `DL_Legal_Contratos_C` | ✅ |
| P-34 | Legal\Politicas | Sis M · Empl C | `DL_Legal_Politicas_M`, `_C` | ✅ |
| P-35 | Legal\Comite_Seguridad | Comité M · Audit C · herencia cortada | `DL_Legal_Comite_Seguridad_M`, `_C`; SYSTEM, Administradores y G_Adm_Sistemas explícitos (herencia cortada) | ✅ |
| P-36 | Proyectos\Sanitario | ProySan M · Dir y Leg C | `DL_Proyectos_Sanitario_M`, `_C` | ✅ · prueba 3 (eva.marquez no ve Sanitario) |
| P-37 | Proyectos\Financiero | ProyFin M · Dir y Leg C | `DL_Proyectos_Financiero_M`, `_C` | ✅ |
| P-38 | Proyectos (becarios) | Bec X (denegar) | `DL_Proyectos_Denegar` **Deny** FullControl · `DL_Proyectos_L` | 🔎 (2) |
| P-39 | Auditoría en Proyectos\Sanitario | SACL | No aparece en `Get-Acl` (es SACL) | 📄 Verificación del 02/12, ap. 7 |
| P-40 | Comun\Plantillas | Mkt M · Empl y Recep C | `DL_Comun_Plantillas_M`; C heredado de `DL_Comun_C` | ✅ |
| P-41 | Comun\Intercambio | Empl I · herencia cortada · Recep sin acceso | CREATOR OWNER Modify · `DL_Comun_Intercambio_I` (dos entradas) · SYSTEM, Administradores y G_Adm_Sistemas explícitos | ✅ |
| P-42 | Comun\Formacion | RRHH M · Empl y Recep C | `DL_Comun_Formacion_M`; C heredado | ✅ |
| P-43 | Comun\Sedes\<sede> | Sede M · Empl y Recep C | `DL_Comun_Sedes_Barcelona_M`, `_Madrid_M`, `_Valencia_M` | ✅ |
| P-44 | Comun (recepción) | Empl y Recep C | `DL_Comun_C` | 🔎 (2) |

## Comprobaciones pendientes

1. **Alcance de los niveles L, D e I.** El nivel L (listar) solo debe aplicarse a la propia carpeta, sin pasar a las subcarpetas. Si se propagara, por ejemplo, `DL_Direccion_L` daría lectura de `Direccion\Actas` a todos los empleados. La exportación de arriba no incluye ese dato (`InheritanceFlags` y `PropagationFlags`). Se comprueba con:
   ```powershell
   Get-ChildItem F:\Empresa -Directory -Recurse -Depth 2 -ErrorAction SilentlyContinue | ForEach-Object { $p=$_.FullName; (Get-Acl $p -ErrorAction SilentlyContinue).Access | Where-Object { -not $_.IsInherited -and $_.IdentityReference -match '_(L|D|I)$' } | ForEach-Object { "{0};{1};{2};{3};{4}" -f $p, $_.IdentityReference, $_.FileSystemRights, $_.InheritanceFlags, $_.PropagationFlags } }
   ```
   Resultado esperado: `None` en las entradas `_L` y `_D`, y en la entrada de creación de `_I`.

   **Estado: comprobado el 04/12 ✅.** Todas las entradas `_L` (Departamentos, Proyectos y las 10 carpetas de departamento) y `DL_RRHH_Buzon_Documentacion_D` tienen `None;None`: se aplican solo a esa carpeta y no pasan a las subcarpetas. `DL_Comun_Intercambio_I` tiene dos entradas: la de crear (`CreateFiles, AppendData`) con `None;None`, y la de consulta (`ReadAndExecute`) con `ContainerInherit, ObjectInherit; InheritOnly`, que se aplica solo al contenido y no a la carpeta. Es el comportamiento «consulta lo demás» que pide el nivel I. Evidencia: [`matriz-02-alcance-herencia.png`](../../img/fase1/04-12-berta/matriz-02-alcance-herencia.png).

2. **Pertenencia a los grupos (AGDLP).** La ACL demuestra qué `DL_` tiene acceso, pero no qué `G_` está dentro de cada `DL_`. Para P-17, P-38 y P-44 eso es lo que decide el requisito: por ejemplo, que `G_Becarios` sea miembro de `DL_Proyectos_Denegar`. Se comprueba con:
   ```powershell
   Invoke-Command -ComputerName DC01.cibernova.local { Get-ADGroup -Filter 'Name -like "DL_*"' | Sort-Object Name | ForEach-Object { "{0};{1}" -f $_.Name, ((Get-ADGroupMember $_ | Select-Object -ExpandProperty Name | Sort-Object) -join ',') } }
   ```
   Se compara con la tabla del apartado 5 del Anexo I.

   **Estado:** no comprobado el 04/12. Las pruebas funcionales del Anexo I (01/12) cubren parte de esta pertenencia: por ejemplo, la prueba 3 (eva.marquez no ve Sanitario). Queda como mejora prevista.

## Observaciones

1. **Personales.** El permiso de la carpeta raíz `F:\Empresa\Personales` lo tiene `G_Empleados` directamente (ReadAndExecute), no un grupo `DL_`. No sigue el modelo AGDLP y no aparece en la matriz del diseño. Las 89 carpetas personales sí cumplen el diseño del apartado 6: el usuario con Modificar, G_Adm_Sistemas con Control total, SYSTEM y DERECHOS DE PROPIETARIO, y la herencia cortada. **Mejora prevista:** crear `DL_Personales_L` con `G_Empleados` como miembro, o justificar la excepción.
2. **G_Svc_Backup.** El apartado 4 del Anexo I dice que G_Svc_Backup tiene consulta en toda la estructura. En las ACL explícitas no aparece, y en las carpetas con herencia cortada (Nominas, Comite_Seguridad, Intercambio y personales) tampoco la heredaría. En la práctica no hace falta: la copia de Windows Server trabaja a nivel de volumen (VSS), y G_Svc_Backup tiene Modificar en `F:\copias` de BACKUP. Hay que alinear el texto del Anexo I con esta decisión.
3. **Raíz `F:\Empresa`.** No se ha exportado su ACL, porque la exportación empieza en las subcarpetas. Lo heredado por todas las carpetas (G_Adm_Sistemas, SYSTEM, Administradores) se ve en la captura `matriz-01-acl-exportada.png` como heredado.
