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
float aspect(constant buf& _20)
{
    float _32;
    if (_20.size.y > 0.0)
    {
        _32 = _20.size.x / _20.size.y;
    }
    else
    {
        _32 = 1.0;
    }
    return _32;
}

static inline __attribute__((always_inline))
float2 mirrored(thread const float2& uv)
{
    return float2(1.0) - abs(float2(1.0) - mod(uv, float2(2.0)));
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _20 [[buffer(0)]], texture2d<float> source [[texture(0)]], sampler sourceSmplr [[sampler(0)]])
{
    main0_out out = {};
    float2 stretch = float2(aspect(_20), 1.0);
    float2 centre = float2(0.5) + (float2(_20.values.z, _20.values.w) * 0.5);
    float2 off = (in.qt_TexCoord0 - centre) * stretch;
    float slice = 6.283185482025146484375 / fast::max(2.0, floor(_20.values.y + 0.5));
    float angle = mod(precise::atan2(off.y, off.x) - ((_20.time * _20.values.x) * 0.699999988079071044921875), slice);
    angle = abs(angle - (slice * 0.5));
    float reach = length(off) * (1.39999997615814208984375 + (0.25 * sin((_20.time * _20.values.x) * 1.2999999523162841796875)));
    float2 uv = centre + ((float2(cos(angle), sin(angle)) * reach) / stretch);
    float2 param = uv;
    out.fragColor = source.sample(sourceSmplr, mirrored(param)) * _20.qt_Opacity;
    return out;
}

