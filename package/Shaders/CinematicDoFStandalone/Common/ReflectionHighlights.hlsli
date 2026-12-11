#ifndef CDOF_REFLECTION_HIGHLIGHTS_HLSLI
#define CDOF_REFLECTION_HIGHLIGHTS_HLSLI
// A bounded, luminance-based shoulder. No per-channel poles or hue shifts.
// Kept independent from renderer bindings for native numerical validation.
float ReflectionHighlightGain(float luminance, float strength, float threshold)
{
    strength = clamp(strength, 0.0f, 1.0f);
    threshold = clamp(threshold, 0.5f, 8.0f);
    float excess = max(luminance - threshold, 0.0f);
    float shoulder = excess / (excess + threshold);
    return 1.0f + 5.0f * strength * shoulder;
}
// Suppress broad, nearly uniform bright surfaces. Only excess brightness over
// both the threshold and the local surround seeds a halo.
float HighlightGlowSourceWeight(float luminance, float surround, float threshold)
{
    threshold = clamp(threshold, 0.5f, 8.0f);
    float excess = max(luminance-threshold, 0.0f) / max(luminance, 0.0001f);
    float contrast = clamp((luminance-surround) / max(luminance, threshold), 0.0f, 1.0f);
    float knee = clamp((contrast-0.03f)/0.27f, 0.0f, 1.0f);
    return excess * knee*knee*(3.0f-2.0f*knee);
}
#endif
