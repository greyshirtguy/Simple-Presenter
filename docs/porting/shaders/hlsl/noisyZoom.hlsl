cbuffer buf : register(b0)
{
    row_major float4x4 _31_qt_Matrix : packoffset(c0);
    float _31_qt_Opacity : packoffset(c4);
    float _31_progress : packoffset(c4.y);
};

Texture2D<float4> fromTex : register(t0);
SamplerState _fromTex_sampler : register(s0);
Texture2D<float4> toTex : register(t1);
SamplerState _toTex_sampler : register(s1);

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

float random(float2 at)
{
    return frac(sin(dot(at, float2(12.98980045318603515625f, 78.233001708984375f))) * 43758.546875f);
}

void frag_main()
{
    float swell = sin(3.1415927410125732421875f * _31_progress);
    swell *= swell;
    float2 param = qt_TexCoord0;
    float zoom = 1.0f - ((0.1599999964237213134765625f * swell) * lerp(0.550000011920928955078125f, 1.0f, random(param)));
    float2 uv = ((qt_TexCoord0 - 0.5f.xx) * zoom) + 0.5f.xx;
    fragColor = lerp(fromTex.Sample(_fromTex_sampler, uv), toTex.Sample(_toTex_sampler, uv), _31_progress.xxxx) * _31_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
