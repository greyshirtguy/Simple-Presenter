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
    float wide = aspect();
    float2 p = qt_TexCoord0 * float2(wide, 1.0f);
    float t = _69_time * (0.1500000059604644775390625f + (_69_values.y * 1.5f));
    float field = 0.0f;
    float3 tint = 0.0f.xxx;
    for (int i = 0; i < 5; i++)
    {
        float n = float(i);
        float2 centre = float2(wide * (0.5f + (0.4199999868869781494140625f * sin((t * (0.310000002384185791015625f + (0.070000000298023223876953125f * n))) + (n * 1.7000000476837158203125f)))), 0.5f + (0.4199999868869781494140625f * cos((t * (0.23000000417232513427734375f + (0.0500000007450580596923828125f * n))) + (n * 2.2999999523162841796875f))));
        float2 off = p - centre;
        float weight = exp((-dot(off, off)) * 7.0f);
        field += weight;
        tint += ((0.5f.xxx + (cos(((n / 5.0f).xxx + float3(0.0f, 0.3300000131130218505859375f, 0.670000016689300537109375f)) * 6.283185482025146484375f) * 0.5f)) * weight);
    }
    tint /= max(field, 9.9999997473787516355514526367188e-05f).xxx;
    float amount = clamp(field, 0.0f, 1.0f) * _69_values.x;
    float3 param_1 = lerp(c.xyz, ((c.xyz * tint) * 1.39999997615814208984375f) + (tint * 0.20000000298023223876953125f), amount.xxx);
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
