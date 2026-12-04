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
float perPixel(constant buf& _15)
{
    return fast::max(_15.size.y, 1.0) / 1080.0;
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _15 [[buffer(0)]], texture2d<float> source [[texture(0)]], sampler sourceSmplr [[sampler(0)]])
{
    main0_out out = {};
    float cells = fast::max(1.0, _15.values.x);
    float2 local = fract(in.qt_TexCoord0 * cells);
    float2 px = (local * _15.size) / float2(cells);
    float2 tile = _15.size / float2(cells);
    float half_ = (_15.values.y * perPixel(_15)) * 0.5;
    bool _72 = px.x < half_;
    bool _80;
    if (!_72)
    {
        _80 = px.y < half_;
    }
    else
    {
        _80 = _72;
    }
    bool _91;
    if (!_80)
    {
        _91 = px.x > (tile.x - half_);
    }
    else
    {
        _91 = _80;
    }
    bool _102;
    if (!_91)
    {
        _102 = px.y > (tile.y - half_);
    }
    else
    {
        _102 = _91;
    }
    bool line = _102;
    float4 _107;
    if (line)
    {
        _107 = float4(0.0, 0.0, 0.0, 1.0);
    }
    else
    {
        _107 = source.sample(sourceSmplr, local);
    }
    out.fragColor = _107 * _15.qt_Opacity;
    return out;
}

