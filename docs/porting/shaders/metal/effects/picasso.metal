#pragma clang diagnostic ignored "-Wmissing-prototypes"

#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

// Implementation of the GLSL mod() function, which is slightly different than Metal fmod()
template<typename Tx, typename Ty>
inline Tx mod(Tx x, Ty y)
{
    return x - y * floor(x / y);
}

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
float aspect(constant buf& _92)
{
    float _100;
    if (_92.size.y > 0.0)
    {
        _100 = _92.size.x / _92.size.y;
    }
    else
    {
        _100 = 1.0;
    }
    return _100;
}

static inline __attribute__((always_inline))
float hash(thread const float2& p)
{
    return fract(sin(dot(p, float2(127.09999847412109375, 311.70001220703125))) * 43758.546875);
}

static inline __attribute__((always_inline))
float2 seedOf(thread const float2& cell, constant buf& _92)
{
    float2 param = cell;
    float2 param_1 = cell + float2(17.299999237060546875);
    float2 rand = float2(hash(param), hash(param_1));
    return (cell + float2(0.5)) + (sin(float2((_92.time * _92.values.x) * 2.0) + (rand * 6.283185482025146484375)) * 0.4000000059604644775390625);
}

static inline __attribute__((always_inline))
float2 mirrored(thread const float2& uv)
{
    return float2(1.0) - abs(float2(1.0) - mod(uv, float2(2.0)));
}

static inline __attribute__((always_inline))
float4 straight(thread const float4& c)
{
    float4 _44;
    if (c.w > 0.0)
    {
        _44 = float4(c.xyz / float3(c.w), c.w);
    }
    else
    {
        _44 = float4(0.0);
    }
    return _44;
}

static inline __attribute__((always_inline))
float4 premultiplied(thread const float3& rgb, thread const float& a)
{
    return float4(fast::clamp(rgb, float3(0.0), float3(1.0)) * a, a);
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _92 [[buffer(0)]], texture2d<float> source [[texture(0)]], sampler sourceSmplr [[sampler(0)]])
{
    main0_out out = {};
    float2 p = (in.qt_TexCoord0 * float2(aspect(_92), 1.0)) * 9.0;
    float2 base = floor(p);
    float nearest = 10.0;
    float second = 10.0;
    float2 owner = base;
    for (int y = -1; y <= 1; y++)
    {
        for (int x = -1; x <= 1; x++)
        {
            float2 cell = base + float2(float(x), float(y));
            float2 param = cell;
            float d = distance(p, seedOf(param, _92));
            if (d < nearest)
            {
                second = nearest;
                nearest = d;
                owner = cell;
            }
            else
            {
                if (d < second)
                {
                    second = d;
                }
            }
        }
    }
    float2 param_1 = owner + float2(3.099999904632568359375);
    float2 param_2 = owner + float2(5.69999980926513671875);
    float2 shift = (float2(hash(param_1), hash(param_2)) - float2(0.5)) * 0.0500000007450580596923828125;
    float2 param_3 = in.qt_TexCoord0 + shift;
    float4 param_4 = source.sample(sourceSmplr, mirrored(param_3));
    float4 c = straight(param_4);
    float edge = smoothstep(0.0, 0.07999999821186065673828125, second - nearest);
    float3 param_5 = c.xyz * (0.699999988079071044921875 + (0.300000011920928955078125 * edge));
    float param_6 = c.w;
    out.fragColor = premultiplied(param_5, param_6) * _92.qt_Opacity;
    return out;
}

