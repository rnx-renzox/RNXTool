#==========================================================================
# LOGICA - TAB UTILIDADES GENERALES
#==========================================================================

# OEMINFO MDM HONOR
$btnEditOem.Add_Click({
    $fd=New-Object System.Windows.Forms.OpenFileDialog
    $fd.Filter="OEMINFO Files (*.img;*.bin)|*.img;*.bin|Todos|*.*"
    if ($fd.ShowDialog() -ne "OK") { return }
    $Global:_oemPath=$fd.FileName
    $Global:_oemRoot=$script:SCRIPT_ROOT
    $fn=[System.IO.Path]::GetFileName($Global:_oemPath)
    $fs=(Get-Item $Global:_oemPath).Length
    GenLog "`r`n[*] ===== OEMINFO MDM HONOR ====="
    GenLog "[*] Archivo : $fn  ($([math]::Round($fs/1KB,2)) KB)"
    GenLog "[~] Procesando..."
    $Global:_btnOem=$btnEditOem; $Global:_btnOem.Enabled=$false; $Global:_btnOem.Text="PROCESANDO..."
    $stamp=Get-Date -Format "dd-MM-yyyy_HH-mm-ss"
    $backDir=[System.IO.Path]::Combine($Global:_oemRoot,"BACKUPS","OEMINFO_MDM_HONOR",$stamp)
    [OemPatcher]::Run($Global:_oemPath,$backDir)
    $Global:_oemTimer=New-Object System.Windows.Forms.Timer; $Global:_oemTimer.Interval=400
    $Global:_oemTimer.Add_Tick({
        $msg=""
        while ([OemPatcher]::Q.TryDequeue([ref]$msg)) { GenLog $msg }
        if ([OemPatcher]::Done) {
            $Global:_oemTimer.Stop(); $Global:_oemTimer.Dispose()
            $Global:_btnOem.Enabled=$true; $Global:_btnOem.Text="OEMINFO MDM HONOR"
        }
    })
    $Global:_oemTimer.Start()
})

#==========================================================================
# MODEM MI ACCOUNT - edita modem.img / modem.bin
# Entra a /image y renombra todos los archivos cardapp.xxx a 00000000000
# Soporta seleccion de 1 o 2 archivos (modem_a + modem_b, tipico en Xiaomi)
#==========================================================================
$btnEFSMod.Add_Click({
    $btnEFSMod.Enabled = $false; $btnEFSMod.Text = "PROCESANDO..."
    [System.Windows.Forms.Application]::DoEvents()
    try {
        GenLog ""
        GenLog "[*] =========================================="
        GenLog "[*]   MODEM MI ACCOUNT  -  RNX TOOL PRO"
        GenLog "[*]   Renombrar cardapp.xxx -> 00000000000"
        GenLog "[*] =========================================="
        GenLog ""
        GenLog "[~] Selecciona 1 o 2 archivos modem (modem.img / modem.bin)"
        GenLog "[~] Algunos Xiaomi traen modem_a y modem_b - selecciona ambos"
        GenLog ""

        $fd = New-Object System.Windows.Forms.OpenFileDialog
        $fd.Filter    = "Modem Image (*.img;*.bin)|*.img;*.bin|Todos|*.*"
        $fd.Title     = "Selecciona modem.img / modem.bin (CTRL para seleccionar 2)"
        $fd.Multiselect = $true
        if ($fd.ShowDialog() -ne "OK") {
            GenLog "[~] Cancelado."
            return
        }

        $selectedFiles = $fd.FileNames
        if ($selectedFiles.Count -eq 0) { GenLog "[~] Sin archivos seleccionados."; return }
        if ($selectedFiles.Count -gt 2) {
            GenLog "[!] Maximo 2 archivos permitidos (modem_a + modem_b). Seleccionaste: $($selectedFiles.Count)"
            GenLog "[~] Por favor selecciona solo 1 o 2 archivos."
            return
        }

        GenLog "[+] Archivos seleccionados: $($selectedFiles.Count)"
        foreach ($f in $selectedFiles) {
            $fn = [System.IO.Path]::GetFileName($f)
            $fs = [math]::Round((Get-Item $f).Length / 1MB, 2)
            GenLog "    -> $fn  ($fs MB)"
        }
        GenLog ""

        $modemRoot = $script:SCRIPT_ROOT
        $stamp   = Get-Date -Format "dd-MM-yyyy_HH-mm-ss"
        $backDir = [System.IO.Path]::Combine($modemRoot, "BACKUPS", "MODEM_MI_ACCOUNT", $stamp)

        [ModemMiPatcher]::Run($selectedFiles, $backDir)

        $Global:_modemTimer = New-Object System.Windows.Forms.Timer
        $Global:_modemTimer.Interval = 500
        $Global:_modemTimer.Add_Tick({
            $msg = ""
            while ([ModemMiPatcher]::Q.TryDequeue([ref]$msg)) { GenLog $msg }
            if ([ModemMiPatcher]::Done) {
                $Global:_modemTimer.Stop(); $Global:_modemTimer.Dispose()
                $btnEFSMod.Enabled = $true
                $btnEFSMod.Text    = "MODEM MI ACCOUNT"
            }
        })
        $Global:_modemTimer.Start()

    } catch {
        GenLog "[!] Error inesperado: $_"
        $btnEFSMod.Enabled = $true; $btnEFSMod.Text = "MODEM MI ACCOUNT"
    }
    # No finally aqui: el timer reestablece el boton al terminar
})

