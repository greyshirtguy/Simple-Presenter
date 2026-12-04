cbuffer buf : register(b0)
{
    row_major float4x4 _276_qt_Matrix : packoffset(c0);
    float _276_qt_Opacity : packoffset(c4);
    float _276_progress : packoffset(c4.y);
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

float rand(float co)
{
    return frac(sin((co * 24.98979949951171875f) + 2.309999942779541015625f) * 43758.546875f);
}

float apow(float a, float b)
{
    return pow(abs(a), b) * sign(b);
}

float3 pow3(float3 a, float3 b)
{
    float param = a.x;
    float param_1 = b.x;
    float param_2 = a.y;
    float param_3 = b.y;
    float param_4 = a.z;
    float param_5 = b.z;
    return float3(apow(param, param_1), apow(param_2, param_3), apow(param_4, param_5));
}

float sigmoid(float x, float a)
{
    float b = pow(x * 2.0f, a) / 2.0f;
    if (x > 0.5f)
    {
        b = 1.0f - (pow(2.0f - (x * 2.0f), a) / 2.0f);
    }
    return b;
}

float smooth_mix(float a, float b, float c)
{
    float param = c;
    float param_1 = 2.0f;
    return lerp(a, b, sigmoid(param, param_1));
}

float random(inout float2 co, float shft)
{
    co += 10.0f.xx;
    float param = frac(sin(dot(co, float2(12.98980045318603515625f + (floor(shft) * 0.5f), 80.542999267578125f))) * 43758.546875f);
    float param_1 = frac(sin(dot(co, float2(12.98980045318603515625f + (floor(shft + 1.0f) * 0.5f), 80.542999267578125f))) * 43758.546875f);
    float param_2 = frac(shft);
    return smooth_mix(param, param_1, param_2);
}

float smooth_random(float2 co, float shft)
{
    float2 param = floor(co);
    float param_1 = shft;
    float _218 = random(param, param_1);
    float2 param_2 = floor(co + float2(1.0f, 0.0f));
    float param_3 = shft;
    float _227 = random(param_2, param_3);
    float param_4 = _218;
    float param_5 = _227;
    float param_6 = frac(co.x);
    float2 param_7 = floor(co + float2(0.0f, 1.0f));
    float param_8 = shft;
    float _242 = random(param_7, param_8);
    float2 param_9 = floor(co + 1.0f.xx);
    float param_10 = shft;
    float _250 = random(param_9, param_10);
    float param_11 = _242;
    float param_12 = _250;
    float param_13 = frac(co.x);
    float param_14 = smooth_mix(param_4, param_5, param_6);
    float param_15 = smooth_mix(param_11, param_12, param_13);
    float param_16 = frac(co.y);
    return smooth_mix(param_14, param_15, param_16);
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

float4 blended(float2 p)
{
    float2 param = p;
    float2 param_1 = p;
    float param_2 = _276_progress;
    float param_3 = 10.0f;
    return lerp(getFromColor(param), getToColor(param_1), sigmoid(param_2, param_3).xxxx);
}

float4 transition(inout float2 p)
{
    float3 f = 0.0f.xxx;
    for (float i = 0.0f; i < 13.0f; i += 1.0f)
    {
        float param = i;
        float param_1 = i + 1.42999994754791259765625f;
        float param_2 = i + 4.400000095367431640625f;
        float param_3 = i + 2.400000095367431640625f;
        f += (sin((((p.x * rand(param)) * 6.0f) + (_276_progress * 8.0f)) + rand(param_1)) * sin((((p.y * rand(param_2)) * 6.0f) + (_276_progress * 6.0f)) + rand(param_3))).xxx;
    }
    f += 4.0f.xxx;
    f /= 11.0f.xxx;
    float3 param_4 = f * float3(1.0f, 0.699999988079071044921875f, 0.60000002384185791015625f);
    float3 param_5 = float3(1.0f, 2.0f - sin(_276_progress * 3.1415927410125732421875f), 1.2999999523162841796875f);
    f = pow3(param_4, param_5);
    f *= sin(_276_progress * 3.1415927410125732421875f);
    p -= 0.5f.xx;
    float2 param_6 = (_276_progress * 5.0f).xx;
    float param_7 = 6.30000019073486328125f;
    p *= (1.0f + ((smooth_random(param_6, param_7) * sin(_276_progress * 3.1415927410125732421875f)) * 0.0500000007450580596923828125f));
    p += 0.5f.xx;
    float4 blurred_image = 0.0f.xxxx;
    float bluramount = sin(_276_progress * 3.1415927410125732421875f) * 0.02999999932944774627685546875f;
    for (float i_1 = 0.0f; i_1 < 8.0f; i_1 += 1.0f)
    {
        float2 param_8 = float2(i_1, p.x + p.y);
        float2 q = float2(cos(degrees((i_1 / 8.0f) * 360.0f)), sin(degrees((i_1 / 8.0f) * 360.0f))) * (rand(param_8) + bluramount);
        float2 uv2 = p + (q * bluramount);
        float2 param_9 = uv2;
        blurred_image += blended(param_9);
    }
    blurred_image /= 8.0f.xxxx;
    return blurred_image + float4(f, 0.0f);
}

void frag_main()
{
    float2 param = float2(qt_TexCoord0.x, 1.0f - qt_TexCoord0.y);
    float4 _481 = transition(param);
    fragColor = _481 * _276_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
