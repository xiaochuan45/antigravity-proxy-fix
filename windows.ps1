param(
    [Parameter(Mandatory)]
    [ValidateSet('install', 'status', 'uninstall')]
    [string] $Action,
    [string] $Proxy
)

$ErrorActionPreference = 'Stop'
$marker = 'rem Managed by antigravity-proxy-fix'
$launcherDir = Join-Path $env:LOCALAPPDATA 'antigravity-proxy-fix'
$launcher = Join-Path $launcherDir 'launch-antigravity.cmd'
$appDir = Join-Path $env:LOCALAPPDATA 'Programs\antigravity'
$app = Join-Path $appDir 'Antigravity.exe'
$shell = New-Object -ComObject WScript.Shell
$locations = @('DesktopDirectory', 'Programs')

function Get-LocalHttpProxy([string] $Address) {
    if ($Address -notmatch '^(?:http://)?(127\.0\.0\.1|localhost|\[::1\]):([0-9]{1,5})$') {
        return
    }
    $hostName = $Matches[1].ToLowerInvariant()
    $port = [int] $Matches[2]
    if ($port -ge 1 -and $port -le 65535) {
        return "http://$($hostName):$port"
    }
}

function Get-WindowsHttpProxy {
    $settings = Get-ItemProperty -LiteralPath 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings'
    if ($settings.ProxyEnable -ne 1) { return }
    $entries = ([string] $settings.ProxyServer) -split ';'
    foreach ($prefix in @('https=', 'http=', '')) {
        foreach ($entry in $entries) {
            if ($prefix -and -not $entry.Trim().StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) {
                continue
            }
            $address = Get-LocalHttpProxy $entry.Trim().Substring($prefix.Length)
            if ($address) { return $address }
        }
    }
}

$shortcuts = foreach ($location in $locations) {
    $directory = [Environment]::GetFolderPath($location)
    if (-not $directory) { throw "Cannot locate the Windows folder $location." }
    $path = Join-Path $directory 'Antigravity (Proxy).lnk'
    $existing = Test-Path -LiteralPath $path
    $managed = $existing -and ($shell.CreateShortcut($path).TargetPath -eq $launcher)
    [pscustomobject] @{ Path = $path; Exists = $existing; Managed = $managed }
}

$launcherExists = Test-Path -LiteralPath $launcher
$launcherManaged = $launcherExists -and ((Get-Content -LiteralPath $launcher -TotalCount 2)[-1] -ceq $marker)

switch ($Action) {
    'status' {
        if ($launcherManaged) {
            $proxyLine = Get-Content -LiteralPath $launcher -TotalCount 4 | Where-Object { $_ -like 'set "HTTP_PROXY=*' }
            if ($proxyLine -match '^set "HTTP_PROXY=(http://[^"]+)"$') {
                Write-Output "Launcher proxy: $($Matches[1])"
            }
        } else {
            Write-Output 'Package launcher is not installed.'
        }
        foreach ($shortcut in $shortcuts) {
            $state = 'missing'
            if ($shortcut.Managed) { $state = 'configured' }
            elseif ($shortcut.Exists) { $state = 'unmanaged' }
            Write-Output "$($shortcut.Path) [$state]"
        }
    }
    'install' {
        if (-not (Test-Path -LiteralPath $app -PathType Leaf)) {
            throw "Antigravity was not found at $app."
        }
        $proxyUrl = if ($PSBoundParameters.ContainsKey('Proxy')) { Get-LocalHttpProxy $Proxy } else { Get-WindowsHttpProxy }
        if (-not $proxyUrl) {
            throw 'Provide an HTTP loopback proxy, for example --proxy http://127.0.0.1:10808.'
        }
        if ($launcherExists -and -not $launcherManaged) { throw "Refusing to overwrite $launcher." }
        foreach ($shortcut in $shortcuts) {
            if ($shortcut.Exists -and -not $shortcut.Managed) { throw "Refusing to overwrite $($shortcut.Path)." }
        }

        [IO.Directory]::CreateDirectory($launcherDir) | Out-Null
        $launcherLines = @(
            '@echo off'
            $marker
            'setlocal'
            ('set "HTTP_PROXY={0}"' -f $proxyUrl)
            'set "HTTPS_PROXY=%HTTP_PROXY%"'
            'set "NO_PROXY=localhost,127.0.0.1,::1"'
            'set "ANTIGRAVITY_APP_DIR=%LOCALAPPDATA%\Programs\antigravity"'
            'start "" /d "%ANTIGRAVITY_APP_DIR%" "%ANTIGRAVITY_APP_DIR%\Antigravity.exe"'
        )
        $newLine = [Environment]::NewLine
        if (-not $launcherManaged -or ((Get-Content -LiteralPath $launcher) -join $newLine) -cne ($launcherLines -join $newLine)) {
            [IO.File]::WriteAllLines($launcher, [string[]] $launcherLines, [Text.Encoding]::ASCII)
        }

        foreach ($shortcut in $shortcuts) {
            if ($shortcut.Managed) { continue }
            $link = $shell.CreateShortcut($shortcut.Path)
            $link.TargetPath = $launcher
            $link.WorkingDirectory = $appDir
            $link.IconLocation = "$app,0"
            $link.WindowStyle = 7
            $link.Description = 'Launch Antigravity with the configured loopback HTTP proxy'
            $link.Save()
        }
        Write-Output "Use Antigravity (Proxy) on the desktop or in Start. Proxy: $proxyUrl"
    }
    'uninstall' {
        foreach ($shortcut in $shortcuts) {
            if ($shortcut.Managed) { Remove-Item -LiteralPath $shortcut.Path }
        }
        if ($launcherManaged) { Remove-Item -LiteralPath $launcher }
        if ((Test-Path -LiteralPath $launcherDir -PathType Container) -and
            -not (Get-ChildItem -LiteralPath $launcherDir -Force | Select-Object -First 1)) {
            Remove-Item -LiteralPath $launcherDir
        }
        Write-Output 'Removed the shortcuts and launcher managed by this package.'
    }
}
