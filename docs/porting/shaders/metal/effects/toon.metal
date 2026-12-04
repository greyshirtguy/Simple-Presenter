#pragma clang diagnostic ignored "-Wmissing-prototypes"

#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct buf
{
    float4x4 qt_Matrix;
    float qt_Opacity;
    float time;
    float2 size;
    float4 values;
    float4 more;
    float4 color1;
    float4 color2;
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
float4 straight(thread const float4& c)
{
    float4 _38;
    if (c.w > 0.0)
    {
        _38 = float4(c.xyz / float3(c.w), c.w);
    }
    else
    {
        _38 = float4(0.0);
    }
    return _38;
}

static inline __attribute__((always_inline))
float luma(thread const float3& c)
{
    return dot(c, float3(0.2989999949932098388671875, 0.58700001239776611328125, 0.114000000059604644775390625));
}

static inline __attribute__((always_inline))
float at(thread const float2& offset, texture2d<float> source, sampler sourceSmplr, thread float2& qt_TexCoord0, constant buf& _92)
{
    float3 param = source.sample(sourceSmplr, (qt_TexCoord0 + (offset / _92.size))).xyz;
    return luma(param);
}

static inline __attribute__((always_inline))
float4 premultiplied(thread const float3& rgb, thread const float& a)
{
    return float4(fast::clamp(rgb, float3(0.0), float3(1.0)) * a, a);
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _92 [[buffer(0)]], texture2d<float> source [[texture(0)]], sampler sourceSmplr [[sampler(0)]])
{
    main0_out out = {};
    float4 param = source.sample(sourceSmplr, in.qt_TexCoord0);
    float4 c = straight(param);
    float levels = fast::max(1.0, floor(_92.values.x + 0.5));
    float3 flat_ = floor((c.xyz * levels) + float3(0.5)) / float3(levels);
    float3 param_1 = flat_;
    flat_ = mix(float3(luma(param_1)), flat_, float3(0.5 + _92.values.y));
    float2 param_2 = float2(1.0, 0.0);
    float2 param_3 = float2(-1.0, 0.0);
    float gx = at(param_2, source, sourceSmplr, in.qt_TexCoord0, _92) - at(param_3, source, sourceSmplr, in.qt_TexCoord0, _92);
    float2 param_4 = float2(0.0, 1.0);
    float2 param_5 = float2(0.0, -1.0);
    float gy = at(param_4, source, sourceSmplr, in.qt_TexCoord0, _92) - at(param_5, source, sourceSmplr, in.qt_TexCoord0, _92);
    float outline = smoothstep(0.1500000059604644775390625, 0.300000011920928955078125, length(float2(gx, gy)));
    float3 param_6 = flat_ * (1.0 - outline);
    float param_7 = c.w;
    out.fragColor = premultiplied(param_6, param_7) * _92.qt_Opacity;
    return out;
}

