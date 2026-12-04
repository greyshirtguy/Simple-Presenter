cbuffer buf : register(b0)
{
    row_major float4x4 _106_qt_Matrix : packoffset(c0);
    float _106_qt_Opacity : packoffset(c4);
    float _106_time : packoffset(c4.y);
    float2 _106_size : packoffset(c4.z);
    float4 _106_values : packoffset(c5);
    float4 _106_more : packoffset(c6);
    float4 _106_color1 : packoffset(c7);
    float4 _106_color2 : packoffset(c8);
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
    float4 _32;
    if (c.w > 0.0f)
    {
        _32 = float4(c.xyz / c.w.xxx, c.w);
    }
    else
    {
        _32 = 0.0f.xxxx;
    }
    return _32;
}

float luma(float3 c)
{
    return dot(c, float3(0.2989999949932098388671875f, 0.58700001239776611328125f, 0.114000000059604644775390625f));
}

float4 premultiplied(float3 rgb, float a)
{
    return float4(clamp(rgb, 0.0f.xxx, 1.0f.xxx) * a, a);
}

void frag_main()
{
    float4 param = source.Sample(_source_sampler, qt_TexCoord0);
    float4 c = straight(param);
    float3 yiq = mul(c.xyz, float3x3(float3(0.2989999949932098388671875f, 0.596000015735626220703125f, 0.2109999954700469970703125f), float3(0.58700001239776611328125f, -0.273999989032745361328125f, -0.5230000019073486328125f), float3(0.114000000059604644775390625f, -0.3219999969005584716796875f, 0.3120000064373016357421875f)));
    float turn = _106_values.x;
    float3 _126 = yiq;
    float2 _128 = mul(_126.yz, float2x2(float2(cos(turn), sin(turn)), float2(-sin(turn), cos(turn))));
    yiq.y = _128.x;
    yiq.z = _128.y;
    float3 rgb = mul(yiq, float3x3(1.0f.xxx, float3(0.95599997043609619140625f, -0.272000014781951904296875f, -1.10599994659423828125f), float3(0.620999991893768310546875f, -0.647000014781951904296875f, 1.70299994945526123046875f)));
    float3 param_1 = rgb;
    rgb = lerp(luma(param_1).xxx, rgb, _106_values.y.xxx);
    rgb += _106_values.z.xxx;
    rgb = ((rgb - 0.5f.xxx) * _106_values.w) + 0.5f.xxx;
    float3 param_2 = rgb;
    float param_3 = c.w;
    fragColor = premultiplied(param_2, param_3) * _106_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
