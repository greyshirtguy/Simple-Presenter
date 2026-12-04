#pragma clang diagnostic ignored "-Wmissing-prototypes"

#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct buf
{
    float4x4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float2 direction;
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
float4 transition(thread const float2& p, texture2d<float> fromTex, sampler fromTexSmplr, texture2d<float> toTex, sampler toTexSmplr, constant buf& _54)
{
    float2 v = fast::normalize(float2(_54.direction.x, -_54.direction.y));
    v /= float2(abs(v.x) + abs(v.y));
    float d = (v.x * 0.5) + (v.y * 0.5);
    float offset = 1.0;
    float pr = smoothstep(-offset, 0.0, ((v.x * p.x) + (v.y * p.y)) - ((d - 0.5) + (_54.progress * (1.0 + offset))));
    float2 squarep = fract(p * float2(10.0));
    float2 squaremin = float2(pr / 2.0);
    float2 squaremax = float2(1.0 - (pr / 2.0));
    float a = ((((1.0 - step(_54.progress, 0.0)) * step(squaremin.x, squarep.x)) * step(squaremin.y, squarep.y)) * step(squarep.x, squaremax.x)) * step(squarep.y, squaremax.y);
    float2 param = p;
    float2 param_1 = p;
    return mix(getFromColor(param, fromTex, fromTexSmplr), getToColor(param_1, toTex, toTexSmplr), float4(a));
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _54 [[buffer(0)]], texture2d<float> fromTex [[texture(0)]], texture2d<float> toTex [[texture(1)]], sampler fromTexSmplr [[sampler(0)]], sampler toTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float2 param = float2(in.qt_TexCoord0.x, 1.0 - in.qt_TexCoord0.y);
    out.fragColor = transition(param, fromTex, fromTexSmplr, toTex, toTexSmplr, _54) * _54.qt_Opacity;
    return out;
}

