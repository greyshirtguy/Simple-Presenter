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
float4 inside(thread const float2& uv, texture2d<float> source, sampler sourceSmplr)
{
    bool _89 = uv.x < 0.0;
    bool _96;
    if (!_89)
    {
        _96 = uv.y < 0.0;
    }
    else
    {
        _96 = _89;
    }
    bool _103;
    if (!_96)
    {
        _103 = uv.x > 1.0;
    }
    else
    {
        _103 = _96;
    }
    bool _110;
    if (!_103)
    {
        _110 = uv.y > 1.0;
    }
    else
    {
        _110 = _103;
    }
    float4 _111;
    if (_110)
    {
        _111 = float4(0.0);
    }
    else
    {
        _111 = source.sample(sourceSmplr, uv);
    }
    return _111;
}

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
float perPixel(constant buf& _74)
{
    return fast::max(_74.size.y, 1.0) / 1080.0;
}

static inline __attribute__((always_inline))
float4 premultiplied(thread const float3& rgb, thread const float& a)
{
    return float4(fast::clamp(rgb, float3(0.0), float3(1.0)) * a, a);
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _74 [[buffer(0)]], texture2d<float> source [[texture(0)]], sampler sourceSmplr [[sampler(0)]])
{
    main0_out out = {};
    float2 centred = (in.qt_TexCoord0 * 2.0) - float2(1.0);
    centred *= (1.0 + (0.039999999105930328369140625 * dot(centred.yx, centred.yx)));
    float2 uv = (centred * 0.5) + float2(0.5);
    float2 param = uv;
    float4 param_1 = inside(param, source, sourceSmplr);
    float4 c = straight(param_1);
    float stripeSize = fast::max(_74.values.y * perPixel(_74), 1.0);
    float2 px = uv * _74.size;
    float stripe = mod(floor(px.x / stripeSize), 3.0);
    float3 _179;
    if (stripe < 0.5)
    {
        _179 = float3(1.0, 0.25, 0.25);
    }
    else
    {
        _179 = select(float3(0.25, 0.25, 1.0), float3(0.25, 1.0, 0.25), bool3(stripe < 1.5));
    }
    float3 mask = _179;
    float line = 0.60000002384185791015625 + (0.4000000059604644775390625 * sin((px.y / stripeSize) * 3.1415927410125732421875));
    float3 param_2 = (((c.xyz * mask) * line) * _74.values.x) * 1.25;
    float param_3 = c.w;
    out.fragColor = premultiplied(param_2, param_3) * _74.qt_Opacity;
    return out;
}

