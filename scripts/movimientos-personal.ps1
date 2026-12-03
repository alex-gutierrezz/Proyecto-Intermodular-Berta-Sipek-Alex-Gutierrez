<#
.SYNOPSIS
    Movimientos de personal (Anexo I, ap. 11): baja, cambio de departamento, alta y fin de beca.
.EXAMPLE
    .\movimientos-personal.ps1
    .\movimientos-personal.ps1 -Id M1 -WhatIf
    .\movimientos-personal.ps1 -Id M1
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string[]]$Id = @(),
    [string]$RutaMovimientos   = (Join-Path $PSScriptRoot 'datos\movimientos.csv'),
    [string]$RutaAlta          = (Join-Path $PSScriptRoot 'alta-usuarios.ps1'),
    [string]$RutaPersonales    = '\\cibernova.local\empresa\Personales',
    [string]$RutaPerfiles      = '\\files01.cibernova.local\Perfiles$',
    [string]$ServidorPrincipal = 'files01.cibernova.local',
    [string[]]$ServidoresFicheros = @('files01.cibernova.local', 'files02.cibernova.local'),
    [string]$RaizLocal         = 'F:\Empresa',
    [string]$CarpetaLogs       = 'C:\CiberNova\logs'
)

$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory

$script:Simulacion = [bool]$WhatIfPreference
$script:Cambios    = 0
$script:Avisos     = New-Object System.Collections.Generic.List[string]
$script:Errores    = New-Object System.Collections.Generic.List[string]

$marcaLog = Get-Date -Format 'yyyyMMdd-HHmmss'
if (-not (Test-Path -LiteralPath $CarpetaLogs)) { New-Item -ItemType Directory -Path $CarpetaLogs -Force -WhatIf:$false | Out-Null }
$script:FicheroLog = Join-Path $CarpetaLogs "movimientos-personal-$marcaLog.log"

function Escribir-Log {
    param([string]$Linea)
    [System.IO.File]::AppendAllText($script:FicheroLog, $Linea + [Environment]::NewLine, [System.Text.Encoding]::UTF8)
}

function Registrar {
    param([string]$Texto, [ValidateSet('INFO', 'CAMBIO', 'AVISO', 'ERROR')][string]$Nivel = 'INFO')
    $prefijo = if ($script:Simulacion -and $Nivel -eq 'CAMBIO') { 'SIMULADO' } else { $Nivel }
    $linea = '{0} [{1}] {2}' -f (Get-Date -Format 'HH:mm:ss'), $prefijo, $Texto
    Escribir-Log $linea
    switch ($Nivel) {
        'CAMBIO' { $script:Cambios++; Write-Host $linea -ForegroundColor Cyan }
        'AVISO'  { $script:Avisos.Add($Texto); Write-Host $linea -ForegroundColor Yellow }
        'ERROR'  { $script:Errores.Add($Texto); Write-Host $linea -ForegroundColor Red }
        default  { Write-Host $linea }
    }
}

function Informe {
    param([string]$Texto, [string]$Color = 'Gray')
    Escribir-Log $Texto
    Write-Host $Texto -ForegroundColor $Color
}

$script:Cultura = [System.Globalization.CultureInfo]::InvariantCulture

function Formato-Fecha {
    param([datetime]$Fecha)
    return $Fecha.ToString('dd/MM/yyyy', $script:Cultura)
}

function Leer-Fecha {
    param([string]$Texto)
    return [datetime]::ParseExact($Texto, 'dd/MM/yyyy', $script:Cultura)
}

function Get-OUPadre {
    param([string]$DN)
    return ($DN -replace '^CN=.+?(?<!\\),', '')
}

function Get-NombreCN {
    param([string]$DN)
    return (($DN -split '(?<!\\),')[0] -replace '^(CN|OU)=', '')
}

$script:PropiedadesCuenta = 'info', 'Enabled', 'MemberOf', 'Description', 'Department', 'Title', 'Office',
                            'AccountExpirationDate', 'logonHours', 'ProtectedFromAccidentalDeletion',
                            'Manager', 'SID', 'Surname', 'HomeDirectory'

function Get-Cuenta {
    param([string]$Usuario)
    return Get-ADUser -Filter "SamAccountName -eq '$Usuario'" -Properties $script:PropiedadesCuenta
}

function Get-Marca {
    param($Cuenta, [string]$IdMov)
    if (-not $Cuenta -or -not $Cuenta.info) { return $null }
    foreach ($l in ("$($Cuenta.info)" -split "`r?`n")) {
        if ($l -match ('^\s*\[' + [regex]::Escape($IdMov) + '\]')) { return $l.Trim() }
    }
    return $null
}

