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
float aspect(constant buf& _15)
{
    float _27;
    if (_15.size.y > 0.0)
    {
        _27 = _15.size.x / _15.size.y;
    }
    else
    {
        _27 = 1.0;
    }
    return _27;
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _15 [[buffer(0)]], texture2d<float> source [[texture(0)]], sampler sourceSmplr [[sampler(0)]])
{
    main0_out out = {};
    float2 stretch = float2(aspect(_15), 1.0);
    float2 off = (in.qt_TexCoord0 - float2(0.5)) * stretch;
    float r = length(off);
    float2 uv = in.qt_TexCoord0;
    if (r < 0.4000000059604644775390625)
    {
        float grow = mix(1.0 / fast::max(_15.values.x, 1.0), 1.0, (r / 0.4000000059604644775390625) * (r / 0.4000000059604644775390625));
        uv = float2(0.5) + ((off * grow) / stretch);
    }
    out.fragColor = source.sample(sourceSmplr, uv) * _15.qt_Opacity;
    return out;
}

