cbuffer buf : register(b0)
{
    row_major float4x4 _48_qt_Matrix : packoffset(c0);
    float _48_qt_Opacity : packoffset(c4);
    float _48_progress : packoffset(c4.y);
    float4 _48_options : packoffset(c5);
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

float4 dispersed(Texture2D<float4> tex, SamplerState _tex_sampler, float spread)
{
    float4 sum = 0.0f.xxxx;
    for (int i = 0; i < 10; i++)
    {
        float out_ = sqrt(float(i) / 10.0f) * spread;
        float angle = float(i) * _48_options.y;
        sum += tex.Sample(_tex_sampler, qt_TexCoord0 + (float2(cos(angle), sin(angle)) * out_));
    }
    return sum / 10.0f.xxxx;
}

void frag_main()
{
    float spread = _48_options.x * (1.0f - abs((2.0f * _48_progress) - 1.0f));
    float param = spread;
    float param_1 = spread;
    fragColor = lerp(dispersed(fromTex, _fromTex_sampler, param), dispersed(toTex, _toTex_sampler, param_1), _48_progress.xxxx) * _48_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
