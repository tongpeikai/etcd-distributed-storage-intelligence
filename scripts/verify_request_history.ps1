param([string]$Path = 'experiments/raw/request-history.csv')
$ErrorActionPreference = 'Stop'

$rows = @(Import-Csv -LiteralPath $Path)
if ($rows.Count -lt 4) { throw 'request history is incomplete' }
$put = $rows | Where-Object { $_.operation -eq 'put' -and $_.result -eq 'ok' } | Select-Object -First 1
$get = $rows | Where-Object { $_.operation -eq 'get' -and $_.result -eq 'ok' } | Select-Object -First 1
$fault = $rows | Where-Object { $_.operation -eq 'fault' } | Select-Object -First 1
$recovery = $rows | Where-Object { $_.operation -eq 'recovery' -and $_.result -eq 'ok' } | Select-Object -First 1
if ($null -eq $put -or $null -eq $get -or $null -eq $fault -or $null -eq $recovery) {
  throw 'history lacks put/get/fault/recovery evidence'
}
if ($put.key -ne $get.key -or $put.value -ne $get.value) { throw 'read did not observe the written key/value' }
if ([int64]$put.timestamp_ms -ge [int64]$get.timestamp_ms) { throw 'get precedes put' }
if ([int64]$fault.timestamp_ms -ge [int64]$recovery.timestamp_ms) { throw 'recovery precedes fault' }
Write-Output "request history verified: put/get/fault/recovery order is valid"
