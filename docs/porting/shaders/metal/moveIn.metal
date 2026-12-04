#pragma clang diagnostic ignored "-Wmissing-prototypes"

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

static inline __attribute__((always_inline))
float4 picture(texture2d<float> tex, sampler texSmplr, thread const float2& uv)
{
    float2 pixel = fast::max(fwidth(uv), float2(9.9999999747524270787835121154785e-07));
    float2 cover = fast::clamp((uv / pixel) + float2(0.5), float2(0.0), float2(1.0)) * fast::clamp(((float2(1.0) - uv) / pixel) + float2(0.5), float2(0.0), float2(1.0));
    return tex.sample(texSmplr, fast::clamp(uv, float2(0.0), float2(1.0))) * (cover.x * cover.y);
}

static inline __attribute__((always_inline))
float4 over(thread const float4& top, thread const float4& under)
{
    return top + (under * (1.0 - top.w));
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _91 [[buffer(0)]], texture2d<float> fromTex [[texture(0)]], texture2d<float> toTex [[texture(1)]], sampler fromTexSmplr [[sampler(0)]], sampler toTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float4 going = fromTex.sample(fromTexSmplr, in.qt_TexCoord0) * (1.0 - _91.progress);
    float2 param = in.qt_TexCoord0 + (_91.direction * (1.0 - _91.progress));
    float4 coming = picture(toTex, toTexSmplr, param);
    float4 param_1 = coming;
    float4 param_2 = going;
    out.fragColor = over(param_1, param_2) * _91.qt_Opacity;
    return out;
}

