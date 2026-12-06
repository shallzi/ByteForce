param([Parameter(Mandatory = $true)][string]$Jobs)

$ErrorActionPreference = "Stop"
$jobList = Get-Content -Raw -Encoding UTF8 $Jobs | ConvertFrom-Json

Add-Type -AssemblyName System.Runtime.WindowsRuntime
Add-Type -AssemblyName System.Speech
$null = [Windows.Media.SpeechSynthesis.SpeechSynthesizer, Windows.Media.SpeechSynthesis, ContentType = WindowsRuntime]
$null = [Windows.Storage.Streams.DataReader, Windows.Storage.Streams, ContentType = WindowsRuntime]

$asTask = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
    $_.Name -eq "AsTask" -and $_.GetParameters().Count -eq 1 -and
    $_.GetParameters()[0].ParameterType.Name -eq "IAsyncOperation``1"
} | Select-Object -First 1

function Wait-Operation($operation, [Type]$resultType) {
    $task = $asTask.MakeGenericMethod($resultType).Invoke($null, @($operation))
    $null = $task.Wait(-1)
    return $task.Result
}

$winrt = [Windows.Media.SpeechSynthesis.SpeechSynthesizer]::new()
$sapi = New-Object System.Speech.Synthesis.SpeechSynthesizer
$format = New-Object System.Speech.AudioFormat.SpeechAudioFormatInfo(22050,
    [System.Speech.AudioFormat.AudioBitsPerSample]::Sixteen, [System.Speech.AudioFormat.AudioChannel]::Mono)

foreach ($job in $jobList) {
    if ($job.engine -eq "winrt") {
        $voice = [Windows.Media.SpeechSynthesis.SpeechSynthesizer]::AllVoices |
            Where-Object { $_.DisplayName -like "*$($job.voice)*" } | Select-Object -First 1
        if ($null -eq $voice) { throw "No Windows voice named $($job.voice)" }
        $winrt.Voice = $voice
        $winrt.Options.AudioPitch = [double]$job.pitch
        $winrt.Options.SpeakingRate = [double]$job.rate
        $stream = Wait-Operation ($winrt.SynthesizeTextToStreamAsync($job.text)) ([Windows.Media.SpeechSynthesis.SpeechSynthesisStream])
        $size = [uint32]$stream.Size
        $reader = [Windows.Storage.Streams.DataReader]::new($stream.GetInputStreamAt(0))
        $null = Wait-Operation ($reader.LoadAsync($size)) ([uint32])
        $bytes = New-Object byte[] $size
        $reader.ReadBytes($bytes)
        [IO.File]::WriteAllBytes($job.out, $bytes)
        $reader.Dispose()
        $stream.Dispose()
    } else {
        $sapi.SelectVoice(($sapi.GetInstalledVoices() | ForEach-Object { $_.VoiceInfo.Name } |
            Where-Object { $_ -like "*$($job.voice)*" } | Select-Object -First 1))
        $sapi.Rate = [Math]::Max(-10, [Math]::Min(10, [int][Math]::Round(10 * [Math]::Log([double]$job.rate) / [Math]::Log(3))))
        $sapi.SetOutputToWaveFile($job.out, $format)
        $sapi.Speak($job.text)
        $sapi.SetOutputToNull()
    }
    Write-Output "  $([IO.Path]::GetFileName($job.out))"
}

