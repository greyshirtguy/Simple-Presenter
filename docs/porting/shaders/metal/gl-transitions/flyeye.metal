#pragma clang diagnostic ignored "-Wmissing-prototypes"

#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct buf
{
    float4x4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float4 options;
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
float4 getToColor(thread const float2& uv, texture2d<float> toTex, sampler toTexSmplr)
{
    return toTex.sample(toTexSmplr, float2(uv.x, 1.0 - uv.y));
}

static inline __attribute__((always_inline))
float4 getFromColor(thread const float2& uv, texture2d<float> fromTex, sampler fromTexSmplr)
{
    return fromTex.sample(fromTexSmplr, float2(uv.x, 1.0 - uv.y));
}

static inline __attribute__((always_inline))
float4 transition(thread const float2& p, texture2d<float> fromTex, sampler fromTexSmplr, texture2d<float> toTex, sampler toTexSmplr, constant buf& _54)
{
    float inv = 1.0 - _54.progress;
    float2 disp = float2(cos(_54.options.x * p.x), sin(_54.options.x * p.y)) * _54.options.y;
    float2 param = p + (disp * inv);
    float4 texTo = getToColor(param, toTex, toTexSmplr);
    float2 param_1 = p + (disp * _54.progress);
    float4 middle = getFromColor(param_1, fromTex, fromTexSmplr);
    float2 param_2 = p + ((disp * _54.progress) * (1.0 - _54.options.z));
    float2 param_3 = p + ((disp * _54.progress) * (1.0 + _54.options.z));
    float4 texFrom = float4(getFromColor(param_2, fromTex, fromTexSmplr).x, middle.y, getFromColor(param_3, fromTex, fromTexSmplr).z, middle.w);
    return (texTo * _54.progress) + (texFrom * inv);
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _54 [[buffer(0)]], texture2d<float> fromTex [[texture(0)]], texture2d<float> toTex [[texture(1)]], sampler fromTexSmplr [[sampler(0)]], sampler toTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float2 param = float2(in.qt_TexCoord0.x, 1.0 - in.qt_TexCoord0.y);
    out.fragColor = transition(param, fromTex, fromTexSmplr, toTex, toTexSmplr, _54) * _54.qt_Opacity;
    return out;
}

