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

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _164 [[buffer(0)]], texture2d<float> toTex [[texture(0)]], texture2d<float> fromTex [[texture(1)]], sampler toTexSmplr [[sampler(0)]], sampler fromTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float2 screen = (in.qt_TexCoord0 * 2.0) - float2(1.0);
    float sideways = sin(3.1415927410125732421875 * _164.progress);
    float comingBack = 2.5 * (1.0 + cos(3.1415927410125732421875 * _164.progress));
    float goingBack = 5.0 - comingBack;
    float2 param = screen;
    float3 param_1 = float3(-sideways, 0.0, -comingBack);
    float param_2 = (-0.60000002384185791015625) * (1.0 - _164.progress);
    float4 coming = card(toTex, toTexSmplr, param, param_1, param_2) * smoothstep(0.0, 0.300000011920928955078125, _164.progress);
    float2 param_3 = screen;
    float3 param_4 = float3(sideways, 0.0, -goingBack);
    float param_5 = 0.60000002384185791015625 * _164.progress;
    float4 going = card(fromTex, fromTexSmplr, param_3, param_4, param_5) * (1.0 - smoothstep(0.699999988079071044921875, 1.0, _164.progress));
    float4 _232;
    if (comingBack < goingBack)
    {
        float4 param_6 = coming;
        float4 param_7 = going;
        _232 = over(param_6, param_7);
    }
    else
    {
        float4 param_8 = going;
        float4 param_9 = coming;
        _232 = over(param_8, param_9);
    }
    out.fragColor = _232 * _164.qt_Opacity;
    return out;
}

