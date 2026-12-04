cbuffer buf : register(b0)
{
    row_major float4x4 _22_qt_Matrix : packoffset(c0);
    float _22_qt_Opacity : packoffset(c4);
    float _22_progress : packoffset(c4.y);
    float4 _22_tint : packoffset(c5);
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

float4 burnt(float4 color, float amount)
{
    return float4(min(color.xyz + (((_22_tint.xyz * amount) * _22_tint.w) * color.w), color.w.xxx), color.w);
}

void frag_main()
{
    float flash = 1.0f - abs((2.0f * _22_progress) - 1.0f);
    float4 param = fromTex.Sample(_fromTex_sampler, qt_TexCoord0);
    float param_1 = flash;
    float4 going = burnt(param, param_1) * clamp(2.0f * (1.0f - _22_progress), 0.0f, 1.0f);
    float4 param_2 = toTex.Sample(_toTex_sampler, qt_TexCoord0);
    float param_3 = flash;
    float4 coming = burnt(param_2, param_3) * clamp(2.0f * _22_progress, 0.0f, 1.0f);
    fragColor = min(going + coming, 1.0f.xxxx) * _22_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
