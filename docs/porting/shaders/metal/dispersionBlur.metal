#pragma clang diagnostic ignored "-Wmissing-prototypes"

#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct buf
{
    float4x4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float4 options;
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
float4 dispersed(texture2d<float> tex, sampler texSmplr, thread const float& spread, constant buf& _48, thread float2& qt_TexCoord0)
{
    float4 sum = float4(0.0);
    for (int i = 0; i < 10; i++)
    {
        float out_ = sqrt(float(i) / 10.0) * spread;
        float angle = float(i) * _48.options.y;
        sum += tex.sample(texSmplr, (qt_TexCoord0 + (float2(cos(angle), sin(angle)) * out_)));
    }
    return sum / float4(10.0);
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _48 [[buffer(0)]], texture2d<float> fromTex [[texture(0)]], texture2d<float> toTex [[texture(1)]], sampler fromTexSmplr [[sampler(0)]], sampler toTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float spread = _48.options.x * (1.0 - abs((2.0 * _48.progress) - 1.0));
    float param = spread;
    float param_1 = spread;
    out.fragColor = mix(dispersed(fromTex, fromTexSmplr, param, _48, in.qt_TexCoord0), dispersed(toTex, toTexSmplr, param_1, _48, in.qt_TexCoord0), float4(_48.progress)) * _48.qt_Opacity;
    return out;
}

