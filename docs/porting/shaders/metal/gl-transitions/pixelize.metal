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
float4 transition(thread const float2& uv, constant buf& _25, thread float& dist, thread float2& squareSize, texture2d<float> fromTex, sampler fromTexSmplr, texture2d<float> toTex, sampler toTexSmplr)
{
    float2 _92;
    if (dist > 0.0)
    {
        _92 = (floor(uv / squareSize) + float2(0.5)) * squareSize;
    }
    else
    {
        _92 = uv;
    }
    float2 p = _92;
    float2 param = p;
    float2 param_1 = p;
    return mix(getFromColor(param, fromTex, fromTexSmplr), getToColor(param_1, toTex, toTexSmplr), float4(_25.progress));
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _25 [[buffer(0)]], texture2d<float> fromTex [[texture(0)]], texture2d<float> toTex [[texture(1)]], sampler fromTexSmplr [[sampler(0)]], sampler toTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float d = fast::min(_25.progress, 1.0 - _25.progress);
    float dist;
    float _40;
    float2 squareSize;
    if (true)
    {
        _40 = ceil(d * 50.0) / 50.0;
    }
    else
    {
        _40 = d;
    }
    dist = _40;
    squareSize = float2(2.0 * dist) / float2(20.0);
    float2 param = float2(in.qt_TexCoord0.x, 1.0 - in.qt_TexCoord0.y);
    out.fragColor = transition(param, _25, dist, squareSize, fromTex, fromTexSmplr, toTex, toTexSmplr) * _25.qt_Opacity;
    return out;
}

