// vc/wave.glsl — VisualCore GLSL library: the travelling-wave gain (feature R03-G04-05 T-R03G0405-006 (agent B);
// research D2; contracts/look.md). The port of TravellingWave.gain (VisualCoreParameters): with b = mod(beat, period)
// (non-negative for a negative beat), the gain at position x is core · (1 + wave · sin(2π · fract(x ÷ len − b ÷
// period)) + rhythm · sin(2π · b ÷ period)); the phases are reduced before the sines so highp keeps them exact. A
// period below 1 or a length of 0 or less returns core (GLSL ES cannot test for NaN reliably, so non-finite inputs
// are refused on the CPU by the caller's look validation). GPU parity with the CPU twin is 2/255 after a ÷ 4 encode.
// Cost: two sines, one mod and one fract. Deterministic. No includes.
#ifndef VC_WAVE_GLSL
#define VC_WAVE_GLSL
highp float vc_travellingGain(highp float core, highp float wave, highp float len, highp float rhythm, highp float x,
                              highp float beat, highp float period) {
    if (period < 1.0 || len <= 0.0) { return core; }
    highp float tau = 6.283185307179586;
    highp float b = mod(beat, period);
    highp float rhythmPhase = b / period;
    highp float wavePhase = fract(x / len - rhythmPhase);
    return core * (1.0 + wave * sin(tau * wavePhase) + rhythm * sin(tau * rhythmPhase));
}
#endif
