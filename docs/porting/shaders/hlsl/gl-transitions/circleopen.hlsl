cbuffer buf : register(b0)
{
    row_major float4x4 _59_qt_Matrix : packoffset(c0);
    float _59_qt_Opacity : packoffset(c4);
    float _59_progress : packoffset(c4.y);
    float _59_ratio : packoffset(c4.z);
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

float4 getFromColor(float2 uv)
{
    return fromTex.Sample(_fromTex_sampler, float2(uv.x, 1.0f - uv.y));
}

float4 getToColor(float2 uv)
{
    return toTex.Sample(_toTex_sampler, float2(uv.x, 1.0f - uv.y));
}

float4 transition(float2 uv)
{
    float _53;
    if (true)
    {
        _53 = _59_progress;
    }
    else
    {
        _53 = 1.0f - _59_progress;
    }
    float x = _53;
    float m = smoothstep(-0.300000011920928955078125f, 0.0f, (1.41421353816986083984375f * distance(0.5f.xx, uv)) - (x * 1.2999999523162841796875f));
    float2 param = uv;
    float4 _86 = getFromColor(param);
    float2 param_1 = uv;
    float4 _89 = getToColor(param_1);
    float _90;
    if (true)
    {
        _90 = 1.0f - m;
    }
    else
    {
        _90 = m;
    }
    return lerp(_86, _89, _90.xxxx);
}

void frag_main()
{
    float2 param = float2(qt_TexCoord0.x, 1.0f - qt_TexCoord0.y);
    fragColor = transition(param) * _59_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
