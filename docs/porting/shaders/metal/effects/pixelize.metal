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
    float block = fast::max(1.0, (_15.values.x * 64.0) * perPixel(_15));
    float2 middle = ((floor((in.qt_TexCoord0 * _15.size) / float2(block)) + float2(0.5)) * block) / _15.size;
    out.fragColor = source.sample(sourceSmplr, fast::clamp(middle, float2(0.0), float2(1.0))) * _15.qt_Opacity;
    return out;
}

