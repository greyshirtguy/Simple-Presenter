#pragma clang diagnostic ignored "-Wmissing-prototypes"

#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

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
float4 transition(thread const float2& p, texture2d<float> fromTex, sampler fromTexSmplr, texture2d<float> toTex, sampler toTexSmplr, constant buf& _76)
{
    float dist = distance(float2(0.5), p) / 3.0;
    float2 param = float2(p.y, 0.0);
    float2 param_1 = float2(0.0, p.x);
    float r = _76.progress - fast::min(rand(param), rand(param_1));
    float2 param_2 = p;
    float2 param_3 = p;
    return mix(getFromColor(param_2, fromTex, fromTexSmplr), getToColor(param_3, toTex, toTexSmplr), float4(mix(0.0, mix(step(dist, r), 1.0, smoothstep(0.89999997615814208984375, 1.0, _76.progress)), smoothstep(0.0, 0.100000001490116119384765625, _76.progress))));
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _76 [[buffer(0)]], texture2d<float> fromTex [[texture(0)]], texture2d<float> toTex [[texture(1)]], sampler fromTexSmplr [[sampler(0)]], sampler toTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float2 param = float2(in.qt_TexCoord0.x, 1.0 - in.qt_TexCoord0.y);
    out.fragColor = transition(param, fromTex, fromTexSmplr, toTex, toTexSmplr, _76) * _76.qt_Opacity;
    return out;
}

