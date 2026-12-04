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

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _24 [[buffer(0)]], texture2d<float> source [[texture(0)]], sampler sourceSmplr [[sampler(0)]])
{
    main0_out out = {};
    float2 uv = in.qt_TexCoord0;
    uv.x += (sin((uv.y * 40.0) + ((_24.time * _24.values.x) * 6.0)) * 0.004999999888241291046142578125);
    uv.y += (sin((uv.x * 25.0) + ((_24.time * _24.values.x) * 4.0)) * 0.0030000000260770320892333984375);
    out.fragColor = source.sample(sourceSmplr, uv) * _24.qt_Opacity;
    return out;
}

