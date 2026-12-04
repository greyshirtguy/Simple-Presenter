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
float2 offset(thread const float& progress, thread const float& x, thread const float& theta)
{
    float phase = ((progress * progress) + progress) + theta;
    float shifty = (0.02999999932944774627685546875 * progress) * cos(10.0 * (progress + x));
    return float2(0.0, shifty);
}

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
float4 transition(thread const float2& p, texture2d<float> fromTex, sampler fromTexSmplr, texture2d<float> toTex, sampler toTexSmplr, constant buf& _84)
{
    float param = _84.progress;
    float param_1 = p.x;
    float param_2 = 0.0;
    float2 param_3 = p + offset(param, param_1, param_2);
    float param_4 = 1.0 - _84.progress;
    float param_5 = p.x;
    float param_6 = 3.1400001049041748046875;
    float2 param_7 = p + offset(param_4, param_5, param_6);
    return mix(getFromColor(param_3, fromTex, fromTexSmplr), getToColor(param_7, toTex, toTexSmplr), float4(_84.progress));
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _84 [[buffer(0)]], texture2d<float> fromTex [[texture(0)]], texture2d<float> toTex [[texture(1)]], sampler fromTexSmplr [[sampler(0)]], sampler toTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float2 param = float2(in.qt_TexCoord0.x, 1.0 - in.qt_TexCoord0.y);
    out.fragColor = transition(param, fromTex, fromTexSmplr, toTex, toTexSmplr, _84) * _84.qt_Opacity;
    return out;
}

