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
float4 transition(thread const float2& uv, texture2d<float> fromTex, sampler fromTexSmplr, texture2d<float> toTex, sampler toTexSmplr, constant buf& _59)
{
    float _53;
    if (true)
    {
        _53 = _59.progress;
    }
    else
    {
        _53 = 1.0 - _59.progress;
    }
    float x = _53;
    float m = smoothstep(-0.300000011920928955078125, 0.0, (1.41421353816986083984375 * distance(float2(0.5), uv)) - (x * 1.2999999523162841796875));
    float2 param = uv;
    float4 _86 = getFromColor(param, fromTex, fromTexSmplr);
    float2 param_1 = uv;
    float4 _89 = getToColor(param_1, toTex, toTexSmplr);
    float _90;
    if (true)
    {
        _90 = 1.0 - m;
    }
    else
    {
        _90 = m;
    }
    return mix(_86, _89, float4(_90));
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _59 [[buffer(0)]], texture2d<float> fromTex [[texture(0)]], texture2d<float> toTex [[texture(1)]], sampler fromTexSmplr [[sampler(0)]], sampler toTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float2 param = float2(in.qt_TexCoord0.x, 1.0 - in.qt_TexCoord0.y);
    out.fragColor = transition(param, fromTex, fromTexSmplr, toTex, toTexSmplr, _59) * _59.qt_Opacity;
    return out;
}

