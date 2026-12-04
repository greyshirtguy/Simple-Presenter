cbuffer buf : register(b0)
{
    row_major float4x4 _176_qt_Matrix : packoffset(c0);
    float _176_qt_Opacity : packoffset(c4);
    float _176_progress : packoffset(c4.y);
};

Texture2D<float4> fromTex : register(t0);
SamplerState _fromTex_sampler : register(s0);
Texture2D<float4> toTex : register(t1);
SamplerState _toTex_sampler : register(s1);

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

float4 face(Texture2D<float4> tex, SamplerState _tex_sampler, float2 screen, float turn)
{
    if ((cos(turn) * 3.400000095367431640625f) <= 1.0f)
    {
        return 0.0f.xxxx;
    }
    float2 param = screen;
    float3 param_1 = float3(sin(turn), 0.0f, cos(turn) - 1.0f);
    float param_2 = turn;
    return card(tex, _tex_sampler, param, param_1, param_2);
}

void frag_main()
{
    float2 screen = (qt_TexCoord0 * 2.0f) - 1.0f.xx;
    float turn = 1.57079637050628662109375f * _176_progress;
    float2 param = screen;
    float param_1 = turn;
    float2 param_2 = screen;
    float param_3 = turn - 1.57079637050628662109375f;
    fragColor = (face(fromTex, _fromTex_sampler, param, param_1) + face(toTex, _toTex_sampler, param_2, param_3)) * _176_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
