$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
function Check { if ($LASTEXITCODE -ne 0) { throw "Falha no comando anterior" } }

if (-not (Test-Path .env)) { Copy-Item .env.example .env; Write-Host "Edite o .env e rode de novo."; exit }
. .\env.ps1

if (-not (Test-Path .git)) { git init; Check }
if (-not (Test-Path Poe2Companion.sln) -and -not (Test-Path Poe2Companion.slnx)) {
  dotnet new sln -n Poe2Companion; Check
  Get-ChildItem src, tests -Recurse -Filter *.csproj | ForEach-Object { dotnet sln add $_.FullName; Check }
}
dotnet build; Check
dotnet test --no-build; Check

docker compose up -d --wait; Check

if (-not (Test-Path src\Poe2Companion.Infrastructure\Migrations)) {
  if (-not (Test-Path .config\dotnet-tools.json) -and -not (Test-Path dotnet-tools.json)) { dotnet new tool-manifest; Check }
  dotnet tool install dotnet-ef --version 10.0.0; Check
  dotnet ef migrations add InitialCreate --project src\Poe2Companion.Infrastructure --startup-project src\Poe2Companion.Api; Check
}

Set-Location app
if (-not (Test-Path windows)) {
  flutter create --platforms=windows --project-name poe2_companion .; Check
  Remove-Item test\widget_test.dart -ErrorAction SilentlyContinue
}
flutter pub get; Check
flutter analyze; Check
Set-Location ..
Write-Host "Pronto. Veja o README."
