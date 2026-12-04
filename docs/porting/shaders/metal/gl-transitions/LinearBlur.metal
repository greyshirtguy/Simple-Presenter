#pragma clang diagnostic ignored "-Wmissing-prototypes"

#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct buf
{
    float4x4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float ratio;
};

struct main0_out
{
    float4 fragColor [[color(0)]];
};

struct main0_in
{
    float2 qt_TexCoord0 [[user(locn0)]];
};

static inline __attribute__((always_inline))
float4 getFromColor(thread const float2& uv, texture2d<float> fromTex, sampler fromTexSmplr)
{
    return fromTex.sample(fromTexSmplr, float2(uv.x, 1.0 - uv.y));
}

static inline __attribute__((always_inline))
float4 getToColor(thread const float2& uv, texture2d<float> toTex, sampler toTexSmplr)
{
    return toTex.sample(toTexSmplr, float2(uv.x, 1.0 - uv.y));
}

static inline __attribute__((always_inline))
float4 transition(thread const float2& uv, texture2d<float> fromTex, sampler fromTexSmplr, texture2d<float> toTex, sampler toTexSmplr, constant buf& _61)
{
    float4 c1 = float4(0.0);
    float4 c2 = float4(0.0);
    float disp = 0.100000001490116119384765625 * (0.5 - abs(0.5 - _61.progress));
    for (int xi = 0; xi < 4; xi++)
    {
        float x = (float(xi) / 4.0) - 0.5;
        for (int yi = 0; yi < 4; yi++)
        {
            float y = (float(yi) / 4.0) - 0.5;
            float2 v = float2(x, y);
            float d = disp;
            float2 param = uv + (v * d);
            c1 += getFromColor(param, fromTex, fromTexSmplr);
            float2 param_1 = uv + (v * d);
            c2 += getToColor(param_1, toTex, toTexSmplr);
        }
    }
    c1 /= float4(16.0);
    c2 /= float4(16.0);
    return mix(c1, c2, float4(_61.progress));
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _61 [[buffer(0)]], texture2d<float> fromTex [[texture(0)]], texture2d<float> toTex [[texture(1)]], sampler fromTexSmplr [[sampler(0)]], sampler toTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float2 param = float2(in.qt_TexCoord0.x, 1.0 - in.qt_TexCoord0.y);
    out.fragColor = transition(param, fromTex, fromTexSmplr, toTex, toTexSmplr, _61) * _61.qt_Opacity;
    return out;
}

