cbuffer buf : register(b0)
{
    row_major float4x4 _37_qt_Matrix : packoffset(c0);
    float _37_qt_Opacity : packoffset(c4);
    float2 _37_size : packoffset(c4.z);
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

float3 pixel(float column, float row)
{
    return source.Sample(_source_sampler, float2((column + 0.5f) / _37_size.x, (row + 0.5f) / _37_size.y)).xyz;
}

float brightness(float3 colour)
{
    return 0.062745101749897003173828125f + (dot(colour, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)) * 0.8588235378265380859375f);
}

float2 colourOf(float column, float row)
{
    float param = column;
    float param_1 = row;
    float param_2 = column + 1.0f;
    float param_3 = row;
    float param_4 = column;
    float param_5 = row + 1.0f;
    float param_6 = column + 1.0f;
    float param_7 = row + 1.0f;
    float3 colour = (((pixel(param, param_1) + pixel(param_2, param_3)) + pixel(param_4, param_5)) + pixel(param_6, param_7)) * 0.25f;
    return float2(0.501960813999176025390625f + (dot(colour, float3(-0.11457200348377227783203125f, -0.385428011417388916015625f, 0.5f)) * 0.878431379795074462890625f), 0.501960813999176025390625f + (dot(colour, float3(0.5f, -0.454153001308441162109375f, -0.045846998691558837890625f)) * 0.878431379795074462890625f));
}

void frag_main()
{
    float column = floor((qt_TexCoord0.x * _37_size.x) * 0.25f);
    float row = floor((qt_TexCoord0.y * _37_size.y) * 1.5f);
    float first = column * 4.0f;
    if (row < _37_size.y)
    {
        float param = first;
        float param_1 = row;
        float3 param_2 = pixel(param, param_1);
        float param_3 = first + 1.0f;
        float param_4 = row;
        float3 param_5 = pixel(param_3, param_4);
        float param_6 = first + 2.0f;
        float param_7 = row;
        float3 param_8 = pixel(param_6, param_7);
        float param_9 = first + 3.0f;
        float param_10 = row;
        float3 param_11 = pixel(param_9, param_10);
        fragColor = float4(brightness(param_2), brightness(param_5), brightness(param_8), brightness(param_11));
    }
    else
    {
        float top = (row - _37_size.y) * 2.0f;
        float param_12 = first;
        float param_13 = top;
        float param_14 = first + 2.0f;
        float param_15 = top;
        fragColor = float4(colourOf(param_12, param_13), colourOf(param_14, param_15));
    }
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
