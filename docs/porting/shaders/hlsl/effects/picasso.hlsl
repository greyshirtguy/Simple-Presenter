cbuffer buf : register(b0)
{
    row_major float4x4 _92_qt_Matrix : packoffset(c0);
    float _92_qt_Opacity : packoffset(c4);
    float _92_time : packoffset(c4.y);
    float2 _92_size : packoffset(c4.z);
    float4 _92_values : packoffset(c5);
    float4 _92_more : packoffset(c6);
    float4 _92_color1 : packoffset(c7);
    float4 _92_color2 : packoffset(c8);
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
    float _100;
    if (_92_size.y > 0.0f)
    {
        _100 = _92_size.x / _92_size.y;
    }
    else
    {
        _100 = 1.0f;
    }
    return _100;
}

float hash(float2 p)
{
    return frac(sin(dot(p, float2(127.09999847412109375f, 311.70001220703125f))) * 43758.546875f);
}

float2 seedOf(float2 cell)
{
    float2 param = cell;
    float2 param_1 = cell + 17.299999237060546875f.xx;
    float2 rand = float2(hash(param), hash(param_1));
    return (cell + 0.5f.xx) + (sin(((_92_time * _92_values.x) * 2.0f).xx + (rand * 6.283185482025146484375f)) * 0.4000000059604644775390625f);
}

float2 mirrored(float2 uv)
{
    return 1.0f.xx - abs(1.0f.xx - mod(uv, 2.0f.xx));
}

float4 straight(float4 c)
{
    float4 _44;
    if (c.w > 0.0f)
    {
        _44 = float4(c.xyz / c.w.xxx, c.w);
    }
    else
    {
        _44 = 0.0f.xxxx;
    }
    return _44;
}

float4 premultiplied(float3 rgb, float a)
{
    return float4(clamp(rgb, 0.0f.xxx, 1.0f.xxx) * a, a);
}

void frag_main()
{
    float2 p = (qt_TexCoord0 * float2(aspect(), 1.0f)) * 9.0f;
    float2 base = floor(p);
    float nearest = 10.0f;
    float second = 10.0f;
    float2 owner = base;
    for (int y = -1; y <= 1; y++)
    {
        for (int x = -1; x <= 1; x++)
        {
            float2 cell = base + float2(float(x), float(y));
            float2 param = cell;
            float d = distance(p, seedOf(param));
            if (d < nearest)
            {
                second = nearest;
                nearest = d;
                owner = cell;
            }
            else
            {
                if (d < second)
                {
                    second = d;
                }
            }
        }
    }
    float2 param_1 = owner + 3.099999904632568359375f.xx;
    float2 param_2 = owner + 5.69999980926513671875f.xx;
    float2 shift = (float2(hash(param_1), hash(param_2)) - 0.5f.xx) * 0.0500000007450580596923828125f;
    float2 param_3 = qt_TexCoord0 + shift;
    float4 param_4 = source.Sample(_source_sampler, mirrored(param_3));
    float4 c = straight(param_4);
    float edge = smoothstep(0.0f, 0.07999999821186065673828125f, second - nearest);
    float3 param_5 = c.xyz * (0.699999988079071044921875f + (0.300000011920928955078125f * edge));
    float param_6 = c.w;
    fragColor = premultiplied(param_5, param_6) * _92_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
