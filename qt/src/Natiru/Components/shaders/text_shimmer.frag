#version 440

/* Glyph-masked shimmer sweep: the layer's premultiplied text texture provides both color and coverage,
 * so the highlight band only ever brightens glyph pixels and empty cells stay fully transparent */

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 u_size;
    vec4 u_shimmerColor;
    float u_phase;
    float u_bandWidth;
    float u_tilt;
};

layout(binding = 1) uniform sampler2D source;

void main()
{
    vec4 tex = texture(source, qt_TexCoord0);
    float coverage = tex.a;
    if (coverage <= 0.001) {
        fragColor = vec4(0.0);
        return;
    }

    // Skew the sweep coordinate so the band leans with a slight diagonal across the text box
    float aspect = u_size.x > 0.0 ? clamp(u_size.y / u_size.x, 0.0, 1.0) : 0.0;
    float skewed = qt_TexCoord0.x + (qt_TexCoord0.y - 0.5) * u_tilt * aspect;
    float travel = u_phase * (1.0 + u_bandWidth * 2.0) - u_bandWidth;
    float dist = clamp(abs(skewed - travel) / max(u_bandWidth, 0.001), 0.0, 1.0);
    float bell = 0.5 + 0.5 * cos(dist * 3.14159265358979);
    float band = bell * bell;

    /* Qt passes color uniforms premultiplied by alpha; recover straight RGB before scaling by glyph coverage */
    vec3 shimmerRgb = u_shimmerColor.a > 0.001 ? (u_shimmerColor.rgb / u_shimmerColor.a) : vec3(0.0);
    vec3 highlight = shimmerRgb * coverage;
    vec3 rgb = mix(tex.rgb, highlight, band * u_shimmerColor.a);
    fragColor = vec4(rgb, coverage) * qt_Opacity;
}
