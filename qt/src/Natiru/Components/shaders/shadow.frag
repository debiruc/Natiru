#version 440

// Analytical soft rounded-rectangle elevation shadow masked outside the card silhouette
// so shadow never bleeds grey through translucent glass or fallback plates.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float u_w;
    float u_h;
    float u_pad;
    float u_offsetY;
    float u_radius;
    float u_sigma;
    float u_opacity;
    float u_px;
    float u_moat;
};

float sdRoundedBox(vec2 p, vec2 halfSize, float r)
{
    vec2 q = abs(p) - halfSize + r;
    return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

float gaussianCdf(float z)
{
    const float kInvSqrt2Pi = 0.7978845608;
    float c = kInvSqrt2Pi * (z + 0.044715 * z * z * z);
    return 0.5 + 0.5 * tanh(clamp(c, -10.0, 10.0));
}

void main()
{
    vec2 totalSize = vec2(u_w + u_pad * 2.0, u_h + u_pad * 2.0 + abs(u_offsetY));
    vec2 cardCenter = vec2(u_pad + u_w * 0.5, u_pad + max(0.0, -u_offsetY) + u_h * 0.5);
    vec2 p = qt_TexCoord0 * totalSize - cardCenter;

    vec2 halfSize = max(vec2(u_w, u_h) * 0.5, vec2(0.5));
    float r = clamp(u_radius, 0.0, min(halfSize.x, halfSize.y));

    float dCard = sdRoundedBox(p, halfSize, r);
    // Keep shadow out of the glass interior while feathering slightly under the 1px border against DPI gaps
    float outside = smoothstep(-0.75 * u_px - 0.5, 0.5 * u_px, dCard);
    if (outside <= 0.001) {
        fragColor = vec4(0.0);
        return;
    }

    float dShadow = sdRoundedBox(p - vec2(0.0, u_offsetY), halfSize, r);
    float sig = max(u_sigma, 0.5);
    float falloff = gaussianCdf(-dShadow / sig);

    /* 1px contact moat hugging the card perimeter. Translucent glass panels need it to separate from what sits
     * behind them, but opaque plates already draw their own 1px border so the caller passes u_moat = 0 there */
    float moat = (1.0 - smoothstep(0.0, 1.35 * u_px, dCard)) * u_moat;
    float combinedAlpha = max(u_opacity * falloff, moat) * outside * qt_Opacity;
    fragColor = vec4(0.0, 0.0, 0.0, combinedAlpha);
}
