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

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _81 [[buffer(0)]], texture2d<float> source [[texture(0)]], sampler sourceSmplr [[sampler(0)]])
{
    main0_out out = {};
    float4 param = source.sample(sourceSmplr, in.qt_TexCoord0);
    float4 c = straight(param);
    float away = distance(c.xyz, _81.color1.xyz) / 1.73205077648162841796875;
    float changed = 1.0 - smoothstep(_81.values.x * 0.5, _81.values.x, away);
    float3 swapped = fast::clamp(_81.color2.xyz + (c.xyz - _81.color1.xyz), float3(0.0), float3(1.0));
    float3 param_1 = mix(c.xyz, swapped, float3(changed));
    float param_2 = c.w;
    out.fragColor = premultiplied(param_1, param_2) * _81.qt_Opacity;
    return out;
}

