cbuffer buf : register(b0)
{
    row_major float4x4 _164_qt_Matrix : packoffset(c0);
    float _164_qt_Opacity : packoffset(c4);
    float _164_progress : packoffset(c4.y);
};

Texture2D<float4> toTex : register(t0);
SamplerState _toTex_sampler : register(s0);
Texture2D<float4> fromTex : register(t1);
SamplerState _fromTex_sampler : register(s1);

static float2 qt_TexCoord0;
static float4 fragColor;

struct SPIRV_Cross_Input
{
    float2 qt_TexCoord0 : TEXCOORD0;
};

struct SPIRV_Cross_Output
{
    float4 fragColor : SV_Target0;
};

float4 picture(Texture2D<float4> tex, SamplerState _tex_sampler, float2 uv)
{
    float2 pixel = max(fwidth(uv), 9.9999999747524270787835121154785e-07f.xx);
    float2 cover = clamp((uv / pixel) + 0.5f.xx, 0.0f.xx, 1.0f.xx) * clamp(((1.0f.xx - uv) / pixel) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
    return tex.Sample(_tex_sampler, clamp(uv, 0.0f.xx, 1.0f.xx)) * (cover.x * cover.y);
}

float4 card(Texture2D<float4> tex, SamplerState _tex_sampler, float2 screen, float3 middle, float turn)
{
    float c = cos(turn);
    float s = sin(turn);
    float u = ((2.400000095367431640625f * middle.x) - (screen.x * (2.400000095367431640625f - middle.z))) / ((screen.x * s) - (2.400000095367431640625f * c));
    float away = (2.400000095367431640625f - middle.z) + (u * s);
    if (away <= 0.0f)
    {
        return 0.0f.xxxx;
    }
    float v = ((screen.y * away) / 2.400000095367431640625f) - middle.y;
    float2 param = (float2(u, v) * 0.5f) + 0.5f.xx;
    return picture(tex, _tex_sampler, param);
}

float4 over(float4 top, float4 under)
{
    return top + (under * (1.0f - top.w));
}

void frag_main()
{
    float2 screen = (qt_TexCoord0 * 2.0f) - 1.0f.xx;
    float sideways = sin(3.1415927410125732421875f * _164_progress);
    float comingBack = 2.5f * (1.0f + cos(3.1415927410125732421875f * _164_progress));
    float goingBack = 5.0f - comingBack;
    float2 param = screen;
    float3 param_1 = float3(-sideways, 0.0f, -comingBack);
    float param_2 = (-0.60000002384185791015625f) * (1.0f - _164_progress);
    float4 coming = card(toTex, _toTex_sampler, param, param_1, param_2) * smoothstep(0.0f, 0.300000011920928955078125f, _164_progress);
    float2 param_3 = screen;
    float3 param_4 = float3(sideways, 0.0f, -goingBack);
    float param_5 = 0.60000002384185791015625f * _164_progress;
    float4 going = card(fromTex, _fromTex_sampler, param_3, param_4, param_5) * (1.0f - smoothstep(0.699999988079071044921875f, 1.0f, _164_progress));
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
    fragColor = _232 * _164_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
