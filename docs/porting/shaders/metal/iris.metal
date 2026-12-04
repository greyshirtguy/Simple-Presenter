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

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _22 [[buffer(0)]], texture2d<float> toTex [[texture(0)]], texture2d<float> fromTex [[texture(1)]], sampler toTexSmplr [[sampler(0)]], sampler fromTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float fromMiddle = length(in.qt_TexCoord0 - float2(0.5));
    float opened = _22.progress * 0.769999980926513671875;
    float outside = smoothstep(opened - 0.0500000007450580596923828125, opened, fromMiddle);
    if (_22.progress <= 0.0)
    {
        outside = 1.0;
    }
    out.fragColor = mix(toTex.sample(toTexSmplr, in.qt_TexCoord0), fromTex.sample(fromTexSmplr, in.qt_TexCoord0), float4(outside)) * _22.qt_Opacity;
    return out;
}

