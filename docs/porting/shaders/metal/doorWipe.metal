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

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _26 [[buffer(0)]], texture2d<float> toTex [[texture(0)]], texture2d<float> fromTex [[texture(1)]], sampler toTexSmplr [[sampler(0)]], sampler fromTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float fromMiddle = abs(in.qt_TexCoord0.x - 0.5);
    float softness = fast::min(0.0599999986588954925537109375, _26.progress * 0.300000011920928955078125);
    float opened = _26.progress * (0.5 + softness);
    float shut = smoothstep(opened - softness, opened, fromMiddle);
    if (_26.progress <= 0.0)
    {
        shut = 1.0;
    }
    out.fragColor = mix(toTex.sample(toTexSmplr, in.qt_TexCoord0), fromTex.sample(fromTexSmplr, in.qt_TexCoord0), float4(shut)) * _26.qt_Opacity;
    return out;
}

