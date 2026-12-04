#Requires -Version 5.1
[CmdletBinding()]
param(
# Branch to download (defaults to master)
    [Parameter(Position = 0)]
    [string]$Branch = 'master',

    [switch]$Install,   # skip the prompt: delete DEST and extract fresh
    [switch]$Update     # skip the prompt: overwrite everything except PRESERVE items
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

if ($Install -and $Update) {
    throw "Use either -Install or -Update, not both."
}

$Owner = 'lm-commons'
$Repo  = 'documentation-theme'
$Src   = 'theme'
$Dest  = 'docs'

# Files and folders inside DEST that "update" mode never touches
$Preserve = @('docs', 'projectConfig.js', 'blog', 'introduction.md')

$DestPath = [System.IO.Path]::GetFullPath([System.IO.Path]::Combine($PWD.Path, $Dest))

$destHasContent = (Test-Path -LiteralPath $DestPath -PathType Container) -and
        [bool](Get-ChildItem -LiteralPath $DestPath -Force | Select-Object -First 1)

$mode = if ($Install) { 'install' } elseif ($Update) { 'update' } else { '' }

if ($destHasContent -and -not $mode) {
    $kept    = ($Preserve | ForEach-Object { "$Dest\$_" }) -join ', '
    $choices = @(
        [System.Management.Automation.Host.ChoiceDescription]::new('&Install', 'Delete the folder and extract a fresh copy'),
        [System.Management.Automation.Host.ChoiceDescription]::new('&Update',  "Overwrite everything except: $kept"),
        [System.Management.Automation.Host.ChoiceDescription]::new('&Cancel',  'Do nothing')
    )
    $answer = $Host.UI.PromptForChoice("'$DestPath' already exists.", 'What would you like to do?', $choices, 2)
    switch ($answer) {
        0 { $mode = 'install' }
        1 { $mode = 'update' }
        default {
            Write-Host "Aborted. '$DestPath' was left untouched."
            exit 1
        }
    }
}

# Nothing to overwrite: just a fresh install
if (-not $mode) { $mode = 'install' }

$Top     = "$Repo-$($Branch -replace '/', '-')"
$Url     = "https://github.com/$Owner/$Repo/archive/refs/heads/$Branch.tar.gz"
$TmpFile = Join-Path ([System.IO.Path]::GetTempPath()) "$Repo-$([guid]::NewGuid()).tar.gz"
$Stage   = Join-Path ([System.IO.Path]::GetTempPath()) "$Repo-$([guid]::NewGuid())"

try {
    New-Item -ItemType Directory -Path $Stage -Force | Out-Null

    Invoke-WebRequest -Uri $Url -OutFile $TmpFile -UseBasicParsing

    # Extract only the SRC subfolder into the staging folder
    tar.exe -xzf $TmpFile --strip-components=2 -C $Stage "$Top/$Src"
    if ($LASTEXITCODE -ne 0) {
        throw "tar failed with exit code $LASTEXITCODE (does '$Src/' exist on branch '$Branch'?)"
    }

    if ($mode -eq 'install') {
        if (Test-Path -LiteralPath $DestPath) {
            Remove-Item -LiteralPath $DestPath -Recurse -Force
        }
    }
    else {
        # Drop the protected items from the staged copy so they can't overwrite yours
        foreach ($p in $Preserve) {
            $staged = Join-Path $Stage $p
            if (Test-Path -LiteralPath $staged) {
                Remove-Item -LiteralPath $staged -Recurse -Force
            }
        }
    }

    New-Item -ItemType Directory -Path $DestPath -Force | Out-Null

    # Copy everything (including hidden files) into DEST, overwriting existing files
    Get-ChildItem -LiteralPath $Stage -Force |
            Copy-Item -Destination $DestPath -Recurse -Force
}
finally {
    if (Test-Path -LiteralPath $TmpFile) { Remove-Item -LiteralPath $TmpFile -Force }
    if (Test-Path -LiteralPath $Stage)   { Remove-Item -LiteralPath $Stage -Recurse -Force }
}

Write-Host "Done ($mode): $Owner/$Repo@${Branch}:$Src/ -> $DestPath"