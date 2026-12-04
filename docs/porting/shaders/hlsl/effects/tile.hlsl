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

float perPixel()
{
    return max(_15_size.y, 1.0f) / 1080.0f;
}

void frag_main()
{
    float cells = max(1.0f, _15_values.x);
    float2 local = frac(qt_TexCoord0 * cells);
    float2 px = (local * _15_size) / cells.xx;
    float2 tile = _15_size / cells.xx;
    float half_ = (_15_values.y * perPixel()) * 0.5f;
    bool _72 = px.x < half_;
    bool _80;
    if (!_72)
    {
        _80 = px.y < half_;
    }
    else
    {
        _80 = _72;
    }
    bool _91;
    if (!_80)
    {
        _91 = px.x > (tile.x - half_);
    }
    else
    {
        _91 = _80;
    }
    bool _102;
    if (!_91)
    {
        _102 = px.y > (tile.y - half_);
    }
    else
    {
        _102 = _91;
    }
    bool _line = _102;
    float4 _107;
    if (_line)
    {
        _107 = float4(0.0f, 0.0f, 0.0f, 1.0f);
    }
    else
    {
        _107 = source.Sample(_source_sampler, local);
    }
    fragColor = _107 * _15_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
