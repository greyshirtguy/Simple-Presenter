cbuffer buf : register(b0)
{
    row_major float4x4 _120_qt_Matrix : packoffset(c0);
    float _120_qt_Opacity : packoffset(c4);
    float _120_progress : packoffset(c4.y);
    float _120_ratio : packoffset(c4.z);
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

float inHeart(float2 p, float2 center, float size)
{
    if (size == 0.0f)
    {
        return 0.0f;
    }
    float2 o = (p - center) / (1.60000002384185791015625f * size).xx;
    float a = ((o.x * o.x) + (o.y * o.y)) - 0.300000011920928955078125f;
    return step((a * a) * a, (((o.x * o.x) * o.y) * o.y) * o.y);
}

float4 transition(float2 uv)
{
    float2 param = uv;
    float2 param_1 = uv;
    float2 param_2 = uv;
    float2 param_3 = float2(0.5f, 0.4000000059604644775390625f);
    float param_4 = _120_progress;
    return lerp(getFromColor(param), getToColor(param_1), inHeart(param_2, param_3, param_4).xxxx);
}

void frag_main()
{
    float2 param = float2(qt_TexCoord0.x, 1.0f - qt_TexCoord0.y);
    fragColor = transition(param) * _120_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
