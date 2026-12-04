cbuffer buf : register(b0)
{
    row_major float4x4 _74_qt_Matrix : packoffset(c0);
    float _74_qt_Opacity : packoffset(c4);
    float _74_progress : packoffset(c4.y);
    float2 _74_direction : packoffset(c4.z);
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

void frag_main()
{
    float2 param = qt_TexCoord0 - (_74_direction * _74_progress);
    float4 going = picture(fromTex, _fromTex_sampler, param);
    float2 param_1 = qt_TexCoord0 + (_74_direction * (1.0f - _74_progress));
    float4 coming = picture(toTex, _toTex_sampler, param_1);
    fragColor = (going + coming) * _74_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
