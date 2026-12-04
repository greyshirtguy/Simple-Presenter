cbuffer buf : register(b0)
{
    row_major float4x4 _20_qt_Matrix : packoffset(c0);
    float _20_qt_Opacity : packoffset(c4);
    float _20_time : packoffset(c4.y);
    float2 _20_size : packoffset(c4.z);
    float4 _20_values : packoffset(c5);
    float4 _20_more : packoffset(c6);
    float4 _20_color1 : packoffset(c7);
    float4 _20_color2 : packoffset(c8);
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

float mod(float x, float y)
{
    return x - y * floor(x / y);
}

float2 mod(float2 x, float2 y)
{
    return x - y * floor(x / y);
}

float3 mod(float3 x, float3 y)
{
    return x - y * floor(x / y);
}

float4 mod(float4 x, float4 y)
{
    return x - y * floor(x / y);
}

float aspect()
{
    float _32;
    if (_20_size.y > 0.0f)
    {
        _32 = _20_size.x / _20_size.y;
    }
    else
    {
        _32 = 1.0f;
    }
    return _32;
}

float2 mirrored(float2 uv)
{
    return 1.0f.xx - abs(1.0f.xx - mod(uv, 2.0f.xx));
}

void frag_main()
{
    float2 stretch = float2(aspect(), 1.0f);
    float2 centre = 0.5f.xx + (float2(_20_values.z, _20_values.w) * 0.5f);
    float2 off = (qt_TexCoord0 - centre) * stretch;
    float slice = 6.283185482025146484375f / max(2.0f, floor(_20_values.y + 0.5f));
    float angle = mod(atan2(off.y, off.x) - ((_20_time * _20_values.x) * 0.699999988079071044921875f), slice);
    angle = abs(angle - (slice * 0.5f));
    float reach = length(off) * (1.39999997615814208984375f + (0.25f * sin((_20_time * _20_values.x) * 1.2999999523162841796875f)));
    float2 uv = centre + ((float2(cos(angle), sin(angle)) * reach) / stretch);
    float2 param = uv;
    fragColor = source.Sample(_source_sampler, mirrored(param)) * _20_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
