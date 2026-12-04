cbuffer buf : register(b0)
{
    row_major float4x4 _92_qt_Matrix : packoffset(c0);
    float _92_qt_Opacity : packoffset(c4);
    float _92_progress : packoffset(c4.y);
    float _92_ratio : packoffset(c4.z);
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
    float2 v = float2(-0.707106769084930419921875f, 0.707106769084930419921875f);
    v /= (abs(v.x) + abs(v.y)).xx;
    float d = (v.x * 0.5f) + (v.y * 0.5f);
    float m = 1.0f - smoothstep(-0.100000001490116119384765625f, 0.0f, ((v.x * uv.x) + (v.y * uv.y)) - ((d - 0.5f) + (_92_progress * 1.10000002384185791015625f)));
    float2 param = ((uv - 0.5f.xx) * (1.0f - m)) + 0.5f.xx;
    float2 param_1 = ((uv - 0.5f.xx) * m) + 0.5f.xx;
    return lerp(getFromColor(param), getToColor(param_1), m.xxxx);
}

void frag_main()
{
    float2 param = float2(qt_TexCoord0.x, 1.0f - qt_TexCoord0.y);
    fragColor = transition(param) * _92_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
