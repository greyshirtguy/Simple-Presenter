cbuffer buf : register(b0)
{
    row_major float4x4 _96_qt_Matrix : packoffset(c0);
    float _96_qt_Opacity : packoffset(c4);
    float _96_time : packoffset(c4.y);
    float2 _96_size : packoffset(c4.z);
    float4 _96_values : packoffset(c5);
    float4 _96_more : packoffset(c6);
    float4 _96_color1 : packoffset(c7);
    float4 _96_color2 : packoffset(c8);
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
    float4 _34;
    if (c.w > 0.0f)
    {
        _34 = float4(c.xyz / c.w.xxx, c.w);
    }
    else
    {
        _34 = 0.0f.xxxx;
    }
    return _34;
}

float hash(float2 p)
{
    return frac(sin(dot(p, float2(127.09999847412109375f, 311.70001220703125f))) * 43758.546875f);
}

float4 premultiplied(float3 rgb, float a)
{
    return float4(clamp(rgb, 0.0f.xxx, 1.0f.xxx) * a, a);
}

void frag_main()
{
    float4 param = source.Sample(_source_sampler, qt_TexCoord0);
    float4 c = straight(param);
    float rate = 0.5f + (_96_values.x * 14.5f);
    float beat = floor(_96_time * rate);
    bool _122 = frac(_96_time * rate) < _96_values.y;
    bool _133;
    if (_122)
    {
        float2 param_1 = float2(beat, 2.0f);
        _133 = hash(param_1) >= _96_values.w;
    }
    else
    {
        _133 = _122;
    }
    float flash = float(_133);
    float3 param_2 = lerp(c.xyz, _96_color1.xyz, (flash * clamp(_96_values.z, 0.0f, 1.0f)).xxx);
    float param_3 = c.w;
    fragColor = premultiplied(param_2, param_3) * _96_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
