$p = Join-Path $PSScriptRoot "app\pubspec.yaml"
$text = Get-Content $p -Raw
if ($text -notmatch 'assets/splash\.webp') {
  $text = $text -replace '(?m)^([ \t]*)uses-material-design:[ \t]*true', "`$0`n`$1assets:`n`$1  - assets/splash.webp"
  Set-Content $p $text -NoNewline
}
if ((Get-Content $p -Raw) -match 'assets/splash\.webp') { Write-Host "Splash configurada." }
else { Write-Host "Nao foi possivel editar o pubspec.yaml." }
