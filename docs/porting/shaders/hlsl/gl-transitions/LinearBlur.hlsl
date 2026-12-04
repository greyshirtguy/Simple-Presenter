cbuffer buf : register(b0)
{
    row_major float4x4 _61_qt_Matrix : packoffset(c0);
    float _61_qt_Opacity : packoffset(c4);
    float _61_progress : packoffset(c4.y);
    float _61_ratio : packoffset(c4.z);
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
    float4 c1 = 0.0f.xxxx;
    float4 c2 = 0.0f.xxxx;
    float disp = 0.100000001490116119384765625f * (0.5f - distance(0.5f, _61_progress));
    for (int xi = 0; xi < 4; xi++)
    {
        float x = (float(xi) / 4.0f) - 0.5f;
        for (int yi = 0; yi < 4; yi++)
        {
            float y = (float(yi) / 4.0f) - 0.5f;
            float2 v = float2(x, y);
            float d = disp;
            float2 param = uv + (v * d);
            c1 += getFromColor(param);
            float2 param_1 = uv + (v * d);
            c2 += getToColor(param_1);
        }
    }
    c1 /= 16.0f.xxxx;
    c2 /= 16.0f.xxxx;
    return lerp(c1, c2, _61_progress.xxxx);
}

void frag_main()
{
    float2 param = float2(qt_TexCoord0.x, 1.0f - qt_TexCoord0.y);
    fragColor = transition(param) * _61_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
