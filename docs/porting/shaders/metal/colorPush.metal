#pragma clang diagnostic ignored "-Wmissing-prototypes"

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

static inline __attribute__((always_inline))
float4 picture(texture2d<float> tex, sampler texSmplr, thread const float2& uv)
{
    float2 pixel = fast::max(fwidth(uv), float2(9.9999999747524270787835121154785e-07));
    float2 cover = fast::clamp((uv / pixel) + float2(0.5), float2(0.0), float2(1.0)) * fast::clamp(((float2(1.0) - uv) / pixel) + float2(0.5), float2(0.0), float2(1.0));
    return tex.sample(texSmplr, fast::clamp(uv, float2(0.0), float2(1.0))) * (cover.x * cover.y);
}

static inline __attribute__((always_inline))
float4 pushed(thread const float2& side, texture2d<float> toTex, sampler toTexSmplr, thread float2& qt_TexCoord0, constant buf& _77, texture2d<float> fromTex, sampler fromTexSmplr)
{
    float2 param = qt_TexCoord0 - (side * (1.0 - _77.progress));
    float2 param_1 = qt_TexCoord0 + (side * _77.progress);
    return picture(toTex, toTexSmplr, param) + (picture(fromTex, fromTexSmplr, param_1) * (1.0 - _77.progress));
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _77 [[buffer(0)]], texture2d<float> toTex [[texture(0)]], texture2d<float> fromTex [[texture(1)]], sampler toTexSmplr [[sampler(0)]], sampler fromTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float2 param = float2(1.0, 0.0);
    float4 red = pushed(param, toTex, toTexSmplr, in.qt_TexCoord0, _77, fromTex, fromTexSmplr);
    float2 param_1 = float2(-1.0, 0.0);
    float4 green = pushed(param_1, toTex, toTexSmplr, in.qt_TexCoord0, _77, fromTex, fromTexSmplr);
    float2 param_2 = float2(0.0, 1.0);
    float4 blue = pushed(param_2, toTex, toTexSmplr, in.qt_TexCoord0, _77, fromTex, fromTexSmplr);
    out.fragColor = float4(red.x, green.y, blue.z, ((red.w + green.w) + blue.w) / 3.0) * _77.qt_Opacity;
    return out;
}

