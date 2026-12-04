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

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _106 [[buffer(0)]], texture2d<float> source [[texture(0)]], sampler sourceSmplr [[sampler(0)]])
{
    main0_out out = {};
    float4 param = source.sample(sourceSmplr, in.qt_TexCoord0);
    float4 c = straight(param);
    float3 yiq = float3x3(float3(0.2989999949932098388671875, 0.596000015735626220703125, 0.2109999954700469970703125), float3(0.58700001239776611328125, -0.273999989032745361328125, -0.5230000019073486328125), float3(0.114000000059604644775390625, -0.3219999969005584716796875, 0.3120000064373016357421875)) * c.xyz;
    float turn = _106.values.x;
    float3 _126 = yiq;
    float2 _128 = float2x2(float2(cos(turn), sin(turn)), float2(-sin(turn), cos(turn))) * _126.yz;
    yiq.y = _128.x;
    yiq.z = _128.y;
    float3 rgb = float3x3(float3(1.0), float3(0.95599997043609619140625, -0.272000014781951904296875, -1.10599994659423828125), float3(0.620999991893768310546875, -0.647000014781951904296875, 1.70299994945526123046875)) * yiq;
    float3 param_1 = rgb;
    rgb = mix(float3(luma(param_1)), rgb, float3(_106.values.y));
    rgb += float3(_106.values.z);
    rgb = ((rgb - float3(0.5)) * _106.values.w) + float3(0.5);
    float3 param_2 = rgb;
    float param_3 = c.w;
    out.fragColor = premultiplied(param_2, param_3) * _106.qt_Opacity;
    return out;
}

