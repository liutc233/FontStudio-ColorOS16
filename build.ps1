$ErrorActionPreference = 'Stop'

$projectRoot = Join-Path $PSScriptRoot 'GoogleSansFlex-ColorOS16'
$sourceFont = Join-Path $PSScriptRoot 'Google Sans Flex.ttf'
$sourceChineseDir = Join-Path $PSScriptRoot 'ttf'
$moduleFontDir = Join-Path $projectRoot 'common'
$moduleFont = Join-Path $moduleFontDir 'GoogleSansFlex.ttf'
$outputZip = Join-Path $PSScriptRoot 'FontStudio-GoogleSans-PingFangSC-ColorOS16-v3.1.0.zip'

if (-not (Test-Path -LiteralPath $sourceFont)) {
    throw "Font not found: $sourceFont"
}
New-Item -ItemType Directory -Force -Path $moduleFontDir | Out-Null
Copy-Item -LiteralPath $sourceFont -Destination $moduleFont -Force

$chineseFonts = @(
    'PingFangSC-Thin.ttf',
    'PingFangSC-Ultralight.ttf',
    'PingFangSC-Light.ttf',
    'PingFangSC-Regular.ttf',
    'PingFangSC-Medium.ttf',
    'PingFangSC-Semibold.ttf'
)
foreach ($fontName in $chineseFonts) {
    $source = Join-Path $sourceChineseDir $fontName
    if (-not (Test-Path -LiteralPath $source)) {
        throw "Chinese font not found: $source"
    }
    Copy-Item -LiteralPath $source -Destination (Join-Path $moduleFontDir $fontName) -Force
}

$googleStaticFonts = 100, 200, 300, 400, 500, 600, 700, 800, 900 |
    ForEach-Object { "GoogleSansFlex-W$_.ttf" }
foreach ($fontName in $googleStaticFonts) {
    $generated = Join-Path $moduleFontDir $fontName
    if (-not (Test-Path -LiteralPath $generated)) {
        throw "Static Google Sans asset not found: $generated. Run tools/build_google_static.py first."
    }
}

# Android scripts and configuration files require Unix LF endings.
$textExtensions = @('.sh', '.prop', '.awk', '.xml', '.md', '.html', '.css', '.js')
foreach ($path in Get-ChildItem -LiteralPath $projectRoot -Recurse -File |
    Where-Object { $textExtensions -contains $_.Extension.ToLowerInvariant() } |
    Select-Object -ExpandProperty FullName) {
    $text = [System.IO.File]::ReadAllText($path)
    $text = $text -replace "`r`n", "`n"
    [System.IO.File]::WriteAllText(
        $path,
        $text,
        [System.Text.UTF8Encoding]::new($false)
    )
}

if (Test-Path -LiteralPath $outputZip) {
    Remove-Item -LiteralPath $outputZip -Force
}

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zipStream = [System.IO.File]::Open(
    $outputZip,
    [System.IO.FileMode]::CreateNew,
    [System.IO.FileAccess]::ReadWrite,
    [System.IO.FileShare]::None
)
try {
    $archive = [System.IO.Compression.ZipArchive]::new(
        $zipStream,
        [System.IO.Compression.ZipArchiveMode]::Create,
        $false
    )
    try {
        foreach ($file in Get-ChildItem -LiteralPath $projectRoot -Recurse -File) {
            $entryName = $file.FullName.Substring($projectRoot.Length).TrimStart('\')
            $entryName = $entryName.Replace('\', '/')
            $entry = $archive.CreateEntry(
                $entryName,
                [System.IO.Compression.CompressionLevel]::Optimal
            )
            $inputStream = $file.OpenRead()
            $outputStream = $entry.Open()
            try {
                $inputStream.CopyTo($outputStream)
            }
            finally {
                $outputStream.Dispose()
                $inputStream.Dispose()
            }
        }
    }
    finally {
        $archive.Dispose()
    }
}
finally {
    $zipStream.Dispose()
}

$hash = Get-FileHash -Algorithm SHA256 -LiteralPath $outputZip
Write-Host "Built: $outputZip"
Write-Host "SHA256: $($hash.Hash)"
