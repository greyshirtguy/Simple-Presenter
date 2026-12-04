cbuffer buf : register(b0)
{
    row_major float4x4 _55_qt_Matrix : packoffset(c0);
    float _55_qt_Opacity : packoffset(c4);
    float _55_progress : packoffset(c4.y);
    float _55_ratio : packoffset(c4.z);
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

float4 transition(inout float2 UV)
{
    float Radius = 1.0f;
    float T = _55_progress;
    UV -= 0.5f.xx;
    float Dist = length(UV);
    if (Dist < Radius)
    {
        float Percent = (Radius - Dist) / Radius;
        float _83;
        if (T <= 0.5f)
        {
            _83 = lerp(0.0f, 1.0f, T / 0.5f);
        }
        else
        {
            _83 = lerp(1.0f, 0.0f, (T - 0.5f) / 0.5f);
        }
        float A = _83;
        float Theta = (((Percent * Percent) * A) * 8.0f) * 3.141590118408203125f;
        float S = sin(Theta);
        float C = cos(Theta);
        UV = float2(dot(UV, float2(C, -S)), dot(UV, float2(S, C)));
    }
    UV += 0.5f.xx;
    float2 param = UV;
    float4 C0 = getFromColor(param);
    float2 param_1 = UV;
    float4 C1 = getToColor(param_1);
    return lerp(C0, C1, T.xxxx);
}

void frag_main()
{
    float2 param = float2(qt_TexCoord0.x, 1.0f - qt_TexCoord0.y);
    float4 _154 = transition(param);
    fragColor = _154 * _55_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
