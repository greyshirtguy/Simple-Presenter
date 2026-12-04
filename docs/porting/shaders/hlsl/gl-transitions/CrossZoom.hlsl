cbuffer buf : register(b0)
{
    row_major float4x4 _186_qt_Matrix : packoffset(c0);
    float _186_qt_Opacity : packoffset(c4);
    float _186_progress : packoffset(c4.y);
    float _186_ratio : packoffset(c4.z);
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

float Linear_ease(float begin, float change, float duration, float time)
{
    return ((change * time) / duration) + begin;
}

float Exponential_easeInOut(float begin, float change, float duration, inout float time)
{
    if (time == 0.0f)
    {
        return begin;
    }
    else
    {
        if (time == duration)
        {
            return begin + change;
        }
    }
    time /= (duration / 2.0f);
    if (time < 1.0f)
    {
        return ((change / 2.0f) * pow(2.0f, 10.0f * (time - 1.0f))) + begin;
    }
    return ((change / 2.0f) * ((-pow(2.0f, (-10.0f) * (time - 1.0f))) + 2.0f)) + begin;
}

float Sinusoidal_easeInOut(float begin, float change, float duration, float time)
{
    return (((-change) / 2.0f) * (cos((3.1415927410125732421875f * time) / duration) - 1.0f)) + begin;
}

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

float4 crossFade(float2 uv, float dissolve)
{
    float2 param = uv;
    float2 param_1 = uv;
    return lerp(getFromColor(param), getToColor(param_1), dissolve.xxxx);
}

float4 transition(float2 uv)
{
    float2 texCoord = uv / 1.0f.xx;
    float param = 0.25f;
    float param_1 = 0.5f;
    float param_2 = 1.0f;
    float param_3 = _186_progress;
    float2 center = float2(Linear_ease(param, param_1, param_2, param_3), 0.5f);
    float param_4 = 0.0f;
    float param_5 = 1.0f;
    float param_6 = 1.0f;
    float param_7 = _186_progress;
    float _205 = Exponential_easeInOut(param_4, param_5, param_6, param_7);
    float dissolve = _205;
    float param_8 = 0.0f;
    float param_9 = 0.4000000059604644775390625f;
    float param_10 = 0.5f;
    float param_11 = _186_progress;
    float strength = Sinusoidal_easeInOut(param_8, param_9, param_10, param_11);
    float4 color = 0.0f.xxxx;
    float total = 0.0f;
    float2 toCenter = center - texCoord;
    float2 param_12 = uv;
    float offset = rand(param_12);
    for (float t = 0.0f; t <= 14.0f; t += 1.0f)
    {
        float percent = (t + offset) / 14.0f;
        float weight = 4.0f * (percent - (percent * percent));
        float2 param_13 = texCoord + ((toCenter * percent) * strength);
        float param_14 = dissolve;
        color += (crossFade(param_13, param_14) * weight);
        total += weight;
    }
    return color / total.xxxx;
}

void frag_main()
{
    float2 param = float2(qt_TexCoord0.x, 1.0f - qt_TexCoord0.y);
    fragColor = transition(param) * _186_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
