#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct buf
{
    float4x4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float2 direction;
};

struct main0_out
{
    float4 fragColor [[color(0)]];
};

struct main0_in
{
    float2 qt_TexCoord0 [[user(locn0)]];
};

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _20 [[buffer(0)]], texture2d<float> toTex [[texture(0)]], texture2d<float> fromTex [[texture(1)]], sampler toTexSmplr [[sampler(0)]], sampler fromTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float across = (dot(in.qt_TexCoord0 - float2(0.5), _20.direction) / fast::max(abs(_20.direction.x) + abs(_20.direction.y), 1.0)) + 0.5;
    float edge = _20.progress * 1.10000002384185791015625;
    float ahead = smoothstep(edge - 0.100000001490116119384765625, edge, across);
    out.fragColor = mix(toTex.sample(toTexSmplr, in.qt_TexCoord0), fromTex.sample(fromTexSmplr, in.qt_TexCoord0), float4(ahead)) * _20.qt_Opacity;
    return out;
}

