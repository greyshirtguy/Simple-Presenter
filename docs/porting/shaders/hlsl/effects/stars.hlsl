cbuffer buf : register(b0)
{
    row_major float4x4 _85_qt_Matrix : packoffset(c0);
    float _85_qt_Opacity : packoffset(c4);
    float _85_time : packoffset(c4.y);
    float2 _85_size : packoffset(c4.z);
    float4 _85_values : packoffset(c5);
    float4 _85_more : packoffset(c6);
    float4 _85_color1 : packoffset(c7);
    float4 _85_color2 : packoffset(c8);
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
    float4 _37;
    if (c.w > 0.0f)
    {
        _37 = float4(c.xyz / c.w.xxx, c.w);
    }
    else
    {
        _37 = 0.0f.xxxx;
    }
    return _37;
}

float aspect()
{
    float _93;
    if (_85_size.y > 0.0f)
    {
        _93 = _85_size.x / _85_size.y;
    }
    else
    {
        _93 = 1.0f;
    }
    return _93;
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
    float2 off = (qt_TexCoord0 - 0.5f.xx) * float2(aspect(), 1.0f);
    float glow = 0.0f;
    for (int layer = 0; layer < 4; layer++)
    {
        float n = float(layer);
        float depth = frac((n * 0.25f) + ((_85_time * _85_values.x) * 0.0199999995529651641845703125f));
        float2 p = (off * lerp(24.0f, 1.5f, depth)) + (n * 7.30000019073486328125f).xx;
        float2 cell = floor(p);
        float2 param_1 = cell + 1.7000000476837158203125f.xx;
        float2 param_2 = cell + 3.099999904632568359375f.xx;
        float2 at = (float2(hash(param_1), hash(param_2)) - 0.5f.xx) * 0.699999988079071044921875f;
        float star = 1.0f - smoothstep(0.0f, 0.02999999932944774627685546875f + (0.070000000298023223876953125f * depth), length((frac(p) - 0.5f.xx) - at));
        float2 param_3 = cell;
        glow += (((star * step(0.64999997615814208984375f, hash(param_3))) * depth) * (1.0f - smoothstep(0.85000002384185791015625f, 1.0f, depth)));
    }
    float3 rgb = lerp(c.xyz, (c.xyz * 0.3499999940395355224609375f) + glow.xxx, clamp(_85_values.y, 0.0f, 1.0f).xxx);
    float3 param_4 = rgb;
    float param_5 = max(c.w, clamp(glow * _85_values.y, 0.0f, 1.0f));
    fragColor = premultiplied(param_4, param_5) * _85_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
