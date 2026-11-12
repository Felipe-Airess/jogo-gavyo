param([Parameter(Mandatory=$true)][string]$GodotExe)
$ErrorActionPreference='Stop'
$taskRepo=Split-Path -Parent $PSScriptRoot
$taskProject=Join-Path $taskRepo 'godot-3d'
$taskConfig=Join-Path $taskProject 'project.godot'
$taskOriginal=[IO.File]::ReadAllBytes($taskConfig)
$taskLogs=Join-Path $taskRepo 'work\luz-assada-bake'
New-Item -ItemType Directory -Force -Path $taskLogs | Out-Null
function Invoke-HiddenGodot([string[]]$EngineArgs,[string]$LogName){
 $taskFullArgs=@('--path',('"'+$taskProject+'"'))+$EngineArgs
 $taskProcess=Start-Process -FilePath $GodotExe -ArgumentList $taskFullArgs -WindowStyle Hidden -RedirectStandardOutput (Join-Path $taskLogs ($LogName+'.log')) -RedirectStandardError (Join-Path $taskLogs ($LogName+'.errors.txt')) -PassThru
 $taskProcess.WaitForExit()
 if($taskProcess.ExitCode -ne 0){throw ('Godot falhou em '+$LogName+'; veja '+$taskLogs)}
}
$taskOriginalAppData=$env:APPDATA
$env:APPDATA=Join-Path $taskLogs 'perfil-godot'
try{
 Invoke-HiddenGodot @('--headless','--editor','--import','--quit') 'importar'
 Invoke-HiddenGodot @('--headless','--script','res://tools/luz_assada/exportar_trecho.gd','--','--luz-assada-antes','--qa-inspect') 'exportar'
 Invoke-HiddenGodot @('--headless','--script','res://tools/luz_assada/ativar_baker.gd') 'ativar-editor'
 Invoke-HiddenGodot @('--editor','--rendering-method','mobile','--position','-12000,-12000','--','--luz-assada-bake') 'bake'
 $taskStatus=Get-Content -LiteralPath (Join-Path $taskProject 'capitulo1\assets\luz_assada\resultado-bake.json') -Raw | ConvertFrom-Json
 if(-not $taskStatus.ok){throw 'O bake nativo nao gerou os dois setores.'}
 Write-Output 'Lightmaps gerados. O renderer final continua Compatibility.'
} finally {
 [IO.File]::WriteAllBytes($taskConfig,$taskOriginal)
 $env:APPDATA=$taskOriginalAppData
}