function Add-Marca {
    param([string]$Usuario, [string]$IdMov, [string]$Texto)
    $c = Get-Cuenta $Usuario
    $linea = "[$IdMov] $Texto"
    if (-not $c) {
        if ($script:Simulacion) { Registrar "${Usuario}: se anotaría en Notas (info): $linea" CAMBIO }
        else { Registrar "${Usuario}: no existe la cuenta, no se puede anotar el movimiento" ERROR }
        return
    }
    if (Get-Marca $c $IdMov) { return }
    $nuevo = if ($c.info) { "$("$($c.info)".TrimEnd())`r`n$linea" } else { $linea }
    if (-not $script:Simulacion) { Set-ADUser -Identity $c.DistinguishedName -Replace @{ info = $nuevo } }
    Registrar "${Usuario}: anotado en Notas (info): $linea" CAMBIO
}

function Get-TextoHorario {
    param($Bytes)
    if ($null -eq $Bytes) { return 'sin restricción' }
    foreach ($b in $Bytes) { if ($b -ne 255) { return 'restringido' } }
    return 'sin restricción'
}

function Get-TextoCaducidad {
    param($Fecha)
    if (-not $Fecha) { return 'nunca' }
    return "último día válido $(Formato-Fecha ([datetime]$Fecha).AddDays(-1))"
}

function Invoke-Ficheros {
    param([string]$Servidor, [scriptblock]$Bloque, [object[]]$Argumentos)
    return Invoke-Command -ComputerName $Servidor -ScriptBlock $Bloque -ArgumentList $Argumentos -ErrorAction Stop
}

$script:BloqueAcceso = {
    param([string]$Ruta, [string]$Sid, [string]$Accion, [bool]$Simular)
    if (-not (Test-Path -LiteralPath $Ruta)) { return 'NOEXISTE' }
    $reglas = @((Get-Acl -LiteralPath $Ruta).GetAccessRules($true, $false, [System.Security.Principal.SecurityIdentifier]) |
                Where-Object { $_.IdentityReference.Value -eq $Sid -and $_.AccessControlType -eq 'Allow' })
    $tiene = $reglas.Count -gt 0
    switch ($Accion) {
        'Ver' { if ($tiene) { return 'PRESENTE' } else { return 'AUSENTE' } }
        'Dar' {
            if ($tiene) { return 'YA' }
            if ($Simular) { return 'SIMULADO' }
            $salida = & icacls.exe $Ruta /grant:r ('*{0}:(OI)(CI)RX' -f $Sid) 2>&1
            if ($LASTEXITCODE -ne 0) { return "ERROR: $($salida -join ' ')" }
            return 'HECHO'
        }
        'Quitar' {
            if (-not $tiene) { return 'YA' }
            if ($Simular) { return 'SIMULADO' }
            $salida = & icacls.exe $Ruta /remove:g ('*{0}' -f $Sid) 2>&1
            if ($LASTEXITCODE -ne 0) { return "ERROR: $($salida -join ' ')" }
            return 'HECHO'
        }
    }
    return "ERROR: acción desconocida $Accion"
}

$script:BloqueTarea = {
    param([string]$Nombre, [string]$Descripcion, [string]$Codificado, [datetime]$Cuando, [bool]$Simular)
    $t = Get-ScheduledTask -TaskPath '\CiberNova\' -TaskName $Nombre -ErrorAction SilentlyContinue
    if ($t) { return "YA|$($t.State)" }
    if ($Simular) { return 'SIMULADO' }
    try {
        $accion     = New-ScheduledTaskAction -Execute 'powershell.exe' `
                        -Argument "-NoProfile -NonInteractive -ExecutionPolicy Bypass -EncodedCommand $Codificado"
        $disparador = New-ScheduledTaskTrigger -Once -At $Cuando
        $principal  = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
        $ajustes    = New-ScheduledTaskSettingsSet -StartWhenAvailable -ExecutionTimeLimit (New-TimeSpan -Minutes 10)
        Register-ScheduledTask -TaskPath '\CiberNova\' -TaskName $Nombre -Description $Descripcion `
            -Action $accion -Trigger $disparador -Principal $principal -Settings $ajustes -ErrorAction Stop | Out-Null
    } catch {
        return "ERROR: $($_.Exception.Message)"
    }
    return 'CREADA'
}

