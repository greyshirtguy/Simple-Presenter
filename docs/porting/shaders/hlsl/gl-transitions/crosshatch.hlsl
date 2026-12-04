cbuffer buf : register(b0)
{
    row_major float4x4 _76_qt_Matrix : packoffset(c0);
    float _76_qt_Opacity : packoffset(c4);
    float _76_progress : packoffset(c4.y);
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

float4 transition(float2 p)
{
    float dist = distance(0.5f.xx, p) / 3.0f;
    float2 param = float2(p.y, 0.0f);
    float2 param_1 = float2(0.0f, p.x);
    float r = _76_progress - min(rand(param), rand(param_1));
    float2 param_2 = p;
    float2 param_3 = p;
    return lerp(getFromColor(param_2), getToColor(param_3), lerp(0.0f, lerp(step(dist, r), 1.0f, smoothstep(0.89999997615814208984375f, 1.0f, _76_progress)), smoothstep(0.0f, 0.100000001490116119384765625f, _76_progress)).xxxx);
}

void frag_main()
{
    float2 param = float2(qt_TexCoord0.x, 1.0f - qt_TexCoord0.y);
    fragColor = transition(param) * _76_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
