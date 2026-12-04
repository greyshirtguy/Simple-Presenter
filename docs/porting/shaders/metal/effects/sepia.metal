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
    float4 _28;
    if (c.w > 0.0)
    {
        _28 = float4(c.xyz / float3(c.w), c.w);
    }
    else
    {
        _28 = float4(0.0);
    }
    return _28;
}

static inline __attribute__((always_inline))
float4 premultiplied(thread const float3& rgb, thread const float& a)
{
    return float4(fast::clamp(rgb, float3(0.0), float3(1.0)) * a, a);
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _109 [[buffer(0)]], texture2d<float> source [[texture(0)]], sampler sourceSmplr [[sampler(0)]])
{
    main0_out out = {};
    float4 param = source.sample(sourceSmplr, in.qt_TexCoord0);
    float4 c = straight(param);
    float3 brown = float3(dot(c.xyz, float3(0.39300000667572021484375, 0.768999993801116943359375, 0.18899999558925628662109375)), dot(c.xyz, float3(0.3490000069141387939453125, 0.68599998950958251953125, 0.16799999773502349853515625)), dot(c.xyz, float3(0.272000014781951904296875, 0.533999979496002197265625, 0.13099999725818634033203125)));
    float3 param_1 = brown;
    float param_2 = c.w;
    out.fragColor = premultiplied(param_1, param_2) * _109.qt_Opacity;
    return out;
}

