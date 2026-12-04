cbuffer buf : register(b0)
{
    row_major float4x4 _69_qt_Matrix : packoffset(c0);
    float _69_qt_Opacity : packoffset(c4);
    float _69_time : packoffset(c4.y);
    float2 _69_size : packoffset(c4.z);
    float4 _69_values : packoffset(c5);
    float4 _69_more : packoffset(c6);
    float4 _69_color1 : packoffset(c7);
    float4 _69_color2 : packoffset(c8);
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
    float4 _31;
    if (c.w > 0.0f)
    {
        _31 = float4(c.xyz / c.w.xxx, c.w);
    }
    else
    {
        _31 = 0.0f.xxxx;
    }
    return _31;
}

float aspect()
{
    float _77;
    if (_69_size.y > 0.0f)
    {
        _77 = _69_size.x / _69_size.y;
    }
    else
    {
        _77 = 1.0f;
    }
    return _77;
}

float4 premultiplied(float3 rgb, float a)
{
    return float4(clamp(rgb, 0.0f.xxx, 1.0f.xxx) * a, a);
}

void frag_main()
{
    float4 param = source.Sample(_source_sampler, qt_TexCoord0);
    float4 c = straight(param);
    float2 p = (qt_TexCoord0 * float2(aspect(), 1.0f)) * 4.0f;
    float t = _69_time * (0.300000011920928955078125f + (_69_values.y * 3.0f));
    float v = ((sin(p.x + t) + sin(p.y + (t * 1.2999999523162841796875f))) + sin((p.x + p.y) + (t * 0.699999988079071044921875f))) + sin((length(p - 2.0f.xx) * 2.0f) - t);
    float3 plasma = 0.5f.xxx + (cos((3.1415927410125732421875f * v).xxx + float3(0.0f, 2.0940001010894775390625f, 4.188000202178955078125f)) * 0.5f);
    float3 param_1 = lerp(c.xyz, plasma, _69_values.x.xxx);
    float param_2 = c.w;
    fragColor = premultiplied(param_1, param_2) * _69_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
