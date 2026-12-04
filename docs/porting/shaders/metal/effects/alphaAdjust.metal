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

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _23 [[buffer(0)]], texture2d<float> source [[texture(0)]], sampler sourceSmplr [[sampler(0)]])
{
    main0_out out = {};
    out.fragColor = (source.sample(sourceSmplr, in.qt_TexCoord0) * fast::clamp(_23.values.x, 0.0, 1.0)) * _23.qt_Opacity;
    return out;
}