$script:BloqueCuota = {
    param([string]$Ruta, [string]$Plantilla, [int]$Esperar, [bool]$Simular)
    $limite = (Get-Date).AddSeconds($Esperar)
    while (-not (Test-Path -LiteralPath $Ruta) -and (Get-Date) -lt $limite) { Start-Sleep -Seconds 5 }
    if (-not (Test-Path -LiteralPath $Ruta)) { return 'NOEXISTE' }
    if (-not (Get-FsrmQuotaTemplate -Name $Plantilla -ErrorAction SilentlyContinue)) { return "ERROR: no existe la plantilla $Plantilla" }
    $q = Get-FsrmQuota -Path $Ruta -ErrorAction SilentlyContinue
    if ($q -and $q.Template -eq $Plantilla) { return "YA|$Plantilla" }
    $antes = if (-not $q) { 'sin cuota' } elseif ($q.Template) { $q.Template } else { "$([math]::Round($q.Size / 1MB)) MB" }
    if ($Simular) { return "SIMULADO|$antes" }
    for ($i = 1; $i -le 3; $i++) {
        try {
            if (Get-FsrmQuota -Path $Ruta -ErrorAction SilentlyContinue) { Remove-FsrmQuota -Path $Ruta -Confirm:$false -ErrorAction Stop }
            New-FsrmQuota -Path $Ruta -Template $Plantilla -ErrorAction Stop | Out-Null
            break
        } catch {
            if ($i -eq 3) { return "ERROR: $($_.Exception.Message)" }
            Start-Sleep -Seconds 3
        }
    }
    $q = Get-FsrmQuota -Path $Ruta -ErrorAction SilentlyContinue
    if ($q -and $q.Template -eq $Plantilla) { return "CAMBIADA|$antes" }
    return "ERROR: después del cambio la cuota es '$($q.Template)'"
}

$script:BloqueLeerCuota = {
    param([string]$Ruta)
    if (-not (Test-Path -LiteralPath $Ruta)) { return 'no existe la carpeta' }
    $q = Get-FsrmQuota -Path $Ruta -ErrorAction SilentlyContinue
    if (-not $q) { return 'sin cuota' }
    return ('{0} ({1} MB usados de {2} MB)' -f $q.Template, [math]::Round($q.Usage / 1MB, 1), [math]::Round($q.Size / 1MB))
}

$script:BloquePropietario = {
    param([string]$Raiz, [string]$Sid, [bool]$Simular)
    if (-not (Test-Path -LiteralPath $Raiz)) { return @('NOEXISTE') }
    $resultado = @()
    $elementos = @(Get-Item -LiteralPath $Raiz -Force) + @(Get-ChildItem -LiteralPath $Raiz -Recurse -Force -ErrorAction SilentlyContinue)
    foreach ($e in $elementos) {
        try { $propietario = (Get-Acl -LiteralPath $e.FullName).GetOwner([System.Security.Principal.SecurityIdentifier]).Value }
        catch { $resultado += "ERROR|$($e.FullName)|no se pudo leer: $($_.Exception.Message)"; continue }
        if ($propietario -ne $Sid) { continue }
        if (-not $Simular) {
            $salida = & icacls.exe $e.FullName /setowner '*S-1-5-32-544' /q 2>&1
            if ($LASTEXITCODE -ne 0) { $resultado += "ERROR|$($e.FullName)|$($salida -join ' ')"; continue }
        }
        $resultado += "OK|$($e.FullName)"
    }
    return $resultado
}

$script:BloqueEstadoBaja = {
    param([string]$Ruta, [string]$Sid, [string]$Tarea)
    $r = [ordered]@{ Carpeta = (Test-Path -LiteralPath $Ruta); Acceso = $false; Tarea = 'no existe'; Proxima = ''; Ultima = '' }
    if ($r.Carpeta -and $Sid) {
        $r.Acceso = @((Get-Acl -LiteralPath $Ruta).GetAccessRules($true, $false, [System.Security.Principal.SecurityIdentifier]) |
                      Where-Object { $_.IdentityReference.Value -eq $Sid -and $_.AccessControlType -eq 'Allow' }).Count -gt 0
    }
    if ($Tarea) {
        $t = Get-ScheduledTask -TaskPath '\CiberNova\' -TaskName $Tarea -ErrorAction SilentlyContinue
        if ($t) {
            $info = Get-ScheduledTaskInfo -InputObject $t
            $r.Tarea   = "$($t.State)"
            $r.Proxima = "$($info.NextRunTime)"
            $r.Ultima  = if ($info.LastRunTime -and $info.LastRunTime.Year -gt 2000) { "$($info.LastRunTime) (resultado $($info.LastTaskResult))" } else { 'todavía no se ha ejecutado' }
        }
    }
    return [pscustomobject]$r
}

