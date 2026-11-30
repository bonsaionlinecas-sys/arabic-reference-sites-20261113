param([Parameter(Mandatory)][string]$PackageUri)
$ErrorActionPreference='Stop'
$ProgressPreference='SilentlyContinue'
$root = 'C:\home\site\wwwroot'
if ($env:WEBSITE_SITE_NAME -ne 'alashum-alsueudia') {throw 'Unexpected App Service'}
if (-not (Test-Path -LiteralPath $root -PathType Container)) {throw 'Application directory not found'}
$spec = '{"old": {"index.html": "03758341261B621229265B710C72E2B1710219F1EABFFC65297835A54CD03CB0", "en/index.html": "A794999E2D3C19693FF8A86E9641A9AD0D46C3231223D7F79125356898DA9A13"}, "next": {"index.html": "55B84C011C51C116E512D23BB274FF9A06433FEB489E70228D5EF9F079E244EC", "en/index.html": "FEA0784FCDD97D575D19BFB390C2DC330ADB12489B2A933015BD796B0FDDE17D"}}' | ConvertFrom-Json
$download = Join-Path ([IO.Path]::GetTempPath()) ('backlink-' + [guid]::NewGuid().ToString('N'))
$zip = $download + '.zip'
function FileSha([string]$name) {
  if (Test-Path -LiteralPath $name -PathType Leaf) { return (Get-FileHash -Algorithm SHA256 -LiteralPath $name).Hash }
  return $null
}
function CheckDestination([string]$key) {
  $prior=$spec.old.PSObject.Properties[$key]
  $after=$spec.next.PSObject.Properties[$key]
  $file=Join-Path $root $key
  $hash=FileSha $file
  if ($after -and $hash -eq $after.Value) {return}
  if ($prior -and $hash -eq $prior.Value) {return}
  if (-not $prior -and -not (Test-Path -LiteralPath $file)) {return}
  throw ('Unexpected current file: '+$key)
}
foreach ($item in $spec.old.PSObject.Properties) {CheckDestination $item.Name}
foreach ($item in $spec.next.PSObject.Properties) {CheckDestination $item.Name}
Invoke-WebRequest -UseBasicParsing -Uri $PackageUri -OutFile $zip
if ((FileSha $zip) -ne '96F712B17B32D1D4806B416E4EB8DF327490B1F93E4E61F53953CC35626A02EA') {throw 'Archive checksum mismatch'}
Expand-Archive -LiteralPath $zip -DestinationPath $download
foreach ($item in $spec.next.PSObject.Properties) {
  if ((FileSha (Join-Path $download $item.Name)) -ne $item.Value) {throw ('Invalid package file: '+$item.Name)}
}
$order = @('en/index.html','index.html')
if ($order.Count -ne @($spec.next.PSObject.Properties).Count) {throw 'Unexpected package contents'}
foreach ($key in $order) {
  $expected=$spec.next.PSObject.Properties[$key].Value
  $final=Join-Path $root $key
  CheckDestination $key
  if ((FileSha $final) -eq $expected) {continue}
  [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($final))
  $staging=$final+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
  [IO.File]::Copy((Join-Path $download $key),$staging)
  if (Test-Path -LiteralPath $final -PathType Leaf) {
    [IO.File]::Replace($staging,$final,[System.Management.Automation.Language.NullString]::Value)
  } else {
    [IO.File]::Move($staging,$final)
  }
  if ((FileSha $final) -ne $expected) {throw ('Published checksum mismatch: '+$key)}
}
foreach ($item in $spec.old.PSObject.Properties) {CheckDestination $item.Name}
Write-Output 'PUBLISHED: alashum-alsueudia Arabic and English contextual citations (2 pages)'
