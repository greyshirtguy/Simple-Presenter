#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct buf
{
    float4x4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float ratio;
};

struct main0_out
{
    float4 fragColor [[color(0)]];
};

struct main0_in
{
    float2 qt_TexCoord0 [[user(locn0)]];
};

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _20 [[buffer(0)]], texture2d<float> fromTex [[texture(0)]], texture2d<float> toTex [[texture(1)]], sampler fromTexSmplr [[sampler(0)]], sampler toTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float2 fromMiddle = (in.qt_TexCoord0 - float2(0.5)) * float2(_20.ratio, 1.0);
    float corner = 0.5 * length(float2(_20.ratio, 1.0));
    float away = length(fromMiddle) / corner;
    float reach = 1.2999999523162841796875 * _20.progress;
    float rim = 0.5 * _20.progress;
    float4 going = fromTex.sample(fromTexSmplr, in.qt_TexCoord0);
    float4 color = going;
    if (away < reach)
    {
        color = toTex.sample(toTexSmplr, in.qt_TexCoord0);
    }
    else
    {
        if (away < (reach + rim))
        {
            float through = (away - reach) / rim;
            float drawnFrom = reach + ((rim * through) * through);
            float2 uv = float2(0.5) + ((fromMiddle * (drawnFrom / away)) / float2(_20.ratio, 1.0));
            color = mix(toTex.sample(toTexSmplr, uv), going, float4(smoothstep(0.0, 1.0, through)));
        }
    }
    out.fragColor = color * _20.qt_Opacity;
    return out;
}

