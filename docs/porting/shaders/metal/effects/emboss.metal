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
    float4 _32;
    if (c.w > 0.0)
    {
        _32 = float4(c.xyz / float3(c.w), c.w);
    }
    else
    {
        _32 = float4(0.0);
    }
    return _32;
}

static inline __attribute__((always_inline))
float luma(thread const float3& c)
{
    return dot(c, float3(0.2989999949932098388671875, 0.58700001239776611328125, 0.114000000059604644775390625));
}

static inline __attribute__((always_inline))
float4 premultiplied(thread const float3& rgb, thread const float& a)
{
    return float4(fast::clamp(rgb, float3(0.0), float3(1.0)) * a, a);
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _90 [[buffer(0)]], texture2d<float> source [[texture(0)]], sampler sourceSmplr [[sampler(0)]])
{
    main0_out out = {};
    float4 c = source.sample(sourceSmplr, in.qt_TexCoord0);
    float2 from = float2(_90.values.x - 0.5, _90.values.y - 0.5);
    float2 _109;
    if (length(from) > 0.001000000047497451305389404296875)
    {
        _109 = fast::normalize(from);
    }
    else
    {
        _109 = float2(-0.707099974155426025390625, 0.707099974155426025390625);
    }
    float2 _step = (_109 * 1.5) / _90.size;
    float4 param = source.sample(sourceSmplr, (in.qt_TexCoord0 + _step));
    float3 param_1 = straight(param).xyz;
    float4 param_2 = source.sample(sourceSmplr, (in.qt_TexCoord0 - _step));
    float3 param_3 = straight(param_2).xyz;
    float relief = luma(param_1) - luma(param_3);
    float3 param_4 = float3(0.5 + (relief * 2.0));
    float param_5 = c.w;
    out.fragColor = premultiplied(param_4, param_5) * _90.qt_Opacity;
    return out;
}

