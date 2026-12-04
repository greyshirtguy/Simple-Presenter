cbuffer buf : register(b0)
{
    row_major float4x4 _97_qt_Matrix : packoffset(c0);
    float _97_qt_Opacity : packoffset(c4);
    float _97_progress : packoffset(c4.y);
    float _97_ratio : packoffset(c4.z);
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

float rand(float2 co)
{
    return frac(sin(dot(co, float2(12.98980045318603515625f, 78.233001708984375f))) * 43758.546875f);
}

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
    float _68;
    if (false)
    {
        _68 = 1.0f - uv.x;
    }
    else
    {
        _68 = uv.x;
    }
    float x = _68;
    float2 param = float2(0.0f, uv.y);
    float r = rand(param);
    float m = smoothstep(0.0f, -0.20000000298023223876953125f, ((x * 0.800000011920928955078125f) + (0.20000000298023223876953125f * r)) - (_97_progress * 1.2000000476837158203125f));
    float2 param_1 = uv;
    float2 param_2 = uv;
    return lerp(getFromColor(param_1), getToColor(param_2), m.xxxx);
}

void frag_main()
{
    float2 param = float2(qt_TexCoord0.x, 1.0f - qt_TexCoord0.y);
    fragColor = transition(param) * _97_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
