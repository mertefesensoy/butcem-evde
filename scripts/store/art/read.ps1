# read.ps1: the words Windows' own text recognition finds in pictures, as JSON: [{file, words: [{text, x, y, w, h}]}].
# build.mjs --write uses it to read every number back out of the finished panels. Nothing leaves this computer.
param([Parameter(Mandatory)][string]$Folder, [double]$Scale = 2)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Runtime.WindowsRuntime, System.Drawing
[void][Windows.Media.Ocr.OcrEngine, Windows.Foundation, ContentType = WindowsRuntime]
[void][Windows.Graphics.Imaging.BitmapDecoder, Windows.Foundation, ContentType = WindowsRuntime]
[void][Windows.Storage.Streams.RandomAccessStream, Windows.Foundation, ContentType = WindowsRuntime]
$asTask = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' } | Select-Object -First 1
function Wait-Result($operation, $type) { $task = $asTask.MakeGenericMethod($type).Invoke($null, @($operation)); [void]$task.Wait(); $task.Result }
$engine = [Windows.Media.Ocr.OcrEngine]::TryCreateFromUserProfileLanguages()
$limit = [Windows.Media.Ocr.OcrEngine]::MaxImageDimension
$all = foreach ($file in Get-ChildItem $Folder -Filter *.png | Sort-Object Name) {
    $picture = [System.Drawing.Image]::FromFile($file.FullName)
    # the recognizer takes pictures up to a certain size, so a panel is read in strips that overlap
    $strip = [int][Math]::Floor($limit / $Scale); $step = $strip - 160; $words = @()
    for ($top = 0; $top -lt $picture.Height; $top += $step) {
        $height = [Math]::Min($strip, $picture.Height - $top)
        $part = New-Object System.Drawing.Bitmap ([int]($picture.Width * $Scale)), ([int]($height * $Scale))
        $pen = [System.Drawing.Graphics]::FromImage($part); $pen.InterpolationMode = 'HighQualityBicubic'
        $pen.DrawImage($picture, (New-Object System.Drawing.Rectangle 0, 0, $part.Width, $part.Height), 0, $top, $picture.Width, $height, 'Pixel')
        $memory = New-Object System.IO.MemoryStream; $part.Save($memory, 'Png'); $memory.Position = 0
        $stream = [System.IO.WindowsRuntimeStreamExtensions]::AsRandomAccessStream($memory)
        $decoder = Wait-Result ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync($stream)) ([Windows.Graphics.Imaging.BitmapDecoder])
        $bitmap = Wait-Result ($decoder.GetSoftwareBitmapAsync()) ([Windows.Graphics.Imaging.SoftwareBitmap])
        $result = Wait-Result ($engine.RecognizeAsync($bitmap)) ([Windows.Media.Ocr.OcrResult])
        foreach ($line in $result.Lines) { foreach ($word in $line.Words) { $r = $word.BoundingRect
            $words += [ordered]@{ text = $word.Text; x = [int]($r.X / $Scale); y = [int]($r.Y / $Scale + $top); w = [int]($r.Width / $Scale); h = [int]($r.Height / $Scale) } } }
        $pen.Dispose(); $part.Dispose()
        if ($top + $height -ge $picture.Height) { break }
    }
    $picture.Dispose()
    [ordered]@{ file = $file.Name; words = $words }
}
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
ConvertTo-Json @($all) -Depth 5 -Compress
