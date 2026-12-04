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
    float across = fast::max(_15.values.x * perPixel(_15), 2.0);
    float2 p = (in.qt_TexCoord0 * _15.size) / float2(across);
    float4 middles = floor(float4(p, p - float2(0.5, 1.0)) / float4(1.0, 1.73205077648162841796875, 1.0, 1.73205077648162841796875)) + float4(0.5);
    float4 offs = float4(p - (middles.xy * float2(1.0, 1.73205077648162841796875)), p - ((middles.zw + float2(0.5)) * float2(1.0, 1.73205077648162841796875)));
    float2 _101;
    if (dot(offs.xy, offs.xy) < dot(offs.zw, offs.zw))
    {
        _101 = middles.xy * float2(1.0, 1.73205077648162841796875);
    }
    else
    {
        _101 = (middles.zw + float2(0.5)) * float2(1.0, 1.73205077648162841796875);
    }
    float2 middle = _101;
    out.fragColor = source.sample(sourceSmplr, fast::clamp((middle * across) / _15.size, float2(0.0), float2(1.0))) * _15.qt_Opacity;
    return out;
}

