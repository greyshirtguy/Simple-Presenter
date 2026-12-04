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
float4 card(texture2d<float> tex, sampler texSmplr, thread const float2& screen, thread const float3& middle, thread const float& turn)
{
    float c = cos(turn);
    float s = sin(turn);
    float u = ((2.400000095367431640625 * middle.x) - (screen.x * (2.400000095367431640625 - middle.z))) / ((screen.x * s) - (2.400000095367431640625 * c));
    float away = (2.400000095367431640625 - middle.z) + (u * s);
    if (away <= 0.0)
    {
        return float4(0.0);
    }
    float v = ((screen.y * away) / 2.400000095367431640625) - middle.y;
    float2 param = (float2(u, v) * 0.5) + float2(0.5);
    return picture(tex, texSmplr, param);
}

static inline __attribute__((always_inline))
float4 over(thread const float4& top, thread const float4& under)
{
    return top + (under * (1.0 - top.w));
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _163 [[buffer(0)]], texture2d<float> fromTex [[texture(0)]], texture2d<float> toTex [[texture(1)]], sampler fromTexSmplr [[sampler(0)]], sampler toTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float2 screen = (in.qt_TexCoord0 * 2.0) - float2(1.0);
    float open = 0.5 * _163.progress;
    float pixel = fast::max(fwidth(in.qt_TexCoord0.x), 9.9999999747524270787835121154785e-07);
    float2 leftUv = in.qt_TexCoord0 + float2(open, 0.0);
    float2 rightUv = in.qt_TexCoord0 - float2(open, 0.0);
    float2 param = leftUv;
    float2 param_1 = rightUv;
    float4 doors = (picture(fromTex, fromTexSmplr, param) * fast::clamp(((0.5 - leftUv.x) / pixel) + 0.5, 0.0, 1.0)) + (picture(fromTex, fromTexSmplr, param_1) * fast::clamp(((rightUv.x - 0.5) / pixel) + 0.5, 0.0, 1.0));
    float2 param_2 = screen;
    float3 param_3 = float3(0.0, 0.0, (-3.0) * (1.0 - _163.progress));
    float param_4 = 0.0;
    float4 coming = card(toTex, toTexSmplr, param_2, param_3, param_4) * _163.progress;
    float4 param_5 = doors;
    float4 param_6 = coming;
    out.fragColor = over(param_5, param_6) * _163.qt_Opacity;
    return out;
}

