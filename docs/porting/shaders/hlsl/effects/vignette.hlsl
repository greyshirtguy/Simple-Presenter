cbuffer buf : register(b0)
{
    row_major float4x4 _79_qt_Matrix : packoffset(c0);
    float _79_qt_Opacity : packoffset(c4);
    float _79_time : packoffset(c4.y);
    float2 _79_size : packoffset(c4.z);
    float4 _79_values : packoffset(c5);
    float4 _79_more : packoffset(c6);
    float4 _79_color1 : packoffset(c7);
    float4 _79_color2 : packoffset(c8);
};

Texture2D<float4> source : register(t0);
SamplerState _source_sampler : register(s0);

static float2 qt_TexCoord0;
static float4 fragColor;

struct SPIRV_Cross_Input
{
    float2 qt_TexCoord0 : TEXCOORD0;
};

struct SPIRV_Cross_Output
{
    float4 fragColor : SV_Target0;
};

float4 straight(float4 c)
{
    float4 _28;
    if (c.w > 0.0f)
    {
        _28 = float4(c.xyz / c.w.xxx, c.w);
    }
    else
    {
        _28 = 0.0f.xxxx;
    }
    return _28;
}

float4 premultiplied(float3 rgb, float a)
{
    return float4(clamp(rgb, 0.0f.xxx, 1.0f.xxx) * a, a);
}

void frag_main()
{
    float4 param = source.Sample(_source_sampler, qt_TexCoord0);
    float4 c = straight(param);
    float reach = clamp(_79_values.x / 100.0f, 0.0f, 1.0f);
    float inner = lerp(0.949999988079071044921875f, 0.0500000007450580596923828125f, reach);
    float out_ = length(qt_TexCoord0 - 0.5f.xx) * 1.41421353816986083984375f;
    float kept = 1.0f - smoothstep(inner, inner + 0.60000002384185791015625f, out_);
    float3 param_1 = c.xyz * kept;
    float param_2 = c.w;
    fragColor = premultiplied(param_1, param_2) * _79_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