# BORRAR DATOS
$btnsG1[0].Add_Click({
    GenLog "[*] BORRAR DATOS..."
    if (-not (Check-ADB)) { GenLog "[!] No hay equipo ADB."; return }
    $r=[System.Windows.Forms.MessageBox]::Show("Esto borrara TODOS los datos.`nEsta seguro?","CONFIRMAR",
        [System.Windows.Forms.MessageBoxButtons]::YesNo,[System.Windows.Forms.MessageBoxIcon]::Warning)
    if ($r -eq "Yes") {
        GenLog "[~] Enviando wipe..."; & adb shell "wipe data" 2>$null; & adb reboot recovery 2>$null
        GenLog "[OK] Wipe enviado - reiniciando recovery."
    } else { GenLog "[~] Cancelado." }
})
# DESHABILITAR OTA
$btnsG1[1].Add_Click({
    GenLog "[*] DESHABILITANDO OTA..."
    if (-not (Check-ADB)) { GenLog "[!] No hay equipo ADB."; return }
    & adb shell "pm disable com.wssyncmldm" 2>$null
    & adb shell "pm disable com.sec.android.soagent" 2>$null
    GenLog "[OK] OTA deshabilitado."
})
# FLASHEAR ROOT
$btnsG1[2].Add_Click({ GenLog "[>] FLASHEAR ROOT: usa Magisk patched boot.img en INICIAR FLASHEO" })
# VERIFICAR ROOT
$btnsG1[3].Add_Click({
    if (-not (Check-ADB)) { GenLog "[!] No hay equipo ADB."; return }
    GenLog "[*] Verificando root..."; $r=Detect-Root; GenLog "[+] ROOT STATE : $r"
    $rootStr2=if ($r -ne "NO ROOT") {"SI"} else {"NO"}; $Global:lblRoot.Text = "ROOT        : $rootStr2"
    $Global:lblRoot.ForeColor = if ($r -ne "NO ROOT") {[System.Drawing.Color]::Lime} else {[System.Drawing.Color]::Red}
})
# EFS SAMSUNG SIM 2
$btnEFSDirec.Add_Click({
    $fd = New-Object System.Windows.Forms.OpenFileDialog
    $fd.Filter = "EFS Image (*.img;*.bin)|*.img;*.bin|Todos|*.*"
    $fd.Title  = "Selecciona archivo EFS Samsung (efs.img / efs.bin)"
    if ($fd.ShowDialog() -ne "OK") { return }
    $Global:_efsPath = $fd.FileName
    $Global:_efsRoot = $script:SCRIPT_ROOT
    $fn = [System.IO.Path]::GetFileName($Global:_efsPath)
    $fs = (Get-Item $Global:_efsPath).Length
    GenLog "`r`n[*] ===== EFS SAMSUNG SIM 2 ====="
    GenLog "[*] Archivo : $fn  ($([math]::Round($fs/1KB,2)) KB)"
    GenLog "[~] Editando imagen EFS directamente (sin ADB, sin montar)..."
    $Global:_btnEfsDirec = $btnEFSDirec
    $Global:_btnEfsDirec.Enabled = $false
    $Global:_btnEfsDirec.Text    = "PROCESANDO..."
    $stamp   = Get-Date -Format "dd-MM-yyyy_HH-mm-ss"
    $backDir = [System.IO.Path]::Combine($Global:_efsRoot, "BACKUPS", "EFS_SAMSUNG_SIM2", $stamp)
    [EfsPatcher]::Run($Global:_efsPath, $backDir)
    $Global:_efsDirTimer = New-Object System.Windows.Forms.Timer
    $Global:_efsDirTimer.Interval = 400
    $Global:_efsDirTimer.Add_Tick({
        $msg = ""
        while ([EfsPatcher]::Q.TryDequeue([ref]$msg)) { GenLog $msg }
        if ([EfsPatcher]::Done) {
            $Global:_efsDirTimer.Stop(); $Global:_efsDirTimer.Dispose()
            $Global:_btnEfsDirec.Enabled = $true
            $Global:_btnEfsDirec.Text    = "EFS SAMSUNG SIM 2"
        }
    })
    $Global:_efsDirTimer.Start()
})

