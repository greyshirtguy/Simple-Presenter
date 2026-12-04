cbuffer buf : register(b0)
{
    row_major float4x4 _84_qt_Matrix : packoffset(c0);
    float _84_qt_Opacity : packoffset(c4);
    float _84_progress : packoffset(c4.y);
    float _84_ratio : packoffset(c4.z);
};

Texture2D<float4> fromTex : register(t0);
SamplerState _fromTex_sampler : register(s0);
Texture2D<float4> toTex : register(t1);
SamplerState _toTex_sampler : register(s1);

static float4 fragColor;
static float2 qt_TexCoord0;

struct SPIRV_Cross_Input
{
    float2 qt_TexCoord0 : TEXCOORD0;
};

struct SPIRV_Cross_Output
{
    float4 fragColor : SV_Target0;
};

float2 offset(float progress, float x, float theta)
{
    float phase = ((progress * progress) + progress) + theta;
    float shifty = (0.02999999932944774627685546875f * progress) * cos(10.0f * (progress + x));
    return float2(0.0f, shifty);
}

float4 getFromColor(float2 uv)
{
    return fromTex.Sample(_fromTex_sampler, float2(uv.x, 1.0f - uv.y));
}

float4 getToColor(float2 uv)
{
    return toTex.Sample(_toTex_sampler, float2(uv.x, 1.0f - uv.y));
}

float4 transition(float2 p)
{
    float param = _84_progress;
    float param_1 = p.x;
    float param_2 = 0.0f;
    float2 param_3 = p + offset(param, param_1, param_2);
    float param_4 = 1.0f - _84_progress;
    float param_5 = p.x;
    float param_6 = 3.1400001049041748046875f;
    float2 param_7 = p + offset(param_4, param_5, param_6);
    return lerp(getFromColor(param_3), getToColor(param_7), _84_progress.xxxx);
}

void frag_main()
{
    float2 param = float2(qt_TexCoord0.x, 1.0f - qt_TexCoord0.y);
    fragColor = transition(param) * _84_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
