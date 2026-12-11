#ifndef CDOF_HIGHLIGHT_GLOW_HLSLI
#define CDOF_HIGHLIGHT_GLOW_HLSLI
uint2 HighlightGlowDimensions() { return max((uint2(SharedData::BufferDim.xy)+3u)/4u,uint2(1,1)); }
float3 GlowSceneSample(float2 uv)
{
    return max(TexColor.SampleLevel(LinearSampler, GetInputUV(saturate(uv)), 0).rgb, 0.0f);
}
[numthreads(8,8,1)] void CS_HighlightGlowExtract(uint2 id : SV_DispatchThreadID)
{
    uint2 dims=HighlightGlowDimensions();
    if(any(id>=dims)) return;
    float2 center=(float2(id)*4.0f+2.0f)*SharedData::BufferDim.zw;
    float2 ring=16.0f*max(SharedData::BufferDim.y/1080.0f,0.5f)*SharedData::BufferDim.zw;
    float surround=0.25f*Color::RGBToLuminance(
        GlowSceneSample(center+float2(ring.x,0))+GlowSceneSample(center-float2(ring.x,0))+
        GlowSceneSample(center+float2(0,ring.y))+GlowSceneSample(center-float2(0,ring.y)));
    float3 sum=0;
    [unroll] for(uint y=0;y<4;++y) [unroll] for(uint x=0;x<4;++x) {
        uint2 p=min(id*4u+uint2(x,y),uint2(SharedData::BufferDim.xy)-1u);
        float2 uv=(float2(p)+0.5f)*SharedData::BufferDim.zw;
        float3 sampleColor=GlowSceneSample(uv);
        float luma=Color::RGBToLuminance(sampleColor);
        float weight=HighlightGlowSourceWeight(luma,surround,ReflectionHighlightThreshold)*GetSkyHighlightEligibility(uv);
        float3 boosted=AccentuateWhites(sampleColor,uv)*weight;
        // Bound individual seeds before filtering; preserve their colour ratios.
        boosted*=min(1.0f,8.0f/max(Color::RGBToLuminance(boosted),0.0001f));
        sum+=boosted;
    }
    RWTexOut[id]=float4(sum/16.0f,1);
}
float3 FilterHighlightGlow(uint2 id, float2 axis)
{
    uint2 dims=HighlightGlowDimensions();
    float2 uv=(float2(id)+0.5f)/float2(dims);
    float extent=clamp(HighlightGlowRadius,8.0f,80.0f)*max(SharedData::BufferDim.y/1080.0f,0.5f);
    float2 stepUV=axis*(extent/16.0f)/float2(dims);
    const float weights[5]={0.20416369f,0.18017382f,0.12383154f,0.06628225f,0.02763055f};
    float2 lo=0.5f/float2(dims),hi=1.0f-lo;
    float3 sum=TexColor.SampleLevel(LinearSampler,clamp(uv,lo,hi),0).rgb*weights[0];
    [unroll] for(int i=1;i<5;++i) {
        sum+=(TexColor.SampleLevel(LinearSampler,clamp(uv+stepUV*i,lo,hi),0).rgb+
              TexColor.SampleLevel(LinearSampler,clamp(uv-stepUV*i,lo,hi),0).rgb)*weights[i];
    }
    return sum;
}
[numthreads(8,8,1)] void CS_HighlightGlowHorizontal(uint2 id : SV_DispatchThreadID)
{
    if(any(id>=HighlightGlowDimensions())) return;
    RWTexOut[id]=float4(FilterHighlightGlow(id,float2(1,0)),1);
}
[numthreads(8,8,1)] void CS_HighlightGlowVertical(uint2 id : SV_DispatchThreadID)
{
    if(any(id>=HighlightGlowDimensions())) return;
    RWTexOut[id]=float4(FilterHighlightGlow(id,float2(0,1)),1);
}
[numthreads(8,8,1)] void CS_HighlightsOnly(uint2 id : SV_DispatchThreadID)
{
    if(IsOutsideFullResolution(id)) return;
    float2 uv=(float2(id)+0.5f)*SharedData::BufferDim.zw;
    float3 result=AccentuateWhites(TexColor[GetInputPixel(id)].rgb,uv);
    if(HighlightGlowStrength>0.0f) {
        float2 dims=float2(HighlightGlowDimensions());
        result+=TexFarGatherColor3.SampleLevel(LinearSampler,clamp(uv,0.5f/dims,1.0f-0.5f/dims),0).rgb*HighlightGlowStrength;
    }
    RWTexOut[id]=float4(result,1);
}
#endif
