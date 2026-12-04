#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct buf
{
    float4x4 qt_Matrix;
    float qt_Opacity;
    float invert;
    float saturation;
    float4 base;
    float4 over;
};

struct main0_out
{
    float4 fragColor [[color(0)]];
};

struct main0_in
{
    float2 qt_TexCoord0 [[user(locn0)]];
};

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _35 [[buffer(0)]], texture2d<float> source [[texture(0)]], texture2d<float> mask [[texture(1)]], sampler sourceSmplr [[sampler(0)]], sampler maskSmplr [[sampler(1)]])
{
    main0_out out = {};
    float4 behind = source.sample(sourceSmplr, in.qt_TexCoord0);
    float3 colour = behind.xyz + (_35.base.xyz * (1.0 - behind.w));
    colour = _35.over.xyz + (colour * (1.0 - _35.over.w));
    colour = mix(colour, float3(1.0) - colour, float3(_35.invert));
    float grey = dot(colour, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875));
    colour = fast::clamp(mix(float3(grey), colour, float3(_35.saturation)), float3(0.0), float3(1.0));
    float shown = mask.sample(maskSmplr, in.qt_TexCoord0).w;
    out.fragColor = (float4(colour, 1.0) * shown) * _35.qt_Opacity;
    return out;
}

