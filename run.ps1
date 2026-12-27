param([ValidateSet("api","worker","app")][string]$target = "api")
Set-Location $PSScriptRoot
. .\env.ps1
switch ($target) {
  "api"    { dotnet run --project src\Poe2Companion.Api --urls http://localhost:5080 }
  "worker" { dotnet run --project src\Poe2Companion.Worker }
  "app"    { Set-Location app; flutter run -d windows }
}
