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
    float4 _31;
    if (c.w > 0.0)
    {
        _31 = float4(c.xyz / float3(c.w), c.w);
    }
    else
    {
        _31 = float4(0.0);
    }
    return _31;
}

static inline __attribute__((always_inline))
float aspect(constant buf& _69)
{
    float _77;
    if (_69.size.y > 0.0)
    {
        _77 = _69.size.x / _69.size.y;
    }
    else
    {
        _77 = 1.0;
    }
    return _77;
}

static inline __attribute__((always_inline))
float4 premultiplied(thread const float3& rgb, thread const float& a)
{
    return float4(fast::clamp(rgb, float3(0.0), float3(1.0)) * a, a);
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _69 [[buffer(0)]], texture2d<float> source [[texture(0)]], sampler sourceSmplr [[sampler(0)]])
{
    main0_out out = {};
    float4 param = source.sample(sourceSmplr, in.qt_TexCoord0);
    float4 c = straight(param);
    float2 p = (in.qt_TexCoord0 * float2(aspect(_69), 1.0)) * 4.0;
    float t = _69.time * (0.300000011920928955078125 + (_69.values.y * 3.0));
    float v = ((sin(p.x + t) + sin(p.y + (t * 1.2999999523162841796875))) + sin((p.x + p.y) + (t * 0.699999988079071044921875))) + sin((length(p - float2(2.0)) * 2.0) - t);
    float3 plasma = float3(0.5) + (cos(float3(3.1415927410125732421875 * v) + float3(0.0, 2.0940001010894775390625, 4.188000202178955078125)) * 0.5);
    float3 param_1 = mix(c.xyz, plasma, float3(_69.values.x));
    float param_2 = c.w;
    out.fragColor = premultiplied(param_1, param_2) * _69.qt_Opacity;
    return out;
}

