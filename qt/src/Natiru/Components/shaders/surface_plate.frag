#version 440

/* Single-pass analytical SDF plate: per-corner radii, per-edge border widths, DPI-crisp 1px
 * hairline strokes, and optional dark-mode top catchlight without CPU CurveRenderer tessellation */

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 u_size;
    vec4 u_radii;         // x: bottomRight, y: topRight, z: bottomLeft, w: topLeft
    vec4 u_borderWidths;  // x: left, y: top, z: right, w: bottom (logical px, 0 hides edge)
    vec4 u_fillColor;     // premultiplied RGBA
    vec4 u_overlayColor;  // premultiplied RGBA (alpha == 0 disables overlay)
    vec4 u_borderColor;   // premultiplied RGBA
    vec4 u_sheenColor;    // premultiplied RGBA (alpha == 0 disables sheen)
    float u_dpr;
};

float sdRoundedBox4(vec2 p, vec2 b, vec4 r)
{
    vec2 pair = (p.x > 0.0) ? r.xy : r.zw;
    float rad = (p.y > 0.0) ? pair.x : pair.y;
    vec2 q = abs(p) - b + rad;
    return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - rad;
}

void main()
{
    if (u_size.x <= 0.0 || u_size.y <= 0.0) {
        fragColor = vec4(0.0);
        return;
    }

    vec2 halfSize = u_size * 0.5;
    float maxR = min(halfSize.x, halfSize.y);
    vec4 rOuter = clamp(u_radii, vec4(0.0), vec4(maxR));
    vec2 local = qt_TexCoord0 * u_size;
    float outerDist = sdRoundedBox4(local - halfSize, halfSize, rOuter);

    // Exact Euclidean pixel width: fwidth() uses L1 norm and inflates 41% on 45-degree corners
    float px = 1.0 / max(u_dpr, 1.0);
    float aa = px;
    float outerMask = 1.0 - smoothstep(-aa * 0.5, aa * 0.5, outerDist);
    if (outerMask <= 0.001) {
        fragColor = vec4(0.0);
        return;
    }

    float bL = u_borderWidths.x;
    float bT = u_borderWidths.y;
    float bR = u_borderWidths.z;
    float bB = u_borderWidths.w;
    bool hasBorder = (bL + bT + bR + bB) > 0.0 && u_borderColor.a > 0.001;

    // Source-over interaction tint composited into the same SDF pass so it inherits exact rounded corners and group edges
    vec4 baseFill = u_overlayColor.a > 0.001
        ? (u_overlayColor + u_fillColor * (1.0 - u_overlayColor.a))
        : u_fillColor;

    vec4 bodyColor = baseFill;
    float innerMask = 1.0;

    if (hasBorder) {
        // Hidden edges push the inner box past the quad boundary so AA never bleeds a ghost border
        float bleed = px * 2.0;
        vec2 innerMin = vec2(bL > 0.0 ? bL : -bleed, bT > 0.0 ? bT : -bleed);
        vec2 innerMax = vec2(bR > 0.0 ? u_size.x - bR : u_size.x + bleed,
                             bB > 0.0 ? u_size.y - bB : u_size.y + bleed);
        vec2 innerCenter = 0.5 * (innerMin + innerMax);
        vec2 innerHalf = max(vec2(0.0), 0.5 * (innerMax - innerMin));
        vec4 rInner = vec4(
            max(0.0, rOuter.x - max(bR, bB)),
            max(0.0, rOuter.y - max(bR, bT)),
            max(0.0, rOuter.z - max(bL, bB)),
            max(0.0, rOuter.w - max(bL, bT))
        );
        float innerDist = sdRoundedBox4(local - innerCenter, innerHalf, rInner);
        innerMask = 1.0 - smoothstep(-aa * 0.5, aa * 0.5, innerDist);

        // Composite translucent hairlines over the plate fill so solid surfaces never punch transparent seams
        vec4 rimColor = u_borderColor + baseFill * (1.0 - u_borderColor.a);
        bodyColor = mix(rimColor, baseFill, innerMask);
    }

    if (u_sheenColor.a > 0.001) {
        float marginL = rOuter.w;
        float marginR = rOuter.y;
        float span = u_size.x - marginL - marginR;
        if (span > 4.0) {
            float yTop = bT;
            float sheenBand = smoothstep(yTop - aa * 0.5, yTop + aa * 0.5, local.y)
                            * (1.0 - smoothstep(yTop + px - aa * 0.5, yTop + px + aa * 0.5, local.y));
            if (sheenBand > 0.001) {
                float tx = clamp((local.x - marginL) / span, 0.0, 1.0);
                float hFade = smoothstep(0.0, 0.18, tx) * (1.0 - smoothstep(0.82, 1.0, tx));
                vec4 sheen = u_sheenColor * (sheenBand * hFade * innerMask);
                bodyColor = sheen + bodyColor * (1.0 - sheen.a);
            }
        }
    }

    fragColor = bodyColor * outerMask * qt_Opacity;
}
