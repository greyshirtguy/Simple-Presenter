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
    float across = max(_15_values.x * perPixel(), 2.0f);
    float2 p = (qt_TexCoord0 * _15_size) / across.xx;
    float4 middles = floor(float4(p, p - float2(0.5f, 1.0f)) / float4(1.0f, 1.73205077648162841796875f, 1.0f, 1.73205077648162841796875f)) + 0.5f.xxxx;
    float4 offs = float4(p - (middles.xy * float2(1.0f, 1.73205077648162841796875f)), p - ((middles.zw + 0.5f.xx) * float2(1.0f, 1.73205077648162841796875f)));
    float2 _101;
    if (dot(offs.xy, offs.xy) < dot(offs.zw, offs.zw))
    {
        _101 = middles.xy * float2(1.0f, 1.73205077648162841796875f);
    }
    else
    {
        _101 = (middles.zw + 0.5f.xx) * float2(1.0f, 1.73205077648162841796875f);
    }
    float2 middle = _101;
    fragColor = source.Sample(_source_sampler, clamp((middle * across) / _15_size, 0.0f.xx, 1.0f.xx)) * _15_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
