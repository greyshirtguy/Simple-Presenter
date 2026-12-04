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
    float out_ = length(in.qt_TexCoord0 - float2(0.5)) * 2.0;
    float edge = fast::clamp((out_ - (1.0 - _15.values.y)) / 0.60000002384185791015625, 0.0, 1.0);
    float reach = ((_15.values.x * 24.0) * perPixel(_15)) * edge;
    float4 sum = float4(0.0);
    for (int i = 0; i < 16; i++)
    {
        float angle = float(i) * 2.3999631404876708984375;
        float r = reach * sqrt((float(i) + 0.5) / 16.0);
        sum += source.sample(sourceSmplr, (in.qt_TexCoord0 + ((float2(cos(angle), sin(angle)) * r) / _15.size)));
    }
    out.fragColor = (sum / float4(16.0)) * _15.qt_Opacity;
    return out;
}

