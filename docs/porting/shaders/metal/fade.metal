#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct buf
{
    float4x4 qt_Matrix;
    float qt_Opacity;
    float progress;
};

struct main0_out
{
    float4 fragColor [[color(0)]];
};

struct main0_in
{
    float2 qt_TexCoord0 [[user(locn0)]];
};

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _13 [[buffer(0)]], texture2d<float> fromTex [[texture(0)]], texture2d<float> toTex [[texture(1)]], sampler fromTexSmplr [[sampler(0)]], sampler toTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float4 _22;
    if (_13.progress < 0.5)
    {
        _22 = fromTex.sample(fromTexSmplr, in.qt_TexCoord0) * (1.0 - (2.0 * _13.progress));
    }
    else
    {
        _22 = toTex.sample(toTexSmplr, in.qt_TexCoord0) * ((2.0 * _13.progress) - 1.0);
    }
    float4 color = _22;
    out.fragColor = color * _13.qt_Opacity;
    return out;
}

