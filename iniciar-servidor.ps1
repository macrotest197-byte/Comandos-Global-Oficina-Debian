$ErrorActionPreference = 'Stop'
$node = Get-Command node -ErrorAction SilentlyContinue
if (-not $node) { throw 'Node.js 18 o superior debe estar instalado y disponible en PATH.' }
Set-Location $PSScriptRoot
& $node.Source .\servidor\server.mjs
