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
    float4 _37;
    if (c.w > 0.0)
    {
        _37 = float4(c.xyz / float3(c.w), c.w);
    }
    else
    {
        _37 = float4(0.0);
    }
    return _37;
}

static inline __attribute__((always_inline))
float aspect(constant buf& _85)
{
    float _93;
    if (_85.size.y > 0.0)
    {
        _93 = _85.size.x / _85.size.y;
    }
    else
    {
        _93 = 1.0;
    }
    return _93;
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

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _85 [[buffer(0)]], texture2d<float> source [[texture(0)]], sampler sourceSmplr [[sampler(0)]])
{
    main0_out out = {};
    float4 param = source.sample(sourceSmplr, in.qt_TexCoord0);
    float4 c = straight(param);
    float2 off = (in.qt_TexCoord0 - float2(0.5)) * float2(aspect(_85), 1.0);
    float glow = 0.0;
    for (int layer = 0; layer < 4; layer++)
    {
        float n = float(layer);
        float depth = fract((n * 0.25) + ((_85.time * _85.values.x) * 0.0199999995529651641845703125));
        float2 p = (off * mix(24.0, 1.5, depth)) + float2(n * 7.30000019073486328125);
        float2 cell = floor(p);
        float2 param_1 = cell + float2(1.7000000476837158203125);
        float2 param_2 = cell + float2(3.099999904632568359375);
        float2 at = (float2(hash(param_1), hash(param_2)) - float2(0.5)) * 0.699999988079071044921875;
        float star = 1.0 - smoothstep(0.0, 0.02999999932944774627685546875 + (0.070000000298023223876953125 * depth), length((fract(p) - float2(0.5)) - at));
        float2 param_3 = cell;
        glow += (((star * step(0.64999997615814208984375, hash(param_3))) * depth) * (1.0 - smoothstep(0.85000002384185791015625, 1.0, depth)));
    }
    float3 rgb = mix(c.xyz, (c.xyz * 0.3499999940395355224609375) + float3(glow), float3(fast::clamp(_85.values.y, 0.0, 1.0)));
    float3 param_4 = rgb;
    float param_5 = fast::max(c.w, fast::clamp(glow * _85.values.y, 0.0, 1.0));
    out.fragColor = premultiplied(param_4, param_5) * _85.qt_Opacity;
    return out;
}

