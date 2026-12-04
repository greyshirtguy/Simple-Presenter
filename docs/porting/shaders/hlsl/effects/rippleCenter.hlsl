cbuffer buf : register(b0)
{
    row_major float4x4 _15_qt_Matrix : packoffset(c0);
    float _15_qt_Opacity : packoffset(c4);
    float _15_time : packoffset(c4.y);
    float2 _15_size : packoffset(c4.z);
    float4 _15_values : packoffset(c5);
    float4 _15_more : packoffset(c6);
    float4 _15_color1 : packoffset(c7);
    float4 _15_color2 : packoffset(c8);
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

float aspect()
{
    float _27;
    if (_15_size.y > 0.0f)
    {
        _27 = _15_size.x / _15_size.y;
    }
    else
    {
        _27 = 1.0f;
    }
    return _27;
}

void frag_main()
{
    float2 stretch = float2(aspect(), 1.0f);
    float2 off = (qt_TexCoord0 - 0.5f.xx) * stretch;
    float r = length(off);
    float2 _61;
    if (r > 9.9999997473787516355514526367188e-05f)
    {
        _61 = ((off / r.xx) * sin((r * 60.0f) - ((_15_time * _15_values.x) * 6.0f))) * 0.006000000052154064178466796875f;
    }
    else
    {
        _61 = 0.0f.xx;
    }
    float2 push = _61;
    fragColor = source.Sample(_source_sampler, qt_TexCoord0 + (push / stretch)) * _15_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