# PERSIST MI ACCOUNT
$btnPersist.Add_Click({
    $fd = New-Object System.Windows.Forms.OpenFileDialog
    $fd.Filter = "Persist Image (*.img;*.bin)|*.img;*.bin|Todos|*.*"
    $fd.Title  = "Selecciona archivo Persist Xiaomi (persist.img / persist.bin)"
    if ($fd.ShowDialog() -ne "OK") { return }
    $Global:_persistPath = $fd.FileName
    $Global:_persistRoot = $script:SCRIPT_ROOT
    $fn = [System.IO.Path]::GetFileName($Global:_persistPath)
    $fs = (Get-Item $Global:_persistPath).Length
    GenLog "`r`n[*] ===== PERSIST MI ACCOUNT ====="
    GenLog "[*] Archivo : $fn  ($([math]::Round($fs/1KB,2)) KB)"
    GenLog "[~] Navegando ext4 (superblock->inode->fdsd->st->rn)..."
    $Global:_btnPersist = $btnPersist
    $Global:_btnPersist.Enabled = $false
    $Global:_btnPersist.Text    = "PROCESANDO..."
    $stamp   = Get-Date -Format "dd-MM-yyyy_HH-mm-ss"
    $backDir = [System.IO.Path]::Combine($Global:_persistRoot, "BACKUPS", "PERSIST_MI_ACCOUNT", $stamp)
    [PersistPatcher]::Run($Global:_persistPath, $backDir)
    $Global:_persistTimer = New-Object System.Windows.Forms.Timer
    $Global:_persistTimer.Interval = 400
    $Global:_persistTimer.Add_Tick({
        $msg = ""
        while ([PersistPatcher]::Q.TryDequeue([ref]$msg)) { GenLog $msg }
        if ([PersistPatcher]::Done) {
            $Global:_persistTimer.Stop(); $Global:_persistTimer.Dispose()
            $Global:_btnPersist.Enabled = $true
            $Global:_btnPersist.Text    = "PERSIST MI ACCOUNT"
        }
    })
    $Global:_persistTimer.Start()
})
# LEER IMEI
$btnsG3[2].Add_Click({
    GenLog "[*] LEER IMEI..."
    if (-not (Check-ADB)) {
        $hdet=Invoke-HeimdallAdv "detect"
        if ($hdet -imatch "Device detected") {
            $pit=Invoke-HeimdallAdv "print-pit"
            $pit -split "`n" | Where-Object { $_ -imatch "IMEI" } | ForEach-Object { GenLog "[+] $_" }
        } else { GenLog "[!] Sin ADB ni Download Mode"; return }
        return
    }
    $imeiRaw=(& adb shell "service call iphonesubinfo 1" 2>$null)
    if ($imeiRaw -match "'\s*(\d{5,})\s*'") { GenLog "[+] IMEI : $($Matches[1])" }
    else {
        $imei2=(& adb shell "dumpsys iphonesubinfo" 2>$null) | Select-String "Device ID" | Select-Object -First 1
        if ($imei2) { GenLog "[+] $imei2" } else { GenLog "[!] IMEI no disponible" }
    }
})
# Stubs MTK
$btnsG3[0].Add_Click({ GenLog "[>] BYPASS MTK : en desarrollo" })
$btnsG3[1].Add_Click({ GenLog "[>] ESCRIBIR IMEI : requiere EDL o herramienta MTK" })
$btnsG3[3].Add_Click({ GenLog "[>] DESBLOQUEAR BL : fastboot flashing unlock" })