$script:PlantillaTarea = @'
$ruta = '__RUTA__'
$sid  = '__SID__'
$carpetaLog = 'C:\CiberNova\logs'
if (-not (Test-Path -LiteralPath $carpetaLog)) { New-Item -ItemType Directory -Path $carpetaLog -Force | Out-Null }
$salida = & icacls.exe $ruta /remove:g ('*' + $sid) 2>&1
$codigo = $LASTEXITCODE
Add-Content -LiteralPath (Join-Path $carpetaLog 'fin-acceso-temporal.log') -Value ('{0} icacls /remove:g {1} en {2}: codigo {3} {4}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $sid, $ruta, $codigo, ($salida -join ' '))
exit $codigo
'@

function Get-NombreTarea {
    param([string]$Usuario, [string]$Responsable)
    return "Fin acceso $Responsable a carpeta de $Usuario"
}

function Get-Plantilla {
    param([string]$Cuota)
    $mapa = @{ '2GB' = 'CN-Personal-2GB'; '5GB' = 'CN-Personal-5GB'; '500MB' = 'CN-Personal-500MB' }
    $c = "$Cuota".Trim().ToUpperInvariant()
    if (-not $mapa.ContainsKey($c)) { throw "Cuota desconocida '$Cuota' (se esperaba 2GB, 5GB o 500MB)" }
    return $mapa[$c]
}

$dominio = Get-ADDomain
$raiz    = "OU=CiberNova,$($dominio.DistinguishedName)"
$ouBajas = "OU=Bajas,$raiz"

$movs = @(Import-Csv -Path $RutaMovimientos -Delimiter ';' -Encoding UTF8 | Where-Object { $_.Id -and $_.Id.Trim() })
if ($movs.Count -eq 0) { throw "No hay movimientos en $RutaMovimientos" }
$columnas = 'Id', 'Tipo', 'Usuario', 'Nombre', 'Apellido1', 'Apellido2', 'Departamento', 'Puesto', 'Sede',
            'Responsable', 'GruposAdicionales', 'Perfil', 'CuotaPersonal', 'Observaciones', 'AccesoTemporal', 'DiasAcceso'
$faltan = $columnas | Where-Object { $movs[0].PSObject.Properties.Name -notcontains $_ }
if ($faltan) { throw "A $RutaMovimientos le faltan las columnas: $($faltan -join ', ')" }

$porId = [ordered]@{}
foreach ($m in $movs) {
    $clave = $m.Id.Trim().ToUpperInvariant()
    if ($porId.Contains($clave)) { throw "El Id $clave está repetido en $RutaMovimientos" }
    $tipo = "$($m.Tipo)".Trim()
    if (@('Baja', 'CambioDepartamento', 'Alta', 'FinBecario') -notcontains $tipo) { throw "Movimiento ${clave}: tipo desconocido '$tipo'" }
    if (-not "$($m.Usuario)".Trim()) { throw "Movimiento ${clave}: falta el usuario" }
    if ($tipo -ne 'Baja') { [void](Get-Plantilla $m.CuotaPersonal) }
    $porId[$clave] = $m
}

$pedidos = @($Id | Where-Object { $_ } | ForEach-Object { $_.Trim().ToUpperInvariant() } | Select-Object -Unique)
foreach ($p in $pedidos) { if (-not $porId.Contains($p)) { throw "El movimiento $p no está en $RutaMovimientos" } }

function Mostrar-Estado {
    param([string[]]$Ids)
    Informe ''
    Informe '=== Estado de los movimientos de personal ===' 'White'
    $tabla = foreach ($i in $Ids) {
        $m = $porId[$i]
        $sam = "$($m.Usuario)".Trim().ToLowerInvariant()
        $marca = Get-Marca (Get-Cuenta $sam) $i
        $fecha = if ($marca -and $marca -match '^\[\S+\]\s+(\d{2}/\d{2}/\d{4})') { $Matches[1] } else { '' }
        [pscustomobject]@{ Id = $i; Tipo = "$($m.Tipo)".Trim(); Usuario = $sam
                           Estado = $(if ($marca) { 'Aplicado' } else { 'Pendiente' }); Fecha = $fecha }
    }
    Informe (($tabla | Format-Table -AutoSize | Out-String).TrimEnd()) 'White'

    foreach ($i in $Ids) {
        $m   = $porId[$i]
        $sam = "$($m.Usuario)".Trim().ToLowerInvariant()
        $c   = Get-Cuenta $sam
        Informe ''
        Informe "[$i] $("$($m.Tipo)".Trim()) - $sam" 'White'
        if (-not $c) { Informe '    La cuenta no existe todavía.'; continue }
        $grupos = @($c.MemberOf | ForEach-Object { Get-NombreCN $_ } | Sort-Object)
        Informe ('    Habilitada: {0} | OU: {1} | Departamento: {2} | Puesto: {3}' -f
                 $(if ($c.Enabled) { 'sí' } else { 'no' }), (Get-NombreCN (Get-OUPadre $c.DistinguishedName)), $c.Department, $c.Title)
        Informe ('    Grupos: {0}' -f $(if ($grupos) { $grupos -join ', ' } else { '(ninguno, solo Usuarios del dominio)' }))
        Informe ('    Caducidad: {0} | Horario: {1} | Responsable: {2}' -f (Get-TextoCaducidad $c.AccountExpirationDate),
                 (Get-TextoHorario $c.logonHours), $(if ($c.Manager) { Get-NombreCN $c.Manager } else { '-' }))
        $marca = Get-Marca $c $i
        if ($marca) { Informe "    Notas: $marca" }

        $rutaLocal = "$RaizLocal\Personales\$sam"
        if ("$($m.Tipo)".Trim() -eq 'Baja') {
            $resp = "$($m.AccesoTemporal)".Trim().ToLowerInvariant()
            if (-not $resp) { continue }
            $cResp = Get-Cuenta $resp
            $sidResp = if ($cResp) { $cResp.SID.Value } else { '' }
            try {
                $e = Invoke-Ficheros $ServidorPrincipal $script:BloqueEstadoBaja @($rutaLocal, $sidResp, (Get-NombreTarea $sam $resp))
                $hasta = if ($marca -and $marca -match 'hasta el (\d{2}/\d{2}/\d{4})') { " (hasta el $($Matches[1]))" } else { '' }
                Informe ('    Consulta de {0} sobre {1}: {2}{3}' -f $resp, $rutaLocal, $(if ($e.Acceso) { 'sí' } else { 'no' }), $hasta)
                Informe ('    Tarea programada en {0}: {1}{2}' -f $ServidorPrincipal, $e.Tarea,
                         $(if ($e.Tarea -ne 'no existe') { " | próxima ejecución: $($e.Proxima) | última: $($e.Ultima)" } else { '' }))
            } catch {
                Informe "    No se pudo consultar $ServidorPrincipal`: $($_.Exception.Message)" 'Yellow'
            }
        } else {
            foreach ($srv in $ServidoresFicheros) {
                try { $texto = Invoke-Ficheros $srv $script:BloqueLeerCuota @($rutaLocal) }
                catch { $texto = "no se pudo consultar: $($_.Exception.Message)" }
                Informe ('    Cuota en {0}: {1}' -f ($srv -split '\.')[0].ToUpperInvariant(), $texto)
            }
        }
    }
    Informe ''
}

if ($pedidos.Count -eq 0) {
    Mostrar-Estado @($porId.Keys)
    Write-Host "Para aplicar un movimiento: .\movimientos-personal.ps1 -Id <Id> -WhatIf (simulación) y después sin -WhatIf."
    Write-Host "Log: $script:FicheroLog"
    return
}

Registrar "Inicio de los movimientos $($pedidos -join ', ')$(if ($script:Simulacion) { ' (SIMULACIÓN: -WhatIf)' })"
Registrar "Ejecuta: $([Security.Principal.WindowsIdentity]::GetCurrent().Name) en $env:COMPUTERNAME"

$sidAdminsDominio = "$($dominio.DomainSID.Value)-512"
$enAdmins = @([Security.Principal.WindowsIdentity]::GetCurrent().Groups | Where-Object { $_.Value -eq $sidAdminsDominio }).Count -gt 0
if (-not $enAdmins) {
    throw 'Hay que ejecutarlo con una cuenta de Admins. del dominio (una cuenta adm. o Administrador) y con PowerShell abierto como administrador.'
}

foreach ($srv in $ServidoresFicheros) {
    try { [void](Test-WSMan -ComputerName $srv -ErrorAction Stop) }
    catch { throw "No hay conexión WinRM con $srv`: $($_.Exception.Message)" }
}

$conAlta = @($pedidos | Where-Object { "$($porId[$_].Tipo)".Trim() -ne 'Baja' })
if ($conAlta.Count -gt 0) {
    if (-not (Test-Path -LiteralPath $RutaAlta)) { throw "No existe $RutaAlta" }
    if (-not (Get-Command $RutaAlta).Parameters.ContainsKey('IncluirMovimientos')) {
        throw "$RutaAlta es una versión antigua (no admite -IncluirMovimientos). Copia la del repositorio."
    }
}

function Aplicar-Baja {
    param([string]$IdMov, $Mov)
    $sam = "$($Mov.Usuario)".Trim().ToLowerInvariant()
    Registrar "--- $IdMov baja de $sam ---"
    $c = Get-Cuenta $sam
    if (-not $c) { Registrar "${IdMov}: no existe la cuenta $sam" ERROR; return }

    $resp = "$($Mov.AccesoTemporal)".Trim().ToLowerInvariant()
    $dias = 0
    if ("$($Mov.DiasAcceso)".Trim()) { $dias = [int]"$($Mov.DiasAcceso)".Trim() }
    $cResp = $null
    if ($resp) {
        $cResp = Get-Cuenta $resp
        if (-not $cResp) { Registrar "${IdMov}: no existe la cuenta del responsable $resp" ERROR; return }
        if (-not $cResp.Enabled) { Registrar "${IdMov}: la cuenta del responsable $resp está deshabilitada" ERROR; return }
    }

    $marca = Get-Marca $c $IdMov
    if ($marca) {
        Registrar "${IdMov}: ya estaba aplicado ($marca). Se comprueba que todo sigue igual."
        $fechaBaja = Leer-Fecha ([regex]::Match($marca, '^\[\S+\]\s+(\d{2}/\d{2}/\d{4})').Groups[1].Value)
        $mHasta = [regex]::Match($marca, 'hasta el (\d{2}/\d{2}/\d{4})')
        $hasta = if ($mHasta.Success) { Leer-Fecha $mHasta.Groups[1].Value } else { $null }
    } else {
        $fechaBaja = (Get-Date).Date
        $hasta = if ($resp -and $dias -gt 0) { $fechaBaja.AddDays($dias) } else { $null }
        $grupos = @($c.MemberOf | ForEach-Object { Get-NombreCN $_ } | Sort-Object)
        $texto = "$(Formato-Fecha $fechaBaja) Baja. Grupos que tenía: $(if ($grupos) { $grupos -join ', ' } else { 'ninguno' })."
        if ($hasta) { $texto += " Consulta de la carpeta personal para $resp hasta el $(Formato-Fecha $hasta) (incluido)." }
        Add-Marca $sam $IdMov $texto
    }

    $dn = $c.DistinguishedName
    if ($c.Enabled) {
        if (-not $script:Simulacion) { Disable-ADAccount -Identity $dn }
        Registrar "${sam}: cuenta deshabilitada" CAMBIO
    }
    foreach ($g in @($c.MemberOf)) {
        if (-not $script:Simulacion) { Remove-ADGroupMember -Identity $g -Members $dn -Confirm:$false }
        Registrar "${sam}: sale de $(Get-NombreCN $g)" CAMBIO
    }
    if ((Get-OUPadre $dn) -ne $ouBajas) {
        if (-not $script:Simulacion) {
            if ($c.ProtectedFromAccidentalDeletion) { Set-ADObject -Identity $dn -ProtectedFromAccidentalDeletion $false }
            Move-ADObject -Identity $dn -TargetPath $ouBajas
        }
        Registrar "${sam}: movida a $ouBajas" CAMBIO
    }
    if (-not $script:Simulacion) { $c = Get-Cuenta $sam; $dn = $c.DistinguishedName }
    if (-not $c.ProtectedFromAccidentalDeletion) {
        if (-not $script:Simulacion) { Set-ADObject -Identity $dn -ProtectedFromAccidentalDeletion $true }
        Registrar "${sam}: protegida contra el borrado accidental" CAMBIO
    }
    if ("$($c.Description)" -notlike 'Baja *') {
        $desc = "Baja $(Formato-Fecha $fechaBaja)$(if ($c.Description) { " - $($c.Description)" })"
        if (-not $script:Simulacion) { Set-ADUser -Identity $dn -Description $desc }
        Registrar "${sam}: descripción '$desc'" CAMBIO
    }

    if (-not $hasta) { Registrar "${IdMov}: sin acceso temporal a la carpeta personal"; return }
    $rutaLocal = "$RaizLocal\Personales\$sam"
    $sidResp = $cResp.SID.Value
    $vigente = (Get-Date).Date -le $hasta
    $accion = if ($vigente) { 'Dar' } else { 'Quitar' }
    $res = Invoke-Ficheros $ServidorPrincipal $script:BloqueAcceso @($rutaLocal, $sidResp, $accion, $script:Simulacion)
    switch -Wildcard ($res) {
        'NOEXISTE' { Registrar "${IdMov}: no existe $rutaLocal en $ServidorPrincipal" ERROR }
        'ERROR*'   { Registrar "${IdMov}: icacls en ${rutaLocal}: $res" ERROR }
        'YA'       { Registrar "${IdMov}: el permiso de $resp sobre $rutaLocal ya está como debe ($(if ($vigente) { 'concedido' } else { 'retirado' }))" }
        default    {
            if ($vigente) { Registrar "${IdMov}: $resp puede consultar $rutaLocal hasta el $(Formato-Fecha $hasta)" CAMBIO }
            else          { Registrar "${IdMov}: plazo acabado el $(Formato-Fecha $hasta): se retira el permiso de $resp" CAMBIO }
        }
    }
    if (-not $vigente) { return }

    $cuando = $hasta.AddDays(1).AddMinutes(5)
    $codigo = $script:PlantillaTarea.Replace('__RUTA__', $rutaLocal).Replace('__SID__', $sidResp)
    $codificado = [Convert]::ToBase64String([System.Text.Encoding]::Unicode.GetBytes($codigo))
    $nombreTarea = Get-NombreTarea $sam $resp
    $descTarea = "Anexo I, ap. 11: retira el permiso de consulta de $resp sobre $rutaLocal (baja de $sam, último día $(Formato-Fecha $hasta))."
    $res = Invoke-Ficheros $ServidorPrincipal $script:BloqueTarea @($nombreTarea, $descTarea, $codificado, $cuando, $script:Simulacion)
    switch -Wildcard ($res) {
        'ERROR*' { Registrar "${IdMov}: tarea programada: $res" ERROR }
        'YA*'    { Registrar "${IdMov}: la tarea \CiberNova\$nombreTarea ya existe en $ServidorPrincipal ($(($res -split '\|')[1]))" }
        default  { Registrar "${IdMov}: tarea \CiberNova\$nombreTarea en $ServidorPrincipal para el $($cuando.ToString('dd/MM/yyyy HH:mm', $script:Cultura))" CAMBIO }
    }
}

function Ajustar-Cuota {
    param([string]$IdMov, [string]$Usuario, [string]$Plantilla, [int]$Esperar)
    $rutaLocal = "$RaizLocal\Personales\$Usuario"
    foreach ($srv in $ServidoresFicheros) {
        $nombre = ($srv -split '\.')[0].ToUpperInvariant()
        try { $res = Invoke-Ficheros $srv $script:BloqueCuota @($rutaLocal, $Plantilla, $Esperar, $script:Simulacion) }
        catch { Registrar "${IdMov}: no se pudo ajustar la cuota en ${nombre}: $($_.Exception.Message)" ERROR; continue }
        switch -Wildcard ($res) {
            'NOEXISTE' {
                if ($script:Simulacion) { Registrar "${IdMov}: ${nombre}: la carpeta $rutaLocal aún no existe (se crea al aplicar); cuota prevista $Plantilla" }
                else { Registrar "${IdMov}: ${nombre}: $rutaLocal no existe (¿DFS-R aún no la ha replicado?). Vuelve a lanzar el movimiento en unos minutos." ERROR }
            }
            'ERROR*'     { Registrar "${IdMov}: ${nombre}: $res" ERROR }
            'YA*'        { Registrar "${IdMov}: ${nombre}: cuota de $Usuario ya en $Plantilla" }
            'SIMULADO*'  { Registrar "${IdMov}: ${nombre}: cuota de $Usuario de $(($res -split '\|')[1]) a $Plantilla" CAMBIO }
            'CAMBIADA*'  { Registrar "${IdMov}: ${nombre}: cuota de $Usuario de $(($res -split '\|')[1]) a $Plantilla" CAMBIO }
            default      { Registrar "${IdMov}: ${nombre}: respuesta inesperada '$res'" ERROR }
        }
    }
}

function Aplicar-ConAlta {
    param([string[]]$Ids)
    Registrar "--- $($Ids -join ', '): comprobaciones ---"

    $origen = @{}
    foreach ($i in $Ids) {
        $m = $porId[$i]; $tipo = "$($m.Tipo)".Trim(); $sam = "$($m.Usuario)".Trim().ToLowerInvariant()
        $c = Get-Cuenta $sam
        if ($c -and (Get-OUPadre $c.DistinguishedName) -eq $ouBajas) { Registrar "${i}: $sam está en OU=Bajas; no se aplica" ERROR; return }
        switch ($tipo) {
            'Alta' {
                if ($c -and -not (Get-Marca $c $i)) {
                    Registrar "${i}: $sam ya existe sin la marca del movimiento: el alta comprobará que es la misma persona" AVISO
                }
            }
            'CambioDepartamento' {
                if (-not $c) { Registrar "${i}: no existe la cuenta $sam" ERROR; return }
                $marca = Get-Marca $c $i
                $mOrigen = [regex]::Match("$marca", 'Cambio de departamento de (\S+) a ')
                $origen[$i] = if ($mOrigen.Success) { $mOrigen.Groups[1].Value } else { "$($c.Department)" }
                Registrar "${i}: $sam pasa de $($origen[$i]) a $("$($m.Departamento)".Trim())"
            }
            'FinBecario' {
                if (-not $c) { Registrar "${i}: no existe la cuenta $sam" ERROR; return }
            }
        }
    }

    Registrar "--- $($Ids -join ', '): alta-usuarios.ps1 (su salida sigue a continuación) ---"
    $parametros = @{
        RutaMovimientos    = $RutaMovimientos
        IncluirMovimientos = $Ids
        RutaPersonales     = $RutaPersonales
        RutaPerfiles       = $RutaPerfiles
        WhatIf             = $script:Simulacion
    }
    try {
        $r = @(& $RutaAlta @parametros) | Where-Object { $_ -and $_.PSObject.Properties['Cambios'] } | Select-Object -Last 1
    } catch {
        Registrar "alta-usuarios.ps1 se ha parado: $($_.Exception.Message)" ERROR
        return
    }
    if (-not $r) { Registrar 'alta-usuarios.ps1 no ha devuelto su resumen' ERROR; return }
    Registrar ("alta-usuarios.ps1: cambios {0} · cuentas creadas {1} · avisos {2} · errores {3} · log {4}" -f
               $r.Cambios, $r.Creados, @($r.Avisos).Count, @($r.Errores).Count, $r.Log)
    foreach ($a in @($r.Avisos))  { Registrar "alta-usuarios.ps1: $a" AVISO }
    foreach ($e in @($r.Errores)) { Registrar "alta-usuarios.ps1: $e" ERROR }
    if ($r.Credenciales) { Registrar "Contraseña inicial de las cuentas nuevas en $($r.Credenciales) (entregarla y borrar el fichero)" }
    if (@($r.Errores).Count -gt 0) { Registrar 'Con errores en el alta no se ajustan cuotas ni se anotan los movimientos' ERROR; return }

    foreach ($i in $Ids) {
        $m = $porId[$i]; $tipo = "$($m.Tipo)".Trim(); $sam = "$($m.Usuario)".Trim().ToLowerInvariant()
        $erroresAntes = $script:Errores.Count
        $plantilla = Get-Plantilla $m.CuotaPersonal
        $destino = "$($m.Departamento)".Trim()
        $esperar = if ($tipo -eq 'Alta' -and -not $script:Simulacion) { 180 } else { 0 }
        Ajustar-Cuota $i $sam $plantilla $esperar

        if ($tipo -eq 'CambioDepartamento' -and $origen[$i] -and $origen[$i] -ne $destino) {
            $c = Get-Cuenta $sam
            $carpeta = "$RaizLocal\Departamentos\$($origen[$i])"
            try { $lista = @(Invoke-Ficheros $ServidorPrincipal $script:BloquePropietario @($carpeta, $c.SID.Value, $script:Simulacion)) }
            catch { Registrar "${i}: no se pudo revisar $carpeta en ${ServidorPrincipal}: $($_.Exception.Message)" ERROR; $lista = @() }
            if ($lista -contains 'NOEXISTE') { Registrar "${i}: no existe $carpeta en $ServidorPrincipal" ERROR }
            $ok = @($lista | Where-Object { $_ -like 'OK|*' })
            foreach ($l in @($lista | Where-Object { $_ -like 'ERROR|*' })) { Registrar "${i}: propietario: $($l.Substring(6))" ERROR }
            foreach ($l in $ok) { Registrar "${i}: $($l.Substring(3)): propietario $sam -> Administradores" CAMBIO }
            if ($ok.Count -eq 0 -and $lista -notcontains 'NOEXISTE') { Registrar "${i}: $sam no es propietario de nada en $carpeta" }
        }

        if ($script:Errores.Count -gt $erroresAntes) { Registrar "${i}: hay errores; no se anota como hecho. Corrígelos y vuelve a lanzarlo." ERROR; continue }
        $hoy = Formato-Fecha (Get-Date)
        $c = Get-Cuenta $sam
        $marcaPrevia = Get-Marca $c $i
        if ($marcaPrevia) { Registrar "${i}: ya estaba anotado ($marcaPrevia)"; continue }
        $texto = switch ($tipo) {
            'CambioDepartamento' { "$hoy Cambio de departamento de $($origen[$i]) a $destino. Cuota $("$($m.CuotaPersonal)".Trim())." }
            'Alta'               { "$hoy Alta: $("$($m.Puesto)".Trim()) en $destino ($("$($m.Sede)".Trim())). Grupos adicionales: $(if ("$($m.GruposAdicionales)".Trim()) { "$($m.GruposAdicionales)".Trim() } else { 'ninguno' })." }
            'FinBecario'         { "$hoy Fin de beca: pasa a $("$($m.Puesto)".Trim()). Sin caducidad ni horario, fuera de G_Becarios, cuota $("$($m.CuotaPersonal)".Trim())." }
        }
        Add-Marca $sam $i $texto
    }
}

foreach ($i in @($pedidos | Where-Object { "$($porId[$_].Tipo)".Trim() -eq 'Baja' })) {
    try { Aplicar-Baja $i $porId[$i] }
    catch { Registrar "${i}: $($_.Exception.Message)" ERROR }
}
if ($conAlta.Count -gt 0) {
    try { Aplicar-ConAlta $conAlta }
    catch { Registrar "$($conAlta -join ', '): $($_.Exception.Message)" ERROR }
}

Mostrar-Estado $pedidos

Registrar ("Fin. Cambios: {0} · avisos: {1} · errores: {2}" -f $script:Cambios, $script:Avisos.Count, $script:Errores.Count)
if (-not $script:Simulacion -and $script:Errores.Count -eq 0) {
    Registrar 'Los cambios de grupo se aplican cuando el usuario vuelve a iniciar sesión (cerrar sesión antes de probar).'
}
Write-Host "Log: $script:FicheroLog"

[pscustomobject]@{
    Simulacion = $script:Simulacion
    Movimientos = $pedidos
    Cambios    = $script:Cambios
    Avisos     = $script:Avisos.ToArray()
    Errores    = $script:Errores.ToArray()
    Log        = $script:FicheroLog
}
