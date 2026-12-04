cbuffer buf : register(b0)
{
    row_major float4x4 _35_qt_Matrix : packoffset(c0);
    float _35_qt_Opacity : packoffset(c4);
    float _35_invert : packoffset(c4.y);
    float _35_saturation : packoffset(c4.z);
    float4 _35_base : packoffset(c5);
    float4 _35_over : packoffset(c6);
};

Texture2D<float4> source : register(t0);
SamplerState _source_sampler : register(s0);
Texture2D<float4> mask : register(t1);
SamplerState _mask_sampler : register(s1);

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

void frag_main()
{
    float4 behind = source.Sample(_source_sampler, qt_TexCoord0);
    float3 colour = behind.xyz + (_35_base.xyz * (1.0f - behind.w));
    colour = _35_over.xyz + (colour * (1.0f - _35_over.w));
    colour = lerp(colour, 1.0f.xxx - colour, _35_invert.xxx);
    float grey = dot(colour, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f));
    colour = clamp(lerp(grey.xxx, colour, _35_saturation.xxx), 0.0f.xxx, 1.0f.xxx);
    float shown = mask.Sample(_mask_sampler, qt_TexCoord0).w;
    fragColor = (float4(colour, 1.0f) * shown) * _35_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
