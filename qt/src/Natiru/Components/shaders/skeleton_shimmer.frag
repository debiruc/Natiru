#version 440

/* Single-pass zero-FBO skeleton placeholder: analytical rounded-box SDF clips the plate and a
 * tilted lifted-cosine wave sweeps across it, sharing the same visual rhythm as text_shimmer.frag */

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 u_size;
    vec4 u_baseColor;
    vec4 u_peakColor;
    float u_radius;
    float u_phase;
    float u_phaseSpan;
    float u_phaseOffset;
    float u_tilt;
    float u_bandWidth;
    float u_widthScale;
};

float sdRoundedBox(vec2 p, vec2 halfSize, float r)
{
    vec2 q = abs(p) - halfSize + r;
    return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

void main()
{
    vec2 halfSize = u_size * 0.5;
    float r = clamp(u_radius, 0.0, min(halfSize.x, halfSize.y));
    vec2 p = qt_TexCoord0 * u_size - halfSize;
    float dist = sdRoundedBox(p, halfSize, r);

    // Screen-space derivative keeps the silhouette feather at one device pixel regardless of DPR
    float aa = max(fwidth(dist), 0.0001);
    float mask = 1.0 - smoothstep(-aa * 0.5, aa * 0.5, dist);
    if (mask <= 0.001) {
        fragColor = vec4(0.0);
        return;
    }

    /* Multi-line bars span different widths; u_widthScale = rootWidth / barWidth stretches the band and its
     * travel into bar-local units so a short trailing line and full-width lines crest in lockstep */
    float aspect = u_size.x > 0.0 ? clamp(u_size.y / u_size.x, 0.0, 1.0) : 0.0;
    float skewed = qt_TexCoord0.x + (qt_TexCoord0.y - 0.5) * u_tilt * aspect;
    float travel = (u_phase * (u_phaseSpan + u_bandWidth * 2.0) - u_bandWidth) * u_widthScale - u_phaseOffset;
    float band = max(u_bandWidth * u_widthScale, 0.001);
    float d = clamp(abs(skewed - travel) / band, 0.0, 1.0);
    float bell = 0.5 + 0.5 * cos(d * 3.14159265358979);
    float wave = bell * bell;

    // Colors arrive premultiplied from QML, so the mix stays premultiplied through the clip mask
    fragColor = mix(u_baseColor, u_peakColor, wave) * mask * qt_Opacity;
}
