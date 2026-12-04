#pragma clang diagnostic ignored "-Wmissing-prototypes"

#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

// Implementation of the GLSL mod() function, which is slightly different than Metal fmod()
template<typename Tx, typename Ty>
inline Tx mod(Tx x, Ty y)
{
    return x - y * floor(x / y);
}

struct buf
{
    float4x4 qt_Matrix;
    float qt_Opacity;
    float progress;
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
float4 transition(thread const float2& uv, texture2d<float> fromTex, sampler fromTexSmplr, texture2d<float> toTex, sampler toTexSmplr, constant buf& _60)
{
    float2 p = uv / float2(1.0);
    float2 q = p;
    float t = powr(_60.progress, 1.5) * 1.0;
    p -= float2(0.5);
    for (int i = 0; i < 7; i++)
    {
        p = float2((sin(t) * p.x) + (cos(t) * p.y), (sin(t) * p.y) - (cos(t) * p.x));
        t += 1.0;
        p = abs(mod(p, float2(2.0)) - float2(1.0));
    }
    float2 param = q;
    float2 param_1 = q;
    float2 param_2 = p;
    float2 param_3 = p;
    return mix(mix(getFromColor(param, fromTex, fromTexSmplr), getToColor(param_1, toTex, toTexSmplr), float4(_60.progress)), mix(getFromColor(param_2, fromTex, fromTexSmplr), getToColor(param_3, toTex, toTexSmplr), float4(_60.progress)), float4(1.0 - (2.0 * abs(_60.progress - 0.5))));
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _60 [[buffer(0)]], texture2d<float> fromTex [[texture(0)]], texture2d<float> toTex [[texture(1)]], sampler fromTexSmplr [[sampler(0)]], sampler toTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float2 param = float2(in.qt_TexCoord0.x, 1.0 - in.qt_TexCoord0.y);
    out.fragColor = transition(param, fromTex, fromTexSmplr, toTex, toTexSmplr, _60) * _60.qt_Opacity;
    return out;
}

