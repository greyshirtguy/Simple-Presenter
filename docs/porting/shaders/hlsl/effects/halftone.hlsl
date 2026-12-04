cbuffer buf : register(b0)
{
    row_major float4x4 _77_qt_Matrix : packoffset(c0);
    float _77_qt_Opacity : packoffset(c4);
    float _77_time : packoffset(c4.y);
    float2 _77_size : packoffset(c4.z);
    float4 _77_values : packoffset(c5);
    float4 _77_more : packoffset(c6);
    float4 _77_color1 : packoffset(c7);
    float4 _77_color2 : packoffset(c8);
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
    float4 _40;
    if (c.w > 0.0f)
    {
        _40 = float4(c.xyz / c.w.xxx, c.w);
    }
    else
    {
        _40 = 0.0f.xxxx;
    }
    return _40;
}

float perPixel()
{
    return max(_77_size.y, 1.0f) / 1080.0f;
}

float screen(float amount, float _degrees, float2 px, float softness)
{
    float a = radians(_degrees);
    float2 turned = mul(px, float2x2(float2(cos(a), -sin(a)), float2(sin(a), cos(a))));
    float cell = max(3.0f, 7.0f * perPixel());
    float2 local = (frac(turned / cell.xx) - 0.5f.xx) * cell;
    float radius = (sqrt(clamp(amount, 0.0f, 1.0f)) * cell) * 0.707099974155426025390625f;
    return 1.0f - smoothstep(radius - softness, radius + softness, length(local));
}

float4 premultiplied(float3 rgb, float a)
{
    return float4(clamp(rgb, 0.0f.xxx, 1.0f.xxx) * a, a);
}

void frag_main()
{
    float4 param = source.Sample(_source_sampler, qt_TexCoord0);
    float4 c = straight(param);
    float3 cmy = 1.0f.xxx - c.xyz;
    float black = min(cmy.x, min(cmy.y, cmy.z)) * clamp(_77_values.y * 0.5f, 0.0f, 1.0f);
    cmy = clamp(cmy - (black * clamp(_77_values.z, 0.0f, 1.0f)).xxx, 0.0f.xxx, 1.0f.xxx);
    float2 px = qt_TexCoord0 * _77_size;
    float softness = lerp(1.60000002384185791015625f, 0.25f, clamp(_77_values.x, 0.0f, 1.0f));
    float param_1 = cmy.x;
    float param_2 = 15.0f;
    float2 param_3 = px;
    float param_4 = softness;
    float param_5 = cmy.y;
    float param_6 = 75.0f;
    float2 param_7 = px;
    float param_8 = softness;
    float param_9 = cmy.z;
    float param_10 = 0.0f;
    float2 param_11 = px;
    float param_12 = softness;
    float3 inks = float3(screen(param_1, param_2, param_3, param_4), screen(param_5, param_6, param_7, param_8), screen(param_9, param_10, param_11, param_12));
    float param_13 = black;
    float param_14 = 45.0f;
    float2 param_15 = px;
    float param_16 = softness;
    float3 rgb = (1.0f.xxx - inks) * (1.0f - screen(param_13, param_14, param_15, param_16));
    float3 param_17 = rgb;
    float param_18 = c.w;
    fragColor = premultiplied(param_17, param_18) * _77_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
