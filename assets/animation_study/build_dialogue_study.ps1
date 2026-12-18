# Generate a local speech take and its synthesis timing on Windows.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Speech
$assembly = [System.Speech.Synthesis.SpeechSynthesizer].Assembly.Location
$source = @'
using System;
using System.Collections.Generic;
using System.Speech.Synthesis;
public class DialogueTake {
    public class Cue {
        public double timeMs {get;set;}
        public double durationMs {get;set;}
        public int viseme {get;set;}
        public int next {get;set;}
    }
    public static List<Cue> Generate(string wave, string text) {
        var cues = new List<Cue>();
        using (var voice = new SpeechSynthesizer()) {
            voice.Rate = -1;
            voice.SetOutputToWaveFile(wave);
            voice.VisemeReached += (sender, e) => {
                lock(cues) cues.Add(new Cue {timeMs=e.AudioPosition.TotalMilliseconds,
                    durationMs=e.Duration.TotalMilliseconds, viseme=e.Viseme, next=e.NextViseme});
            };
            voice.Speak(text);
        }
        cues.Sort((a,b)=>a.timeMs.CompareTo(b.timeMs));
        return cues;
    }
}
'@
$references = @(Get-ChildItem (Join-Path $PSHOME 'ref') -Filter '*.dll' | Select-Object -ExpandProperty FullName) + $assembly
Add-Type -TypeDefinition $source -ReferencedAssemblies $references
$text = 'Bring the net back.'
$wave = Join-Path $PSScriptRoot 'dialogue_take.wav'
$cues = [DialogueTake]::Generate($wave, $text)
if ($cues.Count -eq 0) { throw 'The installed voice returned no viseme events.' }
$data = @{text=$text; audio='dialogue_take.wav'; cues=@($cues)}
$data | ConvertTo-Json -Depth 6 | Set-Content -Encoding utf8 (Join-Path $PSScriptRoot 'dialogue_take.json')
$data.shapes = Get-Content -Raw (Join-Path $PSScriptRoot 'viseme_shapes.json') | ConvertFrom-Json -AsHashtable
$json = $data | ConvertTo-Json -Depth 8 -Compress
Set-Content -Encoding utf8 (Join-Path $PSScriptRoot 'dialogue_data.js') ("globalThis.DialogueData = " + $json + ";")
Write-Output ("Generated {0} viseme cues" -f $cues.Count)
