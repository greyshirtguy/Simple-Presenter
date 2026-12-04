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
    float wide = aspect(_69);
    float2 p = in.qt_TexCoord0 * float2(wide, 1.0);
    float t = _69.time * (0.1500000059604644775390625 + (_69.values.y * 1.5));
    float field = 0.0;
    float3 tint = float3(0.0);
    for (int i = 0; i < 5; i++)
    {
        float n = float(i);
        float2 centre = float2(wide * (0.5 + (0.4199999868869781494140625 * sin((t * (0.310000002384185791015625 + (0.070000000298023223876953125 * n))) + (n * 1.7000000476837158203125)))), 0.5 + (0.4199999868869781494140625 * cos((t * (0.23000000417232513427734375 + (0.0500000007450580596923828125 * n))) + (n * 2.2999999523162841796875))));
        float2 off = p - centre;
        float weight = exp((-dot(off, off)) * 7.0);
        field += weight;
        tint += ((float3(0.5) + (cos((float3(n / 5.0) + float3(0.0, 0.3300000131130218505859375, 0.670000016689300537109375)) * 6.283185482025146484375) * 0.5)) * weight);
    }
    tint /= float3(fast::max(field, 9.9999997473787516355514526367188e-05));
    float amount = fast::clamp(field, 0.0, 1.0) * _69.values.x;
    float3 param_1 = mix(c.xyz, ((c.xyz * tint) * 1.39999997615814208984375) + (tint * 0.20000000298023223876953125), float3(amount));
    float param_2 = c.w;
    out.fragColor = premultiplied(param_1, param_2) * _69.qt_Opacity;
    return out;
}

