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
float4 transition(thread const float2& uv, texture2d<float> fromTex, sampler fromTexSmplr, texture2d<float> toTex, sampler toTexSmplr, constant buf& _92)
{
    float2 v = float2(-0.707106769084930419921875, 0.707106769084930419921875);
    v /= float2(abs(v.x) + abs(v.y));
    float d = (v.x * 0.5) + (v.y * 0.5);
    float m = 1.0 - smoothstep(-0.100000001490116119384765625, 0.0, ((v.x * uv.x) + (v.y * uv.y)) - ((d - 0.5) + (_92.progress * 1.10000002384185791015625)));
    float2 param = ((uv - float2(0.5)) * (1.0 - m)) + float2(0.5);
    float2 param_1 = ((uv - float2(0.5)) * m) + float2(0.5);
    return mix(getFromColor(param, fromTex, fromTexSmplr), getToColor(param_1, toTex, toTexSmplr), float4(m));
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _92 [[buffer(0)]], texture2d<float> fromTex [[texture(0)]], texture2d<float> toTex [[texture(1)]], sampler fromTexSmplr [[sampler(0)]], sampler toTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float2 param = float2(in.qt_TexCoord0.x, 1.0 - in.qt_TexCoord0.y);
    out.fragColor = transition(param, fromTex, fromTexSmplr, toTex, toTexSmplr, _92) * _92.qt_Opacity;
    return out;
}

