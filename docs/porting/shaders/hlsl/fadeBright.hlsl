cbuffer buf : register(b0)
{
    row_major float4x4 _53_qt_Matrix : packoffset(c0);
    float _53_qt_Opacity : packoffset(c4);
    float _53_progress : packoffset(c4.y);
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

float4 changed(float4 color, float amount)
{
    return float4(min(color.xyz + (amount * color.w).xxx, color.w.xxx), color.w);
}

void frag_main()
{
    float4 param = fromTex.Sample(_fromTex_sampler, qt_TexCoord0);
    float param_1 = clamp(2.0f * _53_progress, 0.0f, 1.0f);
    float4 going = changed(param, param_1);
    float4 param_2 = toTex.Sample(_toTex_sampler, qt_TexCoord0);
    float param_3 = clamp(2.0f * (1.0f - _53_progress), 0.0f, 1.0f);
    float4 coming = changed(param_2, param_3);
    fragColor = lerp(going, coming, _53_progress.xxxx) * _53_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