#==========================================================================
# REPAIR NVDATA  (btnsG2[4])
# Repara la particion NVDATA de Mediatek usando ADB root
# Util para solucionar IMEI nulo, sin red o errores de baseband en MTK
#==========================================================================
$btnRepairNV.Add_Click({
    $btn = $btnRepairNV
    $btn.Enabled = $false; $btn.Text = "REPARANDO..."
    [System.Windows.Forms.Application]::DoEvents()
    try {
        GenLog ""
        GenLog "[*] =========================================="
        GenLog "[*]   REPAIR NVDATA  -  RNX TOOL PRO"
        GenLog "[*]   Reparar particion NVDATA (MTK)"
        GenLog "[*] =========================================="
        GenLog ""
        GenLog "[~] Verificando ADB y root..."

        if (-not (Check-ADB)) { GenLog "[!] No hay equipo ADB."; return }
        $rootChk = (& adb shell "su -c id" 2>$null) -join ""
        if ($rootChk -notmatch "uid=0") {
            GenLog "[!] ROOT no detectado. Esta operacion requiere root."
            return
        }
        GenLog "[+] Root: OK"

        # Detectar la particion nvdata
        $nvPart = ""
        foreach ($n in @("nvdata","NVDATA","userdata","nvcfg")) {
            $found = (& adb shell "su -c 'ls /dev/block/by-name/$n 2>/dev/null'" 2>$null) -join ""
            if ($found -imatch $n) { $nvPart = $n; break }
        }

        if (-not $nvPart) {
            # Busqueda alternativa por nombre parcial
            $parts = (& adb shell "su -c 'ls /dev/block/by-name/ 2>/dev/null'" 2>$null) -join " "
            $nvPart = ($parts -split "\s+" | Where-Object { $_ -imatch "^nv" } | Select-Object -First 1)
            if (-not $nvPart) {
                GenLog "[!] Particion NVDATA no encontrada."
                GenLog "[~] El dispositivo puede no ser MTK o no tener particion NVDATA."
                return
            }
        }

        GenLog "[+] Particion encontrada: /dev/block/by-name/$nvPart"
        GenLog "[~] Verificando integridad del sistema de archivos..."

        # Backup NVDATA antes de reparar
        $stamp   = Get-Date -Format "yyyy-MM-dd_HH-mm-ss"
        $bakDir  = [System.IO.Path]::Combine($script:SCRIPT_ROOT, "BACKUPS", "NVDATA", $stamp)
        New-Item $bakDir -ItemType Directory -Force | Out-Null
        $bakPath = Join-Path $bakDir "nvdata_backup.img"

        GenLog "[~] Creando backup de NVDATA..."
        & adb shell "su -c 'dd if=/dev/block/by-name/$nvPart of=/sdcard/nvdata_rnx.img bs=4096'" 2>$null | Out-Null
        & adb pull /sdcard/nvdata_rnx.img $bakPath 2>$null | Out-Null
        & adb shell "su -c 'rm -f /sdcard/nvdata_rnx.img'" 2>$null | Out-Null

        if (Test-Path $bakPath) {
            $sz = [math]::Round((Get-Item $bakPath).Length / 1MB, 2)
            GenLog "[+] Backup guardado: $bakPath ($sz MB)"
        } else {
            GenLog "[~] No se pudo crear backup - continuando de todas formas..."
        }

        GenLog ""
        GenLog "[~] Ejecutando reparacion NVDATA..."
        # Montar y reparar con fsck si es ext4, o limpiar flags si es FAT/RAW
        $fsckResult = (& adb shell "su -c 'fsck.ext4 -y /dev/block/by-name/$nvPart 2>&1'" 2>$null) -join "`n"
        if ($fsckResult) {
            foreach ($fl in ($fsckResult -split "`n")) { $fl = $fl.Trim(); if ($fl) { GenLog "    $fl" } }
        }

        # Limpiar archivos corruptos conocidos que bloquean el IMEI
        $cleanCmds = @(
            "rm -f /data/nvram/md/NVRAM/NVD_IMEI/BT_Addr",
            "rm -f /data/nvram/APCFG/APRDCL/*",
            "chmod 770 /data/nvram"
        )
        foreach ($cmd in $cleanCmds) {
            & adb shell "su -c '$cmd'" 2>$null | Out-Null
        }
        GenLog "[+] Limpieza de flags NVRAM completada"
        GenLog ""
        GenLog "[OK] REPAIR NVDATA completado."
        GenLog "[~] Reinicia el dispositivo para aplicar los cambios."
        GenLog "[~] Backup guardado en: $bakDir"

    } catch { GenLog "[!] Error inesperado: $_" }
    finally { $btn.Enabled = $true; $btn.Text = "REPAIR NVDATA" }
})

