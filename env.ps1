Get-Content "$PSScriptRoot\.env" | Where-Object { $_ -match '^\s*[^#].*=' } | ForEach-Object {
  $k, $v = $_ -split '=', 2
  Set-Item "env:$($k.Trim())" $v.Trim()
}
$env:ConnectionStrings__Default = "Host=127.0.0.1;Port=5433;Database=poe2;Username=poe2;Password=$env:POSTGRES_PASSWORD"
$env:PoeNinja__UserAgent = $env:POE_USER_AGENT
