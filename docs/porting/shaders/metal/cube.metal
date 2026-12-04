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
float4 face(texture2d<float> tex, sampler texSmplr, thread const float2& screen, thread const float& turn)
{
    if ((cos(turn) * 3.400000095367431640625) <= 1.0)
    {
        return float4(0.0);
    }
    float2 param = screen;
    float3 param_1 = float3(sin(turn), 0.0, cos(turn) - 1.0);
    float param_2 = turn;
    return card(tex, texSmplr, param, param_1, param_2);
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _176 [[buffer(0)]], texture2d<float> fromTex [[texture(0)]], texture2d<float> toTex [[texture(1)]], sampler fromTexSmplr [[sampler(0)]], sampler toTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float2 screen = (in.qt_TexCoord0 * 2.0) - float2(1.0);
    float turn = 1.57079637050628662109375 * _176.progress;
    float2 param = screen;
    float param_1 = turn;
    float2 param_2 = screen;
    float param_3 = turn - 1.57079637050628662109375;
    out.fragColor = (face(fromTex, fromTexSmplr, param, param_1) + face(toTex, toTexSmplr, param_2, param_3)) * _176.qt_Opacity;
    return out;
}

