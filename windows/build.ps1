# Builds the Windows app in dist\app and its installer in dist. Needs Blood 0.0.30, LLVM 18 or newer,
# the Visual Studio Build Tools and Inno Setup 6.
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot)
function Run($file) { & $file @args; if ($LASTEXITCODE) { throw "$file failed: $LASTEXITCODE" } }

Remove-Item -Recurse -Force dist\app -ErrorAction Ignore
New-Item -ItemType Directory -Force dist\app | Out-Null
Run blood build -o dist\app\vault_viewer.exe
# The compiler every Windows has.
Run "$env:SystemRoot\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /codepage:65001 /target:winexe /platform:anycpu `
    /out:dist\app\helper.exe /r:System.Drawing.dll /r:System.Windows.Forms.dll windows\helper.cs
Copy-Item -Recurse resources dist\app\Resources
Run "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe" /Qp windows\installer.iss
