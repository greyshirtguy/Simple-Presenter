cbuffer buf : register(b0)
{
    row_major float4x4 _89_qt_Matrix : packoffset(c0);
    float _89_qt_Opacity : packoffset(c4);
    float _89_progress : packoffset(c4.y);
    float2 _89_direction : packoffset(c4.z);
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

float4 over(float4 top, float4 under)
{
    return top + (under * (1.0f - top.w));
}

void frag_main()
{
    float2 param = qt_TexCoord0 - (_89_direction * _89_progress);
    float4 going = picture(fromTex, _fromTex_sampler, param);
    float4 coming = toTex.Sample(_toTex_sampler, qt_TexCoord0) * _89_progress;
    float4 param_1 = going;
    float4 param_2 = coming;
    fragColor = over(param_1, param_2) * _89_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
