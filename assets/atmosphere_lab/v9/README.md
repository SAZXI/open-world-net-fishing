# Atmosphere V9 approved baseline

Felix approved the three weather looks. The consolidated preview exposes exactly Clear, Coastal Mist and Storm and starts in Coastal Mist. No new grade was made.

| V9 selection | Approved source | Wind |
|---|---|---|
| Clear | V8 GradedClear | (80, 0, 0) |
| Coastal Mist | V8 GradedCoastalMist | (160, 0, 0) |
| Storm | V7 SlateStorm | (200, 0, 0) |

[Presets](Presets.luau) and [Controller](Controller.luau) are byte-for-byte copies of V8. V8 already used the V7 SlateStorm endpoint. The [preview](Preview.client.luau) selects only the three approved endpoints. Prior source and captures remain in their original version folders. V8's runner is disabled in the Place1 edit session while V9 is enabled.

## Runtime evidence

The native Place1 client compared every endpoint field with the corresponding V8 or V7 source, including wind and non-color properties. No differences were reported. The preview contained three buttons.

The runtime check sampled all 18 bound properties at startup and after each completed transition. Coastal Mist → Clear was retargeted to Storm at approximately 2.5 seconds. Wind was 120.020 at the midpoint and 120.020 immediately after retargeting. Water, brightness and haze also remained continuous across that retarget sample. After 5.3 seconds the Storm endpoint matched all bound values. Storm → Clear and Clear → Coastal Mist each matched all bound values after 5.3 seconds. The controller retains its five-second smoothstep and single writer.

The console was clear. [Final Place1 preview](MistPreview.jpg) shows Coastal Mist in Play. This was a targeted runtime check without device or manual-button QA. No place was saved or published.
