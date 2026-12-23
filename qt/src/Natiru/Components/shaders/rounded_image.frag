#version 440

// Analytical rounded-rectangle image mask: signed distance field with derivative-based
// antialiasing clips the sampled photo to a circle or rounded rectangle in a single pass.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float u_sizeW;
    float u_sizeH;
    float u_radius;
    float u_srcW;
    float u_srcH;
    int u_fillMode;
    int u_hasSource;
};

layout(binding = 1) uniform sampler2D u_source;

const int FILL_STRETCH = 0;
const int FILL_PRESERVE_ASPECT_CROP = 1;
const int FILL_PRESERVE_ASPECT_FIT = 2;
const int FILL_TILE = 3;

float sdRoundedBox(vec2 p, vec2 halfSize, float r)
{
    vec2 q = abs(p) - halfSize + r;
    return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

vec4 sampleImage(vec2 uv)
{
    vec2 local = vec2(uv.x * u_sizeW, uv.y * u_sizeH);
    vec2 srcSize = max(vec2(u_srcW, u_srcH), vec2(1.0));

    if (u_fillMode == FILL_STRETCH || u_fillMode == FILL_TILE) {
        return texture(u_source, uv);
    }

    // Map the item rect onto the source rect with a uniform scale so aspect ratio is preserved
    float scale = (u_fillMode == FILL_PRESERVE_ASPECT_CROP)
        ? max(u_sizeW / srcSize.x, u_sizeH / srcSize.y)
        : min(u_sizeW / srcSize.x, u_sizeH / srcSize.y);
    vec2 drawn = srcSize * scale;
    vec2 offset = (vec2(u_sizeW, u_sizeH) - drawn) * 0.5;
    vec2 texel = (local - offset) / drawn;
    vec2 clamped = clamp(texel, vec2(0.0), vec2(1.0));

    if (u_fillMode == FILL_PRESERVE_ASPECT_FIT) {
        vec2 inside = step(vec2(0.0), texel) * step(texel, vec2(1.0));
        return texture(u_source, clamped) * inside.x * inside.y;
    }
    return texture(u_source, clamped);
}

void main()
{
    if (u_hasSource == 0) {
        fragColor = vec4(0.0);
        return;
    }

    vec2 halfSize = vec2(u_sizeW, u_sizeH) * 0.5;
    float r = clamp(u_radius, 0.0, min(halfSize.x, halfSize.y));
    vec2 p = qt_TexCoord0 * vec2(u_sizeW, u_sizeH) - halfSize;
    float dist = sdRoundedBox(p, halfSize, r);

    // Screen-space derivative keeps the edge feather at one device pixel regardless of DPI
    float aa = max(fwidth(dist), 0.0001);
    float mask = 1.0 - smoothstep(-aa * 0.5, aa * 0.5, dist);
    if (mask <= 0.001) {
        fragColor = vec4(0.0);
        return;
    }

    vec4 tex = sampleImage(qt_TexCoord0);
    fragColor = tex * mask * qt_Opacity;
}
