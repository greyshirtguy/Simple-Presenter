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

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _156 [[buffer(0)]], texture2d<float> source [[texture(0)]], sampler sourceSmplr [[sampler(0)]])
{
    main0_out out = {};
    float4 param = source.sample(sourceSmplr, in.qt_TexCoord0);
    float4 c = straight(param);
    float3 param_1 = c.xyz;
    float t = luma(param_1);
    float3 _96;
    if (t < 0.25)
    {
        _96 = mix(float3(0.0, 0.0, 0.1500000059604644775390625), float3(0.25, 0.0, 0.800000011920928955078125), float3(t / 0.25));
    }
    else
    {
        float3 _111;
        if (t < 0.5)
        {
            _111 = mix(float3(0.25, 0.0, 0.800000011920928955078125), float3(0.89999997615814208984375, 0.0, 0.300000011920928955078125), float3((t - 0.25) / 0.25));
        }
        else
        {
            float3 _126;
            if (t < 0.75)
            {
                _126 = mix(float3(0.89999997615814208984375, 0.0, 0.300000011920928955078125), float3(1.0, 0.800000011920928955078125, 0.0), float3((t - 0.5) / 0.25));
            }
            else
            {
                _126 = mix(float3(1.0, 0.800000011920928955078125, 0.0), float3(1.0), float3((t - 0.75) / 0.25));
            }
            _111 = _126;
        }
        _96 = _111;
    }
    float3 heat = _96;
    float3 param_2 = heat;
    float param_3 = c.w;
    out.fragColor = premultiplied(param_2, param_3) * _156.qt_Opacity;
    return out;
}

