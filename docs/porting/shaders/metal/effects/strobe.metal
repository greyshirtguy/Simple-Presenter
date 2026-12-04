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
    float4 _34;
    if (c.w > 0.0)
    {
        _34 = float4(c.xyz / float3(c.w), c.w);
    }
    else
    {
        _34 = float4(0.0);
    }
    return _34;
}

static inline __attribute__((always_inline))
float hash(thread const float2& p)
{
    return fract(sin(dot(p, float2(127.09999847412109375, 311.70001220703125))) * 43758.546875);
}

static inline __attribute__((always_inline))
float4 premultiplied(thread const float3& rgb, thread const float& a)
{
    return float4(fast::clamp(rgb, float3(0.0), float3(1.0)) * a, a);
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _96 [[buffer(0)]], texture2d<float> source [[texture(0)]], sampler sourceSmplr [[sampler(0)]])
{
    main0_out out = {};
    float4 param = source.sample(sourceSmplr, in.qt_TexCoord0);
    float4 c = straight(param);
    float rate = 0.5 + (_96.values.x * 14.5);
    float beat = floor(_96.time * rate);
    bool _122 = fract(_96.time * rate) < _96.values.y;
    bool _133;
    if (_122)
    {
        float2 param_1 = float2(beat, 2.0);
        _133 = hash(param_1) >= _96.values.w;
    }
    else
    {
        _133 = _122;
    }
    float flash = float(_133);
    float3 param_2 = mix(c.xyz, _96.color1.xyz, float3(flash * fast::clamp(_96.values.z, 0.0, 1.0)));
    float param_3 = c.w;
    out.fragColor = premultiplied(param_2, param_3) * _96.qt_Opacity;
    return out;
}

