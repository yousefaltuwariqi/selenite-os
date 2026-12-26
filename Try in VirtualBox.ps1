# Creates (or reuses) a VirtualBox machine called "Selenite" and starts it from the ISO.
# Your other machines are not touched. Run:  powershell -ExecutionPolicy Bypass -File "Try in VirtualBox.ps1"
param([string]$Iso = (Get-ChildItem (Join-Path $PSScriptRoot '*.iso') | Sort-Object LastWriteTime | Select-Object -Last 1 -ExpandProperty FullName), [switch]$NoStart)
$vb = Join-Path $env:ProgramFiles 'Oracle\VirtualBox\VBoxManage.exe'
if (-not (Test-Path $vb)) { Write-Error 'VirtualBox is not installed.'; exit 1 }
if (-not $Iso) { Write-Error 'No ISO found next to this script.'; exit 1 }
$name = 'Selenite'
if (-not ((& $vb list vms) -match "^`"$name`" ")) {
    $base = ((& $vb list systemproperties) -match '^Default machine folder:') -replace '^Default machine folder:\s+', ''
    # up to 8 GB of memory, but never more than about half of what is free right now
    $free = (Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1KB
    $mem = [int][math]::Min(8192, [math]::Max(4096, $free * 0.55))
    $cpu = [int][math]::Min(6, [math]::Max(2, [Environment]::ProcessorCount / 2))
    & $vb createvm --name $name --ostype ArchLinux_64 --register | Out-Null
    & $vb modifyvm $name --memory $mem --cpus $cpu --firmware efi --chipset ich9 --graphicscontroller vmsvga --vram 128 --accelerate3d on --mouse usbtablet --usb-xhci on --nic1 nat --audio-enabled on --audio-out on --clipboard-mode bidirectional --rtc-use-utc on --nested-paging on
    & $vb storagectl $name --name SATA --add sata --controller IntelAhci --portcount 2 --bootable on
    $disk = Join-Path $base "$name\$name.vdi"
    & $vb createmedium disk --filename $disk --size 61440 --format VDI | Out-Null
    & $vb storageattach $name --storagectl SATA --port 0 --device 0 --type hdd --medium $disk --nonrotational on --discard on
}
& $vb storageattach $name --storagectl SATA --port 1 --device 0 --type dvddrive --medium $Iso
if (-not $NoStart) { & $vb startvm $name }
