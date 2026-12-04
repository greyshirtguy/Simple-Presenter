cbuffer buf : register(b0)
{
    row_major float4x4 _62_qt_Matrix : packoffset(c0);
    float _62_qt_Opacity : packoffset(c4);
    float _62_progress : packoffset(c4.y);
    float _62_ratio : packoffset(c4.z);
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

float4 transition(float2 p)
{
    float2 dir = p - 0.5f.xx;
    float dist = length(dir);
    if (dist > _62_progress)
    {
        float2 param = p;
        float2 param_1 = p;
        return lerp(getFromColor(param), getToColor(param_1), _62_progress.xxxx);
    }
    else
    {
        float2 offset = dir * sin((dist * 30.0f) - (_62_progress * 30.0f));
        float2 param_2 = p + offset;
        float2 param_3 = p;
        return lerp(getFromColor(param_2), getToColor(param_3), _62_progress.xxxx);
    }
}

void frag_main()
{
    float2 param = float2(qt_TexCoord0.x, 1.0f - qt_TexCoord0.y);
    fragColor = transition(param) * _62_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