#==========================================================================
# FLASH PARTICION IMG  (btnsG2[5])
# Selector de archivo .img + nombre de particion -> flash via Fastboot o ADB
#==========================================================================
$btnFlashPart.Add_Click({
    $btn = $btnFlashPart
    $btn.Enabled = $false; $btn.Text = "EJECUTANDO..."
    [System.Windows.Forms.Application]::DoEvents()
    try {
        GenLog ""
        GenLog "[*] =========================================="
        GenLog "[*]   FLASH PARTICION IMG  -  RNX TOOL PRO"
        GenLog "[*] =========================================="
        GenLog ""

        # Seleccionar archivo .img
        $fd = New-Object System.Windows.Forms.OpenFileDialog
        $fd.Filter = "Imagen de particion (*.img;*.bin)|*.img;*.bin|Todos|*.*"
        $fd.Title  = "Selecciona imagen de particion (.img)"
        if ($fd.ShowDialog() -ne "OK") { GenLog "[~] Cancelado."; return }
        $imgPath = $fd.FileName
        $imgName = [System.IO.Path]::GetFileName($imgPath)
        $imgSz   = [math]::Round((Get-Item $imgPath).Length / 1MB, 2)
        GenLog "[+] Archivo  : $imgName  ($imgSz MB)"

        # Ingresar nombre de particion
        Add-Type -AssemblyName Microsoft.VisualBasic
        $partName = [Microsoft.VisualBasic.Interaction]::InputBox(
            "Nombre exacto de la particion a flashear:`n(ej: system, vendor, product, boot, recovery, modem, efs, nvdata...)",
            "FLASH PARTICION IMG",
            [System.IO.Path]::GetFileNameWithoutExtension($imgPath)
        )
        if (-not $partName -or -not $partName.Trim()) { GenLog "[~] Cancelado."; return }
        $partName = $partName.Trim()
        GenLog "[+] Particion: $partName"
        GenLog ""

        # Detectar modo: Fastboot tiene prioridad
        $fbExe = Get-FastbootExe
        $fbDev = if ($fbExe) { (& $fbExe devices 2>$null) -join "" } else { "" }
        $adbDev = (& adb devices 2>$null) -join ""

        if ($fbDev -imatch "\tfastboot") {
            GenLog "[+] Modo Fastboot - flasheando $partName ..."
            $ec = Invoke-FastbootLive "flash $partName `"$imgPath`""
            if ($ec -eq 0) {
                GenLog ""
                GenLog "[OK] Particion '$partName' flasheada correctamente."
            } else { GenLog "[!] Flash termino con codigo: $ec" }

        } elseif ($adbDev -imatch "`tdevice") {
            GenLog "[+] Modo ADB - verificando root para dd-flash..."
            $rootCheck = (& adb shell "su -c id" 2>$null) -join ""
            if ($rootCheck -notmatch "uid=0") {
                GenLog "[!] ROOT requerido para flashear via ADB."
                GenLog "[~] Reinicia en fastboot (adb reboot bootloader) y vuelve a intentar."
                return
            }
            # Subir imagen y flashear con dd
            $remotePath = "/data/local/tmp/rnx_part.img"
            GenLog "[~] Copiando imagen al dispositivo..."
            & adb push "$imgPath" $remotePath 2>$null | Out-Null
            GenLog "[~] Buscando particion en /dev/block/by-name/$partName ..."
            $partDev = (& adb shell "su -c 'readlink -f /dev/block/by-name/$partName 2>/dev/null'" 2>$null) -join ""
            $partDev = $partDev.Trim()
            if (-not $partDev) { $partDev = "/dev/block/by-name/$partName" }
            GenLog "[+] Dispositivo de bloque: $partDev"
            GenLog "[~] Ejecutando dd (puede tardar segun tamano)..."
            $ddOut = (& adb shell "su -c 'dd if=$remotePath of=$partDev bs=4096 conv=fsync 2>&1'" 2>$null) -join "`n"
            foreach ($dl in ($ddOut -split "`n")) { $dl=$dl.Trim(); if ($dl) { GenLog "    $dl" } }
            & adb shell "su -c 'rm -f $remotePath'" 2>$null | Out-Null
            if ($ddOut -imatch "records out|bytes") {
                GenLog ""
                GenLog "[OK] Particion '$partName' flasheada correctamente via dd."
            } else { GenLog "[~] Verifica el log - no se confirmo escritura completa." }

        } else {
            GenLog "[!] No se detecta dispositivo ADB ni Fastboot."
            GenLog "    Conecta el equipo y reintenta."
        }

    } catch { GenLog "[!] Error inesperado: $_" }
    finally { $btn.Enabled = $true; $btn.Text = "FLASH PARTICION IMG" }
})

