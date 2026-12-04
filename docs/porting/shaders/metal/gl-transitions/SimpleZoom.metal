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
float2 zoom(thread const float2& uv, thread const float& amount)
{
    return float2(0.5) + ((uv - float2(0.5)) * (1.0 - amount));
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
float4 transition(thread const float2& uv, thread float& nQuick, texture2d<float> fromTex, sampler fromTexSmplr, texture2d<float> toTex, sampler toTexSmplr, constant buf& _74)
{
    float2 param = uv;
    float param_1 = smoothstep(0.0, nQuick, _74.progress);
    float2 param_2 = zoom(param, param_1);
    float2 param_3 = uv;
    return mix(getFromColor(param_2, fromTex, fromTexSmplr), getToColor(param_3, toTex, toTexSmplr), float4(smoothstep(nQuick - 0.20000000298023223876953125, 1.0, _74.progress)));
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _74 [[buffer(0)]], texture2d<float> fromTex [[texture(0)]], texture2d<float> toTex [[texture(1)]], sampler fromTexSmplr [[sampler(0)]], sampler toTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float nQuick = 0.800000011920928955078125;
    float2 param = float2(in.qt_TexCoord0.x, 1.0 - in.qt_TexCoord0.y);
    out.fragColor = transition(param, nQuick, fromTex, fromTexSmplr, toTex, toTexSmplr, _74) * _74.qt_Opacity;
    return out;
}

