# Matriz de verificación de permisos P-01 a P-44 (04/12)

Este documento comprueba que los 44 permisos del Anexo I (P-01 a P-44) están aplicados de verdad en el servidor de ficheros. El diseño (qué grupo tiene qué nivel en cada carpeta) está en el [Anexo I, apartado 4](anexo-i-usuarios-grupos-permisos.md#4-matriz-de-permisos-p-01-a-p-44); aquí se compara ese diseño con los permisos reales que leímos de FILES01.

## Qué se nos pedía

El Anexo I define 44 permisos sobre la estructura de carpetas de la empresa. No basta con diseñarlos: hay que demostrar que cada uno está aplicado en NTFS, con los grupos correctos y siguiendo el modelo AGDLP (usuario → grupo global G\_ → grupo de dominio local DL\_ → permiso en la carpeta).

## Qué hicimos

El 04/12, en FILES01 (PowerShell como administrador) y sin cambiar nada, solo leyendo:

1. Localizamos dónde están los datos. El recurso `empresa` (`C:\DFSRoots\empresa`) es la raíz del espacio de nombres DFS `\\cibernova.local\empresa`. Dentro solo hay vínculos (`ReparsePoint`): Comun, Departamentos, Personales y Proyectos. Cada vínculo apunta a dos destinos, `\\FILES01.cibernova.local\Empresa$\...` y `\\FILES02.cibernova.local\Empresa$\...`, los dos Online. Los datos reales están en el recurso oculto `Empresa$`, en `F:\Empresa` (figuras 01 a 03).
2. Leímos los permisos del recurso compartido `Empresa$`: Administradores con Control total y Usuarios autentificados con Cambiar. Coincide con lo decidido en el [Anexo I, apartado 6](anexo-i-usuarios-grupos-permisos.md#6-otras-decisiones): el recurso se deja amplio y el control fino se hace en NTFS (figura 04).
3. Exportamos las ACL NTFS de `F:\Empresa` y tres niveles por debajo (137 carpetas: la raíz, 43 de estructura, 89 personales y 4 subcarpetas de redirección). Revisamos solo los permisos explícitos, con sus flags de herencia (figura 05).
4. Listamos las carpetas con la herencia cortada (figura 06).
5. Comprobamos el denegar de Proyectos (figura 07), que las 89 carpetas personales tienen permiso para su propietario (figura 08) y la pertenencia de los grupos DL\_ (figuras 09 a 11).

Comandos usados (FILES01):

```powershell
# Ruta real de los datos y destinos DFS
Get-SmbShare | Select-Object Name, Path, Description
Get-DfsnFolder -Path "\\cibernova.local\empresa\*" | ForEach-Object { Get-DfsnFolderTarget -Path $_.Path } | Select-Object Path, TargetPath, State
Get-SmbShareAccess -Name 'Empresa$'

# ACL NTFS (solo lectura)
$carpetas = @(Get-Item 'F:\Empresa') + @(Get-ChildItem 'F:\Empresa' -Directory -Recurse -Depth 2)
$carpetas | ForEach-Object { $p = $_.FullName; (Get-Acl $p).Access | Select-Object @{n='Ruta';e={$p}}, IdentityReference, FileSystemRights, AccessControlType, IsInherited, InheritanceFlags, PropagationFlags } | Export-Csv C:\Temp\acl-empresa.csv -NoTypeInformation -Encoding UTF8 -Delimiter ';'

# Herencia cortada
$carpetas | ForEach-Object { [pscustomobject]@{ Ruta = $_.FullName; HerenciaCortada = (Get-Acl $_.FullName).AreAccessRulesProtected } } | Where-Object HerenciaCortada | Export-Csv C:\Temp\herencia-cortada.csv -NoTypeInformation -Encoding UTF8 -Delimiter ';'

# Carpetas personales sin permiso para su propietario (debe salir vacío)
$carpetas | Where-Object { $_.Parent.Name -eq 'Personales' } | ForEach-Object { $n = $_.Name; $ok = (Get-Acl $_.FullName).Access | Where-Object { $_.IdentityReference -like "*\$n" }; [pscustomobject]@{ Carpeta = $n; UsuarioPropio = [bool]$ok } } | Where-Object { -not $_.UsuarioPropio }

# Pertenencia de los DL_ y comprobación AGDLP (debe salir vacío)
Get-ADGroup -Filter 'Name -like "DL_*"' | ForEach-Object { $dl = $_.Name; Get-ADGroupMember $dl | Select-Object @{n='DL';e={$dl}}, Name, objectClass } | Export-Csv C:\Temp\agdlp-miembros-dl.csv -NoTypeInformation -Encoding UTF8 -Delimiter ';'
Import-Csv C:\Temp\agdlp-miembros-dl.csv -Delimiter ';' | Where-Object objectClass -ne 'group'
```

## Resultado general

| Comprobación | Resultado | Evidencia |
| --- | --- | --- |
| Grupos DL\_ del diseño con su permiso en la carpeta | Los 62 DL\_ del [Anexo I, apartado 5](anexo-i-usuarios-grupos-permisos.md#5-grupos-de-dominio-local-dl_) aparecen en su carpeta con el nivel previsto (M = Modify, C = ReadAndExecute, CT = FullControl, X = Deny) | Figura 05 |
| Niveles L (listar) | Todos los DL\_..\_L tienen `InheritanceFlags = None`: se aplican solo a esa carpeta y no dan acceso a lo que hay dentro. Lo mismo `DL_RRHH_Buzon_Documentacion_D`; la entrada de consulta de `DL_Comun_Intercambio_I` es `InheritOnly` (solo el contenido) | Figuras 05 y 13 |
| Herencia cortada | Nominas, Comite\_Seguridad e Intercambio, como pide el diseño. También la raíz `F:\Empresa` y las 89 carpetas personales | Figura 06 |
| Denegar de Proyectos (P-38) | `DL_Proyectos_Denegar` con Deny de Control total explícito en Proyectos, heredado en Sanitario y Financiero; su único miembro es `G_Becarios` | Figuras 07 y 10 |
| AGDLP | Ningún DL\_ tiene usuarios como miembros directos: todos sus miembros son grupos | Figura 10 |
| Carpetas personales | Las 89 tienen permiso para su propio usuario | Figura 08 |
| Recurso compartido | `Empresa$`: Administradores CT y Usuarios autentificados Cambiar | Figura 04 |
| Redundancia | Los 4 vínculos DFS tienen destino en FILES01 y FILES02 | Figura 03 |

## Matriz P-01 a P-44

Qué significa cada estado:

- **Comprobado:** el permiso está en la ACL de la carpeta con el nivel del diseño y hemos visto qué grupos G\_ contiene el DL\_.
- **Comprobado (NTFS):** el permiso está en la ACL con el nivel del diseño, pero la pertenencia del DL\_ no se ve en la captura de la figura 11, que está cortada. Falta revisar el resumen completo.
- **Comprobado el 01/12 o el 02/12:** la auditoría (SACL) no se lee con esta exportación; se apoya en la prueba 15 y en la verificación final de la memoria (apartados 11.7 y 11.8).
- **Pendiente:** no se puede comprobar porque la carpeta no existe.
- **Parcial:** una parte del requisito está comprobada y otra no (se explica en la fila).

La columna «Prueba» remite a las 15 pruebas del Anexo I, hechas el 01/12 con la identidad de cada usuario (memoria, apartado 11.7). La correspondencia entre carpeta y P-xx es la del Anexo I.

| Id | Carpeta | Permisos previstos (Anexo I) | Permisos encontrados en NTFS | Prueba | Estado |
| --- | --- | --- | --- | --- | --- |
| P-01 | Direccion | Dir M · Resp y Empl L | DL\_Direccion\_M (Modify) · DL\_Direccion\_L (solo esta carpeta) | — | Comprobado (NTFS) |
| P-02 | Direccion\\Actas · Direccion\\Estrategia | Actas: Dir M · Estrategia: Dir M, Resp C | Estrategia: DL\_Direccion\_Estrategia\_C (ReadAndExecute) + Dir M heredado. **La carpeta Actas no existe** | — | Parcial |
| P-03 | Direccion\\Comunicados | Dir M · Empl C | DL\_Direccion\_Comunicados\_C (ReadAndExecute) + Dir M heredado | — | Comprobado (NTFS) |
| P-04 | Administracion · Administracion\\Contabilidad | Adm M · Dir C · Com y Leg L | DL\_Administracion\_M, \_C, \_L (L solo esta carpeta). **La carpeta Contabilidad no existe** | — | Parcial |
| P-05 | Contabilidad, Facturacion, Presupuestos | Adm M en las tres · Com M en Presupuestos | DL\_Administracion\_Presupuestos\_M (Modify) + Adm M heredado. **Contabilidad no existe** | 2 | Parcial |
| P-06 | Administracion\\Facturacion | Leg C | DL\_Administracion\_Facturacion\_C (ReadAndExecute) ← G\_Legal | 2 | Comprobado |
| P-07 | RRHH | RRHH M · Dir, RespAdm y Empl L | DL\_RRHH\_M (Modify) · DL\_RRHH\_L (solo esta carpeta) | — | Comprobado (NTFS) |
| P-08 | RRHH\\Nominas | Nóm M · RespAdm C · herencia cortada | Herencia cortada · DL\_RRHH\_Nominas\_M (Modify) · DL\_RRHH\_Nominas\_C (ReadAndExecute) · SYSTEM, Administradores y G\_Adm\_Sistemas CT | 5 y 6 | Comprobado (NTFS) |
| P-09 | RRHH\\Expedientes · RRHH\\Seleccion | RRHH M · Dir C | DL\_RRHH\_Expedientes\_C y DL\_RRHH\_Seleccion\_C (ReadAndExecute) + RRHH M heredado | — | Comprobado (NTFS) |
| P-10 | RRHH\\Buzon\_Documentacion | RRHH M · Empl D (depósito) | DL\_RRHH\_Buzon\_Documentacion\_D: crear archivos solo en la carpeta · CREATOR OWNER Modify solo en lo de dentro (InheritOnly) | 7 | Comprobado (NTFS) |
| P-11 | Auditoría de RRHH\\Expedientes y Nominas | SACL de acceso | No se revisó el 04/12 (la exportación no lee la SACL). La verificación del 02/12 muestra la auditoría en Nominas, Expedientes y Sanitario (memoria, figura 11.8.19) | 15 | Comprobado el 02/12 |
| P-12 | Comercial · Comercial\\Clientes | Com M · Dir y Mkt C | DL\_Comercial\_M ← G\_Comercial · DL\_Comercial\_C ← G\_Direccion, G\_Marketing. **La carpeta Clientes no existe** | 13 | Parcial |
| P-13 | Comercial | Cons L | DL\_Comercial\_L (solo esta carpeta) ← G\_Consultoria | — | Comprobado |
| P-14 | Comercial\\Clientes · Comercial\\Ofertas | Ofertas: Cons C | DL\_Comercial\_Ofertas\_C (ReadAndExecute) ← G\_Consultoria. **Clientes no existe** | — | Parcial |
| P-15 | Marketing | Mkt M · Dir y BecMkt C · Com L | DL\_Marketing\_M, \_C, \_L (L solo esta carpeta) | — | Comprobado (NTFS) |
| P-16 | Marketing\\Campanas · Marketing\\Diseno | Campanas: Com M · Diseno: Mkt M | DL\_Marketing\_Campanas\_M (Modify) + Mkt M heredado. **La carpeta Diseno no existe** | — | Parcial |
| P-17 | Campanas y Diseno (becarios de Marketing) | Campanas: BecMkt M · Diseno: BecMkt C | DL\_Marketing\_Campanas\_M (Modify). **Diseno no existe** | — | Parcial |
| P-18 | Consultoria | Cons y Des M · Dir y Sop C | DL\_Consultoria\_M ← G\_Consultoria, G\_Desarrollo · DL\_Consultoria\_C ← G\_Soporte, G\_Direccion | — | Comprobado |
| P-19 | Consultoria (subcarpetas) | Igual que P-18, por herencia | El servidor no tiene subcarpetas en Consultoria; lo que se cree dentro hereda los permisos de P-18 | — | Comprobado |
| P-20 | Desarrollo | Des M · Cons, Sis, Sop y BecDes L | DL\_Desarrollo\_M ← G\_Desarrollo · DL\_Desarrollo\_L (solo esta carpeta) ← G\_Soporte, G\_Sistemas, G\_Consultoria, G\_Becarios\_Desarrollo | — | Comprobado |
| P-21 | Codigo, Releases y Becarios (becarios de Desarrollo) | BecDes: C en Codigo y Releases, M en Becarios | DL\_Desarrollo\_Codigo\_C ← G\_Becarios\_Desarrollo, G\_Consultoria · DL\_Desarrollo\_Becarios\_M ← G\_Becarios\_Desarrollo · DL\_Desarrollo\_Releases\_C (ReadAndExecute) | 1 | Comprobado (NTFS) en Releases; Comprobado en Codigo y Becarios |
| P-22 | Desarrollo\\Releases | Sis y Sop C | DL\_Desarrollo\_Releases\_C (ReadAndExecute) | — | Comprobado (NTFS) |
| P-23 | Desarrollo\\Codigo | Cons C | DL\_Desarrollo\_Codigo\_C ← G\_Consultoria | — | Comprobado |
| P-24 | Sistemas | Sis CT · Sop y Audit L | DL\_Sistemas\_CT (FullControl) · DL\_Sistemas\_L (solo esta carpeta) | — | Comprobado (NTFS) |
| P-25 | Sistemas\\Documentacion · Sistemas\\Software | Sop C | DL\_Sistemas\_Documentacion\_C y DL\_Sistemas\_Software\_C (ReadAndExecute) + Sis CT heredado | — | Comprobado (NTFS) |
| P-26 | Sistemas\\Privado | Solo Sis CT | **La carpeta Privado no existe** | — | Pendiente |
| P-27 | Sistemas\\Documentacion | Audit C | DL\_Sistemas\_Documentacion\_C (ReadAndExecute) | — | Comprobado (NTFS) |
| P-28 | Soporte | Sis y Sop M · BecSop C · Cons, Des y Empl L | DL\_Soporte\_M (Modify) · DL\_Soporte\_C (ReadAndExecute) · DL\_Soporte\_L (solo esta carpeta) | — | Comprobado (NTFS) |
| P-29 | Soporte\\Incidencias | BecSop M · Cons y Des C | DL\_Soporte\_Incidencias\_M (Modify) · DL\_Soporte\_Incidencias\_C (ReadAndExecute) | — | Comprobado (NTFS) |
| P-30 | Soporte\\Base\_Conocimiento | Empl C | DL\_Soporte\_Base\_Conocimiento\_C (ReadAndExecute) | — | Comprobado (NTFS) |
| P-31 | Soporte e Incidencias | Sis y Sop M | DL\_Soporte\_M (Modify, se hereda en Incidencias) | — | Comprobado (NTFS) |
| P-32 | Legal | Leg M · Dir, Adm, Com, Sis, Comité, Empl y Audit L | DL\_Legal\_M (Modify) · DL\_Legal\_L (solo esta carpeta) | — | Comprobado (NTFS) |
| P-33 | Legal\\Contratos | Dir, Adm y Com C | DL\_Legal\_Contratos\_C (ReadAndExecute) + Leg M heredado | — | Comprobado (NTFS) |
| P-34 | Legal\\Politicas | Sis M · Empl C | DL\_Legal\_Politicas\_M (Modify) · DL\_Legal\_Politicas\_C (ReadAndExecute) | — | Comprobado (NTFS) |
| P-35 | Legal\\Comite\_Seguridad | Comité M · Audit C · herencia cortada | Herencia cortada · DL\_Legal\_Comite\_Seguridad\_M (Modify) · \_C (ReadAndExecute) · SYSTEM, Administradores y G\_Adm\_Sistemas CT | — | Comprobado (NTFS) |
| P-36 | Proyectos\\Sanitario | ProySan M · Dir y Leg C | DL\_Proyectos\_Sanitario\_M (Modify) · \_C (ReadAndExecute) | 3 y 4 | Comprobado (NTFS) |
| P-37 | Proyectos\\Financiero | ProyFin M · Dir y Leg C | DL\_Proyectos\_Financiero\_M (Modify) · \_C (ReadAndExecute) | 4 | Comprobado (NTFS) |
| P-38 | Proyectos y subcarpetas | Bec X (denegar) | DL\_Proyectos\_Denegar ← G\_Becarios: Deny de Control total explícito en Proyectos, heredado en Sanitario y Financiero · DL\_Proyectos\_L (solo esta carpeta) | — | Comprobado en NTFS y AGDLP; falta la prueba real (hallazgo 2) |
| P-39 | Auditoría de Proyectos\\Sanitario | SACL de acceso | No se revisó el 04/12. La prueba 15 registró el evento 4663 de daniel.carrasco en Sanitario (01/12) y la verificación del 02/12 muestra la auditoría (memoria, figura 11.8.19) | 15 | Comprobado el 01/12 y el 02/12 |
| P-40 | Comun\\Plantillas | Mkt M · Empl y Recep C | DL\_Comun\_Plantillas\_M ← G\_Marketing + DL\_Comun\_C heredado | — | Comprobado |
| P-41 | Comun\\Intercambio | Empl I · herencia cortada (sin recepción) | Herencia cortada · DL\_Comun\_Intercambio\_I ← G\_Empleados: crear en la carpeta y leer lo de dentro · CREATOR OWNER Modify (InheritOnly). Sin DL\_Comun\_C, así que recepcion.bcn no entra | 8 | Comprobado |
| P-42 | Comun\\Formacion | RRHH M · Empl y Recep C | DL\_Comun\_Formacion\_M ← G\_RRHH + DL\_Comun\_C heredado | — | Comprobado |
| P-43 | Comun\\Sedes\\Barcelona, Madrid y Valencia | Cada sede M | DL\_Comun\_Sedes\_Barcelona\_M ← G\_Sede\_Barcelona (y lo mismo en Madrid y Valencia) | — | Comprobado |
| P-44 | Comun | Empl y Recep C | DL\_Comun\_C ← G\_Empleados, G\_Recepcion | — | Comprobado |

**Recuento:** 14 comprobados (P-11 y P-39 con las evidencias del 01/12 y el 02/12), 22 comprobados solo en NTFS, 7 parciales y 1 pendiente. En P-21 conviven los dos estados; en el recuento cuenta como «Comprobado (NTFS)».

## Hallazgos

1. **Faltan cinco carpetas del diseño.** Direccion\\Actas (P-02), Administracion\\Contabilidad (P-04, P-05), Comercial\\Clientes (P-12, P-14), Marketing\\Diseno (P-16, P-17) y Sistemas\\Privado (P-26) están en el Anexo I pero no en la lista `carpetas` de `ansible/playbooks/files-01-dfs.yml`, así que nunca se crearon. Ninguna necesita un DL\_ propio: con los permisos que heredarían de su carpeta padre ya tendrían exactamente el nivel del diseño (los L no se heredan). La corrección es añadirlas a la lista del playbook y volver a lanzarlo; no se ha hecho porque cambia el servidor.
2. **Matiz del denegar de Proyectos (P-38).** Windows evalúa primero los permisos explícitos y después los heredados. En Sanitario y Financiero el permiso de cada proyecto es explícito y el denegar es heredado, así que un becario que estuviera a la vez en G\_Proyecto\_\* entraría en ese proyecto. Además, por el derecho «omitir comprobación de recorrido», que Windows da a todos los usuarios, podría abrir la ruta de la subcarpeta directamente aunque no pueda entrar en Proyectos. Comprobamos que hoy no hay ningún usuario de DL\_Proyectos\_Denegar en los grupos de los proyectos: la consulta no devolvió nada (figura 09). Falta confirmar que esa consulta tenía usuarios con los que comparar (`$den.Count` mayor que 0) y hacer la prueba real con un becario en PC01. Si se quiere que el denegar funcione también ante ese error, la mejora es poner el denegar de forma explícita en Sanitario y Financiero.
3. **Grupos globales puestos directamente en ACL.** `G_Empleados` tiene listar (solo esta carpeta) en `Personales`, y `G_Adm_Sistemas` tiene Control total en la raíz, Nominas, Comite\_Seguridad e Intercambio. El control total de G\_Adm\_Sistemas en toda la estructura está previsto en el Anexo I (apartado 4). El permiso de G\_Empleados en Personales lo pone el playbook `files-01-dfs.yml`, pero no figura en la lista de DL\_ del Anexo I. Estrictamente, los dos se saltan AGDLP (el permiso debería ir a un DL\_).
4. **G\_Svc\_Backup no aparece en la estructura.** Es lo decidido el 04/12 (memoria, DT50): la copia de Windows Server trabaja por volumen (VSS), así que no hace falta lectura carpeta a carpeta, y la cuenta solo tiene Modificar en el destino, `F:\copias` de BACKUP. El [Anexo I, apartado 6](anexo-i-usuarios-grupos-permisos.md#6-otras-decisiones) ya recoge esta decisión.

## Pendiente

- Revisar el resumen completo de la pertenencia de los DL\_ (`C:\Temp\agdlp-miembros-dl.csv` en FILES01) y pasar a «Comprobado» las filas de «Comprobado (NTFS)».
- Confirmar `$den.Count` y hacer la prueba real en PC01 con un becario: `\\cibernova.local\empresa\Proyectos` y `\\cibernova.local\empresa\Proyectos\Financiero` deben dar acceso denegado.
- Decidir si se crean las cinco carpetas que faltan (hallazgo 1).
- Comparar las ACL de FILES02 con las de FILES01 (DFS-R replica las ACL, pero no lo hemos comprobado).
- Decidir si los hallazgos 2 y 3 se justifican como decisión técnica o pasan como mejora a la Fase 3.

## Figuras

Capturas en [`docs/img/fase1/04-12/12-matriz-permisos/`](../../img/fase1/04-12/12-matriz-permisos/).

![Recursos compartidos de FILES01](../../img/fase1/04-12/12-matriz-permisos/01-recursos-compartidos-files01.png)

*Figura 01.* Recursos compartidos de FILES01: `empresa` es la raíz DFS y `Empresa$` (`F:\Empresa`) el destino con los datos.

![Vínculos DFS de la raíz](../../img/fase1/04-12/12-matriz-permisos/02-vinculos-dfs-reparsepoint.png)

*Figura 02.* En `C:\DFSRoots\empresa` solo hay vínculos (`ReparsePoint`), no datos.

![Destinos DFS en FILES01 y FILES02](../../img/fase1/04-12/12-matriz-permisos/03-destinos-dfs-files01-files02.png)

*Figura 03.* Cada vínculo DFS tiene dos destinos, en FILES01 y FILES02, los dos Online.

![Permisos del recurso Empresa$](../../img/fase1/04-12/12-matriz-permisos/04-permisos-recurso-empresa.png)

*Figura 04.* Permisos del recurso `Empresa$`: Administradores CT y Usuarios autentificados Cambiar.

![ACL NTFS explícitas](../../img/fase1/04-12/12-matriz-permisos/05-acl-ntfs-explicitas.png)

*Figura 05.* Permisos NTFS explícitos de toda la estructura (sin las carpetas personales), con el tipo de permiso y los flags de herencia.

![Carpetas con la herencia cortada](../../img/fase1/04-12/12-matriz-permisos/06-herencia-cortada.png)

*Figura 06.* Carpetas con la herencia cortada.

![Denegar en Proyectos](../../img/fase1/04-12/12-matriz-permisos/07-deny-proyectos.png)

*Figura 07.* `DL_Proyectos_Denegar` con Deny explícito en Proyectos y heredado en Sanitario y Financiero.

![Carpetas personales con su propietario](../../img/fase1/04-12/12-matriz-permisos/08-personales-propietario.png)

*Figura 08.* La comprobación de las carpetas personales no devuelve ninguna carpeta sin permiso para su propietario.

![Comprobación de conflicto del denegar](../../img/fase1/04-12/12-matriz-permisos/09-conflicto-deny-sin-resultados.png)

*Figura 09.* La consulta de usuarios que estén a la vez en el denegar y en un grupo de proyecto no devuelve nada.

![Miembros de DL_Proyectos_Denegar y comprobación AGDLP](../../img/fase1/04-12/12-matriz-permisos/10-denegar-g-becarios-y-agdlp.png)

*Figura 10.* `DL_Proyectos_Denegar` contiene `G_Becarios`, y ningún DL\_ tiene usuarios como miembros directos.

![Pertenencia de los DL_ (parcial)](../../img/fase1/04-12/12-matriz-permisos/11-agdlp-miembros-parcial.png)

*Figura 11.* Primera parte de la pertenencia de los DL\_ (la captura está cortada).

![Exportación de los permisos de F:\Empresa en FILES01](../../img/fase1/04-12/12-matriz-permisos/12-acl-explicitos-exportada.png)

*Figura 12.* Segunda exportación de los permisos de `F:\Empresa` en FILES01 (`C:\Temp\acl-empresa.csv`), con las primeras 15 filas: Comun, Departamentos, Personales y Proyectos.

![Alcance de las entradas L, D e I](../../img/fase1/04-12/12-matriz-permisos/13-alcance-niveles-l-d-i.png)

*Figura 13.* Alcance de las entradas `_L`, `_D` e `_I`: `None;None` en las de listar y depositar (solo esa carpeta) y `ContainerInherit, ObjectInherit; InheritOnly` en la de consulta de `DL_Comun_Intercambio_I` (solo el contenido).
