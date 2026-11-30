param([Parameter(Mandatory)][string]$PackageUri)
$ErrorActionPreference='Stop'
$ProgressPreference='SilentlyContinue'
$root = 'C:\home\site\wwwroot'
if ($env:WEBSITE_SITE_NAME -ne 'altaqs') {throw 'Unexpected App Service'}
if (-not (Test-Path -LiteralPath $root -PathType Container)) {throw 'Application directory not found'}
$spec = '{"old": {"index.html": "5A18D0A155904497BFE2B0CBAAA0C7FB9C47034D8280365892ACB114EDB14DA3", "en/index.html": "69BE52CED12C629F1124C6EC9259D8BE00AFDFCBEFEC607DD9A63A8C2522F776"}, "next": {"index.html": "CA1C9947E04DDEDB3AD48A2156A7382318B3C6F4867F228925F1247642F4801A", "en/index.html": "C448721988137BF2FA197251C0B356F82D6D1D8D2B3D6AAEF2370302534BCA90"}}' | ConvertFrom-Json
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
if ((FileSha $zip) -ne '51006BACF39F3A67E709DE7090BDC595C6C46562BEFD384256A2E8441996B2E0') {throw 'Archive checksum mismatch'}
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
Write-Output 'PUBLISHED: altaqs Arabic and English contextual citations (2 pages)'
