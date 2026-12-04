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
float rand(thread const float2& co)
{
    return fract(sin(dot(co, float2(12.98980045318603515625, 78.233001708984375))) * 43758.546875);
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
float4 transition(thread const float2& uv, texture2d<float> fromTex, sampler fromTexSmplr, texture2d<float> toTex, sampler toTexSmplr, constant buf& _97)
{
    float _68;
    if (false)
    {
        _68 = 1.0 - uv.x;
    }
    else
    {
        _68 = uv.x;
    }
    float x = _68;
    float2 param = float2(0.0, uv.y);
    float r = rand(param);
    float m = smoothstep(0.0, -0.20000000298023223876953125, ((x * 0.800000011920928955078125) + (0.20000000298023223876953125 * r)) - (_97.progress * 1.2000000476837158203125));
    float2 param_1 = uv;
    float2 param_2 = uv;
    return mix(getFromColor(param_1, fromTex, fromTexSmplr), getToColor(param_2, toTex, toTexSmplr), float4(m));
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _97 [[buffer(0)]], texture2d<float> fromTex [[texture(0)]], texture2d<float> toTex [[texture(1)]], sampler fromTexSmplr [[sampler(0)]], sampler toTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float2 param = float2(in.qt_TexCoord0.x, 1.0 - in.qt_TexCoord0.y);
    out.fragColor = transition(param, fromTex, fromTexSmplr, toTex, toTexSmplr, _97) * _97.qt_Opacity;
    return out;
}