#==========================================================================
# WINUSB DRIVER BUTTON HANDLER
#==========================================================================
$btnWinUSB.Add_Click({
    $btnWinUSB.Enabled = $false
    $btnWinUSB.Text    = "INSTALANDO..."
    [System.Windows.Forms.Application]::DoEvents()

    $Global:logOdin.Clear()
    $cpuNow = Get-SamsungCPUInfo

    if ($cpuNow.MODE -ne "DOWNLOAD_MODE") {
        OdinLog "[!] No hay dispositivo en Download Mode"
        OdinLog "[~] Conecta el equipo en Download Mode primero"
        OdinLog "    Vol- + Power  o  adb reboot download"
        $btnWinUSB.Enabled = $true
        $btnWinUSB.Text    = "INSTALAR DRIVER WINUSB"
        return
    }

    $vid    = $cpuNow.VID
    $usbpid = $cpuNow.USBPID
    $name   = $cpuNow.USB_NAME

    $ok = Install-WinUSBDriver -vid $vid -usbpid $usbpid -friendlyName $name

    if ($ok) {
        $btnWinUSB.ForeColor = [System.Drawing.Color]::Lime
        $btnWinUSB.Text      = "DRIVER OK - RECONECTA"
        $Global:lblStatus.Text = "  RNX TOOL PRO v2.3  |  WinUSB instalado  |  Reconecta el equipo"
    } else {
        $btnWinUSB.ForeColor = [System.Drawing.Color]::Red
        $btnWinUSB.Text      = "ERROR - VER LOG"
    }
    $btnWinUSB.Enabled = $true
})

