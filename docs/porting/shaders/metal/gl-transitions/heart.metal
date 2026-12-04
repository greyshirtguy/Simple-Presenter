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
float inHeart(thread const float2& p, thread const float2& center, thread const float& size)
{
    if (size == 0.0)
    {
        return 0.0;
    }
    float2 o = (p - center) / float2(1.60000002384185791015625 * size);
    float a = ((o.x * o.x) + (o.y * o.y)) - 0.300000011920928955078125;
    return step((a * a) * a, (((o.x * o.x) * o.y) * o.y) * o.y);
}

static inline __attribute__((always_inline))
float4 transition(thread const float2& uv, texture2d<float> fromTex, sampler fromTexSmplr, texture2d<float> toTex, sampler toTexSmplr, constant buf& _120)
{
    float2 param = uv;
    float2 param_1 = uv;
    float2 param_2 = uv;
    float2 param_3 = float2(0.5, 0.4000000059604644775390625);
    float param_4 = _120.progress;
    return mix(getFromColor(param, fromTex, fromTexSmplr), getToColor(param_1, toTex, toTexSmplr), float4(inHeart(param_2, param_3, param_4)));
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _120 [[buffer(0)]], texture2d<float> fromTex [[texture(0)]], texture2d<float> toTex [[texture(1)]], sampler fromTexSmplr [[sampler(0)]], sampler toTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float2 param = float2(in.qt_TexCoord0.x, 1.0 - in.qt_TexCoord0.y);
    out.fragColor = transition(param, fromTex, fromTexSmplr, toTex, toTexSmplr, _120) * _120.qt_Opacity;
    return out;
}

