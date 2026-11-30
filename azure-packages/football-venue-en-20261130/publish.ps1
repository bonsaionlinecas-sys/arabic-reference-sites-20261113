param([Parameter(Mandatory)][string]$PackageUri)
$ErrorActionPreference='Stop'
$ProgressPreference='SilentlyContinue'
$root = 'C:\home\site\wwwroot'
if ($env:WEBSITE_SITE_NAME -ne 'aldawriu-alsueudiu') {throw 'Unexpected App Service'}
if (-not (Test-Path -LiteralPath $root -PathType Container)) {throw 'Application directory not found'}
$spec = '{"old":{"404.html":"B807A04262F1DAB1200A47ACD831B30F88DEE1026C3D7B5FE0063BA19D4E4894","googlea26e808d82b5f9a2.html":"13257ED92CAB8BE1229301D50218F739795C324DC5B5BF0CA06621BC2BE9E38C","googleac5d299996c9c175.html":"A4324AA2758A2FD3B5D81BE28ACA00838BDD058EF7560FF644C1A806117BF5CC","index.html":"9B03253F3FCAF8FC0DE5E3A6BEC42750FC4EB3C708F40E9560F02577F4DF5BDF","robots.txt":"D7CCF1639483435877399784206CCAEC3B059284158EB48F6FD7330639523316","sitemap.xml":"A10CE7B6C6CCD21BF7C472E5479A8FC961FACAA9B82D211331885D61911A077E","web.config":"265D5A6ED259E9FA5646BE6DF4EDD63E31F699D1E2ECBB6B65279D313E0328B1","assets/app.mjs":"75A12F0B49ACA4073C35E0E78E3F46EE91308AE071A13AD122F07A6124CD9156","assets/hero.svg":"3D5DF35631B469EA81C3D027B488EB8298B2E62DC68F42F5162CC9E52A44168A","assets/icon.svg":"396FC8A45304A7731973E696B62B814690FB223CBAD28B3D651008C8B8D97B29","assets/model.mjs":"182E13860ABEEA832863B2A337ADF2F6C556CEAEDD2685D3C2A025E462AFE058","assets/OFL-ReadexPro.txt":"B41267A3903A45955F77B44596E080480C577FB7221DF59672D0BC8CD8CD4B6F","assets/readex-pro.ttf":"268BBA7E1E8F3B14D798B3FB0E40EBAA3FC39308C9AC0020E2FAF6DF181CC30E","assets/social.svg":"09E836E2B75FF4ADBC50DEF7A691BEF4BE7EA589F1B6E49702EA9278DD1D1860","assets/style.css":"99077994CEB47A23ABACDB62BEDFC8BE8D506D3C9FA92B11276AA1BC93E42F5D"},"next":{"index.html":"323CFB03B444EA9F477E1535B79EA5F9AEA6956B7F33039C1613BA84726281A0","sitemap.xml":"B1478AB02A4FD0446104A77AC090AE7A3CB48FED9B5A7728FCB17C1D695EC8E3","web.config":"530BD4725FDBBA196497D050608CBC1036C2415C6FEB77DEBB816235FCB2E094","en/index.html":"63C0B69A0D6926E4984D4B8B8A6EA29F5C6D26A972C917719E3966403A1CCEF1","en/venue.css":"8AE5E12B6EC15EECBABCB3EA6928C4D56CF07BCE95168EB1258E991D6D5BD8A6","en/venue.js":"4AC00AF75260D503281B1824592A9BA9E6143EEE35D0BAB946D6B2BFEDECAC84","en/fixture-card/index.html":"DF9A2D42AB8CB870BA2F40ECB3094BA5C586AFA52C5020B371E75F6C65D8CBE9","en/interpret-venue-gap/index.html":"7A3FD6C7C34C005E8DBEB673E2B864EFA880E0D756A9F7C1981BDC637A2DAF2A","en/unequal-samples/index.html":"4121D4AE7BFA488E76D36E5F972CCCFBE8816CA016B6881AC19F0F8A57625D2E"}}' | ConvertFrom-Json
$download = Join-Path ([IO.Path]::GetTempPath()) ('venue-' + [guid]::NewGuid().ToString('N'))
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
if ((FileSha $zip) -ne 'B4C1C4333B2A3F0923291295B99325605D91A5FF53BAB9F6FD7763C101CD7FF5') {throw 'Archive checksum mismatch'}
Expand-Archive -LiteralPath $zip -DestinationPath $download
foreach ($item in $spec.next.PSObject.Properties) {
  if ((FileSha (Join-Path $download $item.Name)) -ne $item.Value) {throw ('Invalid package file: '+$item.Name)}
}
$order = @('en/venue.css','en/venue.js','en/fixture-card/index.html','en/unequal-samples/index.html','en/interpret-venue-gap/index.html','en/index.html','sitemap.xml','index.html','web.config')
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
Write-Output 'PUBLISHED: aldawriu-alsueudiu English venue desk (4 pages)'
