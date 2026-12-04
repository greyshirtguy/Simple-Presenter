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
float4 transition(thread const float2& uv, texture2d<float> fromTex, sampler fromTexSmplr, texture2d<float> toTex, sampler toTexSmplr, constant buf& _66)
{
    float2 p = uv / float2(1.0);
    float circPos = precise::atan2(p.y - 0.5, p.x - 0.5) + (_66.progress * 2.0);
    float modPos = mod(circPos, 0.78537499904632568359375);
    float signed = sign(_66.progress - modPos);
    float2 param = p;
    float2 param_1 = p;
    return mix(getToColor(param, toTex, toTexSmplr), getFromColor(param_1, fromTex, fromTexSmplr), float4(step(signed, 0.5)));
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _66 [[buffer(0)]], texture2d<float> fromTex [[texture(0)]], texture2d<float> toTex [[texture(1)]], sampler fromTexSmplr [[sampler(0)]], sampler toTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float2 param = float2(in.qt_TexCoord0.x, 1.0 - in.qt_TexCoord0.y);
    out.fragColor = transition(param, fromTex, fromTexSmplr, toTex, toTexSmplr, _66) * _66.qt_Opacity;
    return out;
}

