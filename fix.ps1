$bytes = [System.IO.File]::ReadAllBytes('e:\Documents\GitHub\voyager\sample-app\backend\helm\values-test.yaml')
$newBytes = $bytes | Where-Object { $_ -ne 0 }
[System.IO.File]::WriteAllBytes('e:\Documents\GitHub\voyager\sample-app\backend\helm\values-test.yaml', [byte[]]$newBytes)
