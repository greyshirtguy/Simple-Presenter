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
float4 transition(thread float2& UV, texture2d<float> fromTex, sampler fromTexSmplr, texture2d<float> toTex, sampler toTexSmplr, constant buf& _55)
{
    float Radius = 1.0;
    float T = _55.progress;
    UV -= float2(0.5);
    float Dist = length(UV);
    if (Dist < Radius)
    {
        float Percent = (Radius - Dist) / Radius;
        float _83;
        if (T <= 0.5)
        {
            _83 = mix(0.0, 1.0, T / 0.5);
        }
        else
        {
            _83 = mix(1.0, 0.0, (T - 0.5) / 0.5);
        }
        float A = _83;
        float Theta = (((Percent * Percent) * A) * 8.0) * 3.141590118408203125;
        float S = sin(Theta);
        float C = cos(Theta);
        UV = float2(dot(UV, float2(C, -S)), dot(UV, float2(S, C)));
    }
    UV += float2(0.5);
    float2 param = UV;
    float4 C0 = getFromColor(param, fromTex, fromTexSmplr);
    float2 param_1 = UV;
    float4 C1 = getToColor(param_1, toTex, toTexSmplr);
    return mix(C0, C1, float4(T));
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _55 [[buffer(0)]], texture2d<float> fromTex [[texture(0)]], texture2d<float> toTex [[texture(1)]], sampler fromTexSmplr [[sampler(0)]], sampler toTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float2 param = float2(in.qt_TexCoord0.x, 1.0 - in.qt_TexCoord0.y);
    float4 _154 = transition(param, fromTex, fromTexSmplr, toTex, toTexSmplr, _55);
    out.fragColor = _154 * _55.qt_Opacity;
    return out;
}

