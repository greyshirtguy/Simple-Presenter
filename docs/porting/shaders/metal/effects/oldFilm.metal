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
float hash(thread const float2& p)
{
    return fract(sin(dot(p, float2(127.09999847412109375, 311.70001220703125))) * 43758.546875);
}

static inline __attribute__((always_inline))
float4 inside(thread const float2& uv, texture2d<float> source, sampler sourceSmplr)
{
    bool _104 = uv.x < 0.0;
    bool _111;
    if (!_104)
    {
        _111 = uv.y < 0.0;
    }
    else
    {
        _111 = _104;
    }
    bool _118;
    if (!_111)
    {
        _118 = uv.x > 1.0;
    }
    else
    {
        _118 = _111;
    }
    bool _125;
    if (!_118)
    {
        _125 = uv.y > 1.0;
    }
    else
    {
        _125 = _118;
    }
    float4 _126;
    if (_125)
    {
        _126 = float4(0.0);
    }
    else
    {
        _126 = source.sample(sourceSmplr, uv);
    }
    return _126;
}

static inline __attribute__((always_inline))
float4 straight(thread const float4& c)
{
    float4 _41;
    if (c.w > 0.0)
    {
        _41 = float4(c.xyz / float3(c.w), c.w);
    }
    else
    {
        _41 = float4(0.0);
    }
    return _41;
}

static inline __attribute__((always_inline))
float perPixel(constant buf& _89)
{
    return fast::max(_89.size.y, 1.0) / 1080.0;
}

static inline __attribute__((always_inline))
float4 premultiplied(thread const float3& rgb, thread const float& a)
{
    return float4(fast::clamp(rgb, float3(0.0), float3(1.0)) * a, a);
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _89 [[buffer(0)]], texture2d<float> source [[texture(0)]], sampler sourceSmplr [[sampler(0)]])
{
    main0_out out = {};
    float frame = floor(_89.time * (4.0 + (_89.more.x * 20.0)));
    float2 param = float2(frame, 1.0);
    float2 uv = in.qt_TexCoord0 + float2(0.0, ((hash(param) - 0.5) * _89.more.y) * 0.300000011920928955078125);
    float2 param_1 = uv;
    float4 param_2 = inside(param_1, source, sourceSmplr);
    float4 c = straight(param_2);
    float3 brown = float3(dot(c.xyz, float3(0.39300000667572021484375, 0.768999993801116943359375, 0.18899999558925628662109375)), dot(c.xyz, float3(0.3490000069141387939453125, 0.68599998950958251953125, 0.16799999773502349853515625)), dot(c.xyz, float3(0.272000014781951904296875, 0.533999979496002197265625, 0.13099999725818634033203125)));
    float3 rgb = mix(c.xyz, brown, float3(_89.values.x));
    float2 param_3 = float2(frame, 7.0);
    rgb *= (1.0 + ((hash(param_3) - 0.5) * 0.25));
    float2 param_4 = (in.qt_TexCoord0 * _89.size) + float2(frame);
    rgb += float3(((hash(param_4) - 0.5) * _89.values.y) * 0.4000000059604644775390625);
    for (int i = 0; i < 3; i++)
    {
        float n = float(i);
        float2 param_5 = float2(frame, n + 9.0);
        if (hash(param_5) < (_89.values.z * 0.60000002384185791015625))
        {
            float2 param_6 = float2((frame * 0.12999999523162841796875) + n, 3.0);
            float x = hash(param_6);
            float across = (abs(in.qt_TexCoord0.x - x) * _89.size.x) / perPixel(_89);
            rgb = mix(rgb, float3(0.85000002384185791015625), float3((1.0 - smoothstep(0.0, 1.5, across)) * 0.699999988079071044921875));
        }
    }
    rgb *= (1.0 - (_89.values.w * smoothstep(0.3499999940395355224609375, 0.89999997615814208984375, length(in.qt_TexCoord0 - float2(0.5)) * 1.35000002384185791015625)));
    float3 param_7 = rgb;
    float param_8 = c.w;
    out.fragColor = premultiplied(param_7, param_8) * _89.qt_Opacity;
    return out;
}

