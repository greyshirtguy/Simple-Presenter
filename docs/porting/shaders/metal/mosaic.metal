#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct buf
{
    float4x4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float2 resolution;
};

struct main0_out
{
    float4 fragColor [[color(0)]];
};

struct main0_in
{
    float2 qt_TexCoord0 [[user(locn0)]];
};

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _14 [[buffer(0)]], texture2d<float> fromTex [[texture(0)]], texture2d<float> toTex [[texture(1)]], sampler fromTexSmplr [[sampler(0)]], sampler toTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float2 size = _14.resolution;
    float squares = mix(1.0, size.x / 8.0, 1.0 - abs((2.0 * _14.progress) - 1.0));
    float2 middle = floor(size / float2(2.0));
    float2 pixel = in.qt_TexCoord0 * size;
    float2 uv = (middle + ((floor((pixel - middle) / float2(squares)) + float2(0.5)) * squares)) / size;
    out.fragColor = mix(fromTex.sample(fromTexSmplr, uv), toTex.sample(toTexSmplr, uv), float4(_14.progress)) * _14.qt_Opacity;
    return out;
}

