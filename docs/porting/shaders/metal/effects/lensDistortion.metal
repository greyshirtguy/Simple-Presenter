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
float4 inside(thread const float2& uv, texture2d<float> source, sampler sourceSmplr)
{
    bool _48 = uv.x < 0.0;
    bool _55;
    if (!_48)
    {
        _55 = uv.y < 0.0;
    }
    else
    {
        _55 = _48;
    }
    bool _62;
    if (!_55)
    {
        _62 = uv.x > 1.0;
    }
    else
    {
        _62 = _55;
    }
    bool _69;
    if (!_62)
    {
        _69 = uv.y > 1.0;
    }
    else
    {
        _69 = _62;
    }
    float4 _71;
    if (_69)
    {
        _71 = float4(0.0);
    }
    else
    {
        _71 = source.sample(sourceSmplr, uv);
    }
    return _71;
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _20 [[buffer(0)]], texture2d<float> source [[texture(0)]], sampler sourceSmplr [[sampler(0)]])
{
    main0_out out = {};
    float2 stretch = float2(aspect(_20), 1.0);
    float2 off = in.qt_TexCoord0 - float2(0.5);
    float far = dot(off * stretch, off * stretch);
    float bow = _20.values.x * 0.25;
    float2 base = float2(0.5) + ((off * (1.0 + (bow * far))) / float2(1.0 + (bow * 0.5)));
    float2 fringe = (off * _20.values.y) * 0.01200000010430812835693359375;
    float2 param = base + fringe;
    float4 red = inside(param, source, sourceSmplr);
    float2 param_1 = base;
    float4 green = inside(param_1, source, sourceSmplr);
    float2 param_2 = base - fringe;
    float4 blue = inside(param_2, source, sourceSmplr);
    out.fragColor = float4(red.x, green.y, blue.z, fast::max(green.w, fast::max(red.w, blue.w))) * _20.qt_Opacity;
    return out;
}

