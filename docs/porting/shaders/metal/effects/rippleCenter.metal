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
    float2 _61;
    if (r > 9.9999997473787516355514526367188e-05)
    {
        _61 = ((off / float2(r)) * sin((r * 60.0) - ((_15.time * _15.values.x) * 6.0))) * 0.006000000052154064178466796875;
    }
    else
    {
        _61 = float2(0.0);
    }
    float2 push = _61;
    out.fragColor = source.sample(sourceSmplr, (in.qt_TexCoord0 + (push / stretch))) * _15.qt_Opacity;
    return out;
}

