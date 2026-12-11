////////////////////////////////////////////////////////////////////////////////////////////////////
// Modified by Jiaye
////////////////////////////////////////////////////////////////////////////////////////////////////
//
// Cinematic Depth of Field shader, using scatter-as-gather for ReShade 3.x+
// By Frans Bouma, aka Otis / Infuse Project (Otis_Inf)
// https://fransbouma.com
//
// This shader has been released under the following license:
//
// Copyright (c) 2018-2022 Frans Bouma
// All rights reserved.
//
// Redistribution and use in source and binary forms, with or without
// modification, are permitted provided that the following conditions are met:
//
// * Redistributions of source code must retain the above copyright notice, this
//   list of conditions and the following disclaimer.
//
// * Redistributions in binary form must reproduce the above copyright notice,
//   this list of conditions and the following disclaimer in the documentation
//   and/or other materials provided with the distribution.
//
// THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
// AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
// IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
// DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE
// FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
// DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR
// SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
// CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
// OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
// OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
////////////////////////////////////////////////////////////////////////////////////////////////////
//
// Original shader version history:
// 16-aug-2023:	   v1.2.10: Added Cone Overlap support so the HDR conversion first desaturates the colors so channels with a high value don't
//                          exponentially boost to irrealistic values. Contributed by MartyMcFly.
// 26-jun-2023:	   v1.2.9:  Found a way to compensate for edges on close to in-focus geometry shimmering through which were otherwise only removable with the NearFarDistanceCompensation added
//                          in the previous version
// 13-jun-2023:    v1.2.8:  Added the NearFarDistanceCompensation slider for compensating hard edges on geometry that's out of focus but close to the in-focus plane
// 24-jan-2023:    v1.2.7:  Added custom shape support for bokeh highlights. The included shapes were created by Moyevka, Murchalloo, K-putt and others.
// 11-nov-2022:    v1.2.6:  Added bokeh sharpening.
// 28-mar-2022:    v1.2.5:  Made the pre-blur pass optional, as it's not really needed anymore for qualities higher than 4 and reasonable blur values.
// 15-mar-2022:    v1.2.4:  Corrected the LDR to HDR and HDR to LDR conversion functions so they now apply proper gamma correct and boost, so hue shifts are limited now as long
//                          as the highlight boost is kept <= 1
//                          Added Gamma factor for advanced highlight tweaking.
// 11-mar-2022:    v1.2.3:  Changed the sampling stages to use full HDR so there's no more back/forth calculations to SDR along the way. Highlight boost is now
//                          better and upper range has been cranked up.
// 26-feb-2022:    v1.2.2:  Made the highlight boost also be able to go to -1 to dim highlights a bit in bright scenes.
// 22-feb-2022:    v1.2.1:  Removed highlight amplification and properly implemented reinhard-esk de/re-tonemapping for proper highlight calculations. Thanks Marty McFly for the tips.
//                          (1.2.1) small adjustment, added a boost for the highlights which could help in dimly lit scenes. Based on simple levels math.
// 01-jan-2021:    v1.1.19: Corrected PS_PostSmoothing2AndFocusing's signature as it contained a redundant argument which caused warnings in newer versions of reshade.
// 23-oct-2020:    v1.1.18: Near-plane bleed blurred the unblurred far plane which leads to artifacts around edges in some cases. This has been rolled back to the earlier versions of
//                          using the blurred far plane (if any). Also added mirroring to the samplers so edges of the screen aren't blurring darker into the result but should be much smoother.
// 26-mar-2020:    v1.1.17: FreeStyle support added (not yet ansel superres compatible). Fixed issue with far plane highlight causing near plane edge pixels getting highlighted.
// 15-mar-2020:    v1.1.16: Dithering added for low-luma areas to avoid banding. (Contributed by Prod80)
// 03-feb-2020:    v1.1.15: Experimental near plane edge blur improvements.
// 04-oct-2019:    v1.1.14: Fine-tuning of near plane blur using smaller tiles.
// 23-jun-2019:    v1.1.13: Cleanup of highlight code, reimplementing of luma boost / highlightblending. Removal of unnecessary controls.
// 13-jun-2019:    v1.1.12: Bugfix in maxColor blending in near/far blur: no more dirty edges on large highlighted areas.
// 10-jun-2019:	   v1.1.11: Added new weight calculation, added near-plane highlight normalization.
// 25-may-2019:	   v1.1.10: Added white boost/correction in gathering passes to have lower-intensity highlights become less prominent.
//							Added further weight adjustment tweaks. Changed highlight defaults to utilize code changed in 1.1.9/1.1.10
// 24-may-2019:		v1.1.9: Better near-plane bleed mask. Better far plane pixel weights so more samples get accepted.
// 02-mar-2019: 	v1.1.8: Added anamorphic bokeh support, so bokehs now get stretched and rotated based on the distance from the center of the screen, with various tweaks.
// 08-jan-2019:		v1.1.7: Added 9-tap tent filter as described in [Jimenez2014) for mitigating undersampling. Implementation is from KinoBokeh (see credits below).
// 02-jan-2019:		v1.1.6: When near plane max blur is set to 0, the original fragment is now used in the near plane instead of the half-res pixel.
// 19-dec-2018:		v1.1.5: Added far plane highlight normalizing for non-gained highlights. Added tooltip for reshade v4.x
// 14-dec-2018:		v1.1.4: Far plane weight calculation tweaked a bit as near-focus plane elements could lead to hard edges which looked ugly. Highlight far plane
//							adjustments have been reworked because of this.
// 10-dec-2018:		v1.1.3: Removed averaging pass for CoC values as it resulted in noticeable wrong CoC values around edges in some TAA using games. The net result
//							was minimal anyway.
// 10-nov-2018:		v1.1.2: Near plane bugfix: tile gatherer should collect min CoC, not average of min CoC: now ends of narrow lines are properly handled too.
// 30-oct-2018:		v1.1.1: Near plane bugfix for high resolutions: it's now blurring resolution independently. Highlight bleed fix in near focus.
// 21-oct-2018:		v1.1.0: Far plane weights adjustment, half-res with upscale combiner for performance, new highlights implementation, fixed
//							pre-blur highlight smoothing.
// 10-oct-2018:		v1.0.8: Improved, tile-based near-plane bleed, optimizations, far-plane large CoC bleed limitation, Highlight dimming, fixed in-focus
// 						    bleed with post-smooth blur, fixed highlight edges, fixed pre-blur.
// 21-sep-2018:		v1.0.7: Better near-plane bleed. Optimized near plane CoC storage so less reads are needed.
//							Corrected post-blur bleed. Corrected near plane highlight bleed. Overall micro-optimizations.
// 04-sep-2018:		v1.0.6: Small fix for DX9 and autofocus.
// 17-aug-2018:		v1.0.5: Much better highlighting, higher range for manual focus
// 12-aug-2018:		v1.0.4: Finetuned the workaround for d3d9 to only affect reshade 3.4 or lower.
//							Finetuned the near highlight extrapolation a bit. Removed highlight threshold as it ruined the blur
// 10-aug-2018:		v1.0.3: Daodan's crosshair code added.
// 09-aug-2018:		v1.0.2: Added workaround for d3d9 glitch in reshade 3.4.
// 08-aug-2018:		v1.0.1: namespace addition for samplers/textures.
// 08-aug-2018:		v1.0.0: beta. Feature complete.
//
////////////////////////////////////////////////////////////////////////////////////////////////////
// Additional credits:
// Reinhard de/retonemapping for highlighting information thanks to Marty McFly.
// Gaussian blur code based on the Gaussian blur ReShade shader by Ioxa
// Thanks to Daodan for the crosshair code in the focus helper.
// 9 tap tent filter is from KinoBokeh Copyright (C) 2015 Keijiro Takahashi. MIT licensed. See file below for details.
//       Ref:  https://github.com/keijiro/KinoBokeh/blob/master/Assets/Kino/Bokeh/Shader/Composition.cginc
// Thanks to Prod80 for contributing dithering in combiner to avoid banding in low-luma blurred areas.
////////////////////////////////////////////////////////////////////////////////////////////////////
// References:
//
// [Lee2008]		Sungkil Lee, Gerard Jounghyun Kim, and Seungmoon Choi: Real-Time Depth-of-Field Rendering Using Point Splatting
//					on Per-Pixel Layers.
//					https://pdfs.semanticscholar.org/80f6/f40fe971eddc810c3c86fca6fdfe5c0fdd76.pdf
//
// [Jimenez2014]	Jorge Jimenez, Sledgehammer Games: Next generation post processing in Call of Duty Advanced Warfare, SIGGRAPH2014
//					http://www.iryoku.com/next-generation-post-processing-in-call-of-duty-advanced-warfare
//
// [Nilsson2012]	Filip Nilsson: Implementing realistic depth of field in OpenGL.
//					http://fileadmin.cs.lth.se/cs/education/edan35/lectures/12dof.pdf
////////////////////////////////////////////////////////////////////////////////////////////////////

#include "Common/Color.hlsli"
#include "Common/Game.hlsli"
#include "Common/Math.hlsli"
#include "Common/SharedData.hlsli"
#include "Common/ReflectionHighlights.hlsli"

RWTexture2D<float4> RWTexOut : register(u0);
RWTexture2D<uint> RWSubjectMask : register(u1);
RWTexture2D<float> RWFocus : register(u1);
RWTexture2D<float> RWTexCoC : register(u2);

SamplerState LinearSampler : register(s0);

Texture2D<float4> TexColor : register(t0);
Texture2D<float> TexPreviousFocus : register(t1);
Texture2D<float> DepthTexture : register(t2);
Texture2D<float> TexCoCInput : register(t3);
Texture2D<float> TexCoCBlurredInput : register(t4);
Texture2D<float4> TexFarBlur : register(t5);
Texture2D<float4> TexNearBlur : register(t6);
Texture2D<float4> TexPostSmoothInput : register(t7);
Texture2D<float4> TexFarGatherColor1 : register(t8);
Texture2D<float4> TexFarGatherColor2 : register(t9);
Texture2D<float4> TexFarGatherColor3 : register(t10);
Texture2D<float> SkyMaskDepthTexture : register(t11);
// Test25: DX11 X24/X32_TYPELESS_G8 stencil views expose stencil in G.
Texture2D<uint2> SubjectStencilTexture : register(t12);
Texture2D<uint2> SubjectStencilLayer1 : register(t13);
Texture2D<uint2> SubjectStencilLayer2 : register(t14);
Texture2D<uint2> SubjectStencilLayer3 : register(t15);

cbuffer DoFCB : register(b1)
{
	float TransitionSpeed;
	float2 FocusCoord;
	float ManualFocusPlane;
	float FocalLength;
	float FNumber;
	float FarPlaneMaxBlur;
	float NearPlaneMaxBlur;
	float BlurQuality;
	float NearFarDistanceCompensation;
	float BokehBusyFactor;
	float HighlightBoost;
	float PostBlurSmoothing;
	uint HighlightShape;
	float HighlightShapeRotationAngle;
	float PetzvalStrength;
	uint AutoFocus;
	float AutoFocusOffsetPlane;
	uint TargetGuardEnabled;
	float ApertureShapeStrength;
	float2 TargetGuardCenter;
	float2 TargetGuardRadius;
	float NearFocusRangeMeters;
	float FarFocusRangeMeters;
	uint ApertureBlades;
	float ApertureRoundness;
	float2 HeadGuardCenter;
	float HeadGuardRadius;
	uint KeepSkySharp;
	float2 TargetGuardAxis;
	uint ExperimentalTransparencyMode;
	uint ApertureOptions;
	uint StarburstEnabled;
	uint StarburstRays;
	float StarburstStrength;
	float StarburstLength;
	float HighlightExtractionThreshold;
	float StarburstRotationAngle;
	float BokehCoreFill;
	float StarburstWideFlareSuppression;
	float StarburstStrongLightSuppression;
	float StarburstHighlightSensitivity;
	float2 StarburstPadding;
    float ReflectionHighlightBoost;
    float ReflectionHighlightThreshold;
    float HighlightGlowStrength;
    float HighlightGlowRadius;
};

cbuffer SilhouetteCB : register(b2)
{
	float4 SilhouetteColor;
	float4 SilhouetteBackgroundColor;
	uint SilhouetteSmoothEdges;
	uint3 SilhouettePadding;
};

cbuffer DepthFrameCB : register(b3)
{
	float4 DepthFrameColor;
	// x/y = side and top/bottom size, z = opacity, w = frame-edge softness.
	float4 DepthFrameParameters;
	// xy = body centre, zw = body radius.
	float4 DepthFrameGuardCenterRadius;
	// xy = head-to-feet half-axis, z = subject expansion, w = target distance in metres.
	float4 DepthFrameGuardAxisExpansion;
	// xy = head centre, z = head radius.
	float4 DepthFrameHeadData;
	// x = style, y = subject breakout, z = mask source
	// (0 none, 1 projected actor + depth classifier).
	uint4 DepthFrameOptions;
	float4 DepthFrameGuardSegments[12];
	float4 DepthFrameGuardSegmentRadii[3];
	float4 DepthFrameEdgeAdjustment;
};

cbuffer DepthFrameMaskCB : register(b4)
{
	uint DepthFrameMaskExpansionRadius;
	uint3 DepthFrameMaskPadding;
};

#define SENSOR_SIZE 0.024f

static const float blurPixelSizeLength = length(SharedData::BufferDim.zw) * 0.5f;
static const float invBlurPixelSizeLength = 1.0f / blurPixelSizeLength;

uint2 GetFullResolutionDimensions()
{
	return max(uint2(1, 1), uint2(SharedData::BufferDim.xy));
}

uint2 GetHalfResolutionDimensions()
{
	return max(uint2(1, 1), uint2(SharedData::BufferDim.xy * 0.5f));
}

bool IsOutsideFullResolution(uint2 pixel)
{
	return any(pixel >= GetFullResolutionDimensions());
}

bool IsOutsideHalfResolution(uint2 pixel)
{
	return any(pixel >= GetHalfResolutionDimensions());
}

float2 ClampToTexelCentres(float2 uv, float2 texelSize)
{
	float2 halfTexel = texelSize * 0.5f;
	return clamp(uv, halfTexel, 1.0f - halfTexel);
}

float2 ClampFullResolutionUV(float2 uv)
{
	return ClampToTexelCentres(uv, SharedData::BufferDim.zw);
}

float2 ClampHalfResolutionUV(float2 uv)
{
	return ClampToTexelCentres(uv, rcp(float2(GetHalfResolutionDimensions())));
}

uint2 GetInputPixel(uint2 renderPixel)
{
	return renderPixel + uint2(SharedData::InputRegion.xy);
}

float2 GetInputUV(float2 renderUV)
{
	float2 clampedRenderUV = ClampFullResolutionUV(renderUV);
	return (SharedData::InputRegion.xy + clampedRenderUV * SharedData::BufferDim.xy) *
	       SharedData::InputRegion.zw;
}

uint2 ClampFullResolutionPixel(int2 pixel)
{
	return uint2(clamp(pixel, int2(0, 0), int2(GetFullResolutionDimensions()) - 1));
}

uint2 ClampHalfResolutionPixel(int2 pixel)
{
	return uint2(clamp(pixel, int2(0, 0), int2(GetHalfResolutionDimensions()) - 1));
}

struct FocusInfo
{
	float2 texcoord;
	float focusDepth;
	float focusDepthInM;
	float focusDepthInMM;
	float pixelSizeLength;
	float nearPlaneInMM;
	float farPlaneInMM;
};

struct DiscBlurInfo
{
	float2 texcoord;
	float numberOfRings;
	float farPlaneMaxBlurInPixels;
	float nearPlaneMaxBlurInPixels;
	float cocFactorPerPixel;
	float highlightBoostFactor;
};

float2 GetPrivateDepthScale()
{
	// Older DLLs leave these constant-buffer slots at zero.
	return all(SharedData::DepthScale > 0.0f) ? SharedData::DepthScale : float2(1.0f, 1.0f);
}

float GetDepth(float2 uv)
{
	float2 depthUV = GetInputUV(uv);
	float2 scale = GetPrivateDepthScale();
	if (any(scale != 1.0f))
	{
		float2 halfTexel = 0.5f * SharedData::InputRegion.zw;
		float2 lastCentre = floor(scale / SharedData::InputRegion.zw + 0.5f) *
			SharedData::InputRegion.zw - halfTexel;
		depthUV = clamp(depthUV * scale, halfTexel, max(halfTexel, lastCentre));
	}
	float depth = DepthTexture.SampleLevel(LinearSampler, depthUV, 0);
	depth = SharedData::GetScreenDepth(depth) * GAME_UNIT_TO_M * 0.001f;  // in KM
	return max(depth, 1e-6);
}

float GetDualDepthTransparencyCandidate(uint2 renderPixel)
{
	if (ExperimentalTransparencyMode == 0)
		return 0.0f;

	// Test6's conservative signal: main depth contains a nearer surface while the
	// fallback depth sees farther scenery. Restrict it to the current focus
	// neighbourhood so unrelated distant alpha-tested foliage is not restored.
	uint2 inputPixel = GetInputPixel(renderPixel);
	float rawMainDepth = SkyMaskDepthTexture[inputPixel];
	if (SharedData::IsClearDepth(rawMainDepth))
		return 0.0f;

	float rawFallbackDepth = DepthTexture[uint2((float2(inputPixel) + 0.5f) * GetPrivateDepthScale())];
	float fallbackDepth = max(SharedData::GetScreenDepth(rawFallbackDepth) * GAME_UNIT_TO_M * 0.001f, 1e-6f);
	float mainDepth = max(SharedData::GetScreenDepth(rawMainDepth) * GAME_UNIT_TO_M * 0.001f, 1e-6f);
	float separation = fallbackDepth - mainDepth;
	float mismatchStart = max(0.00015f, mainDepth * 0.005f);
	float mismatchFull = max(0.00150f, mainDepth * 0.050f);
	float mismatch = smoothstep(mismatchStart, mismatchFull, separation);

	float focusDepth = max(TexPreviousFocus[uint2(0, 0)], 1e-6f);
	float focusDelta = abs(mainDepth - focusDepth);
	float focusStart = max(0.00025f, focusDepth * 0.050f);
	float focusEnd = max(0.00250f, focusDepth * 0.350f);
	float focusNeighbourhood = 1.0f - smoothstep(focusStart, focusEnd, focusDelta);
	return mismatch * focusNeighbourhood;
}

void GetOriginalSceneBands(
	uint2 renderPixel,
	out float3 fineDetail,
	out float3 mediumBand,
	out float fineContrast)
{
	// t8 is rebound to the untouched full-resolution scene for the final pass.
	// Split compact detail from a wider fabric band; never restore the complete
	// source texel, which would also restore sharp scenery visible through a veil.
	int2 pixel = int2(renderPixel);
	float3 centre = TexFarGatherColor1[GetInputPixel(renderPixel)].rgb;
	float3 innerLowPass = centre * 4.0f;
	innerLowPass += TexFarGatherColor1[GetInputPixel(ClampFullResolutionPixel(pixel + int2(1, 0)))].rgb * 2.0f;
	innerLowPass += TexFarGatherColor1[GetInputPixel(ClampFullResolutionPixel(pixel + int2(-1, 0)))].rgb * 2.0f;
	innerLowPass += TexFarGatherColor1[GetInputPixel(ClampFullResolutionPixel(pixel + int2(0, 1)))].rgb * 2.0f;
	innerLowPass += TexFarGatherColor1[GetInputPixel(ClampFullResolutionPixel(pixel + int2(0, -1)))].rgb * 2.0f;
	innerLowPass += TexFarGatherColor1[GetInputPixel(ClampFullResolutionPixel(pixel + int2(1, 1)))].rgb;
	innerLowPass += TexFarGatherColor1[GetInputPixel(ClampFullResolutionPixel(pixel + int2(-1, 1)))].rgb;
	innerLowPass += TexFarGatherColor1[GetInputPixel(ClampFullResolutionPixel(pixel + int2(1, -1)))].rgb;
	innerLowPass += TexFarGatherColor1[GetInputPixel(ClampFullResolutionPixel(pixel + int2(-1, -1)))].rgb;
	innerLowPass += TexFarGatherColor1[GetInputPixel(ClampFullResolutionPixel(pixel + int2(2, 0)))].rgb;
	innerLowPass += TexFarGatherColor1[GetInputPixel(ClampFullResolutionPixel(pixel + int2(-2, 0)))].rgb;
	innerLowPass += TexFarGatherColor1[GetInputPixel(ClampFullResolutionPixel(pixel + int2(0, 2)))].rgb;
	innerLowPass += TexFarGatherColor1[GetInputPixel(ClampFullResolutionPixel(pixel + int2(0, -2)))].rgb;
	innerLowPass *= 0.05f;

	float3 outerLowPass = 0.0f;
	outerLowPass += TexFarGatherColor1[GetInputPixel(ClampFullResolutionPixel(pixel + int2(4, 0)))].rgb;
	outerLowPass += TexFarGatherColor1[GetInputPixel(ClampFullResolutionPixel(pixel + int2(-4, 0)))].rgb;
	outerLowPass += TexFarGatherColor1[GetInputPixel(ClampFullResolutionPixel(pixel + int2(0, 4)))].rgb;
	outerLowPass += TexFarGatherColor1[GetInputPixel(ClampFullResolutionPixel(pixel + int2(0, -4)))].rgb;
	outerLowPass += TexFarGatherColor1[GetInputPixel(ClampFullResolutionPixel(pixel + int2(3, 3)))].rgb;
	outerLowPass += TexFarGatherColor1[GetInputPixel(ClampFullResolutionPixel(pixel + int2(-3, 3)))].rgb;
	outerLowPass += TexFarGatherColor1[GetInputPixel(ClampFullResolutionPixel(pixel + int2(3, -3)))].rgb;
	outerLowPass += TexFarGatherColor1[GetInputPixel(ClampFullResolutionPixel(pixel + int2(-3, -3)))].rgb;
	outerLowPass *= 0.125f;

	fineDetail = centre - innerLowPass;
	mediumBand = innerLowPass - outerLowPass;
	fineContrast = length(fineDetail) / max(length(centre), 0.10f);
}

float GetAlignedTransparencyInterior(float2 uv, out float alignedCoverage)
{
	// t9 is rebound to the half-resolution pre-blur during the final pass. The
	// mask is max-reduced, so four-sided support erodes it back to a conservative
	// continuous transparent interior.
	uint width;
	uint height;
	TexFarGatherColor2.GetDimensions(width, height);
	float2 texelSize = rcp(float2(max(width, 1u), max(height, 1u)));
	float2 clampedUV = ClampToTexelCentres(uv, texelSize);
	float centre = TexFarGatherColor2.SampleLevel(LinearSampler, clampedUV, 0).a;
	alignedCoverage = saturate(centre);
	float neighbours = 1.0f;
	neighbours = min(neighbours, TexFarGatherColor2.SampleLevel(LinearSampler, ClampToTexelCentres(uv + float2(2.0f * texelSize.x, 0.0f), texelSize), 0).a);
	neighbours = min(neighbours, TexFarGatherColor2.SampleLevel(LinearSampler, ClampToTexelCentres(uv - float2(2.0f * texelSize.x, 0.0f), texelSize), 0).a);
	neighbours = min(neighbours, TexFarGatherColor2.SampleLevel(LinearSampler, ClampToTexelCentres(uv + float2(0.0f, 2.0f * texelSize.y), texelSize), 0).a);
	neighbours = min(neighbours, TexFarGatherColor2.SampleLevel(LinearSampler, ClampToTexelCentres(uv - float2(0.0f, 2.0f * texelSize.y), texelSize), 0).a);
	return alignedCoverage * smoothstep(0.15f, 0.65f, saturate(neighbours));
}

float GetSkyClearDepthMask(uint2 renderPixel)
{
	// Skyrim clears the conventional depth buffer to exactly 1.0. Geometry writes
	// a value below 1.0, while pixels left untouched by world geometry (normally
	// the sky) retain the clear value. Read the source texel directly so sampler
	// filtering cannot create a false boundary classification.
	float rawDepth = SkyMaskDepthTexture[GetInputPixel(renderPixel)];
	return SharedData::IsClearDepth(rawDepth) ? 1.0f : 0.0f;
}

float GetSilhouetteSkyMask(uint2 renderPixel)
{
	float depth = SkyMaskDepthTexture[GetInputPixel(renderPixel)];
	return (SharedData::ReverseZ != 0 ? depth <= 0.0f : depth >= 1.0f) ? 1.0f : 0.0f;
}

float GetAntialiasedSkyCoverage(uint2 renderPixel)
{
	// Silhouette mode writes its requested colours after Skyrim's image-space
	// processing, so its binary depth edge receives no later antialiasing pass.
	// Apply the validated 40% symmetric 5x5 binomial coverage only to this
	// independent pass. Normal DoF and Keep Sky Sharp remain unchanged.
	float centre = GetSilhouetteSkyMask(renderPixel);
	static const float kernel[5] = { 1.0f, 4.0f, 6.0f, 4.0f, 1.0f };
	float coverage = 0.0f;
	[unroll]
	for (int y = -2; y <= 2; ++y) {
		[unroll]
		for (int x = -2; x <= 2; ++x) {
			float weight = kernel[x + 2] * kernel[y + 2];
			coverage += GetSilhouetteSkyMask(
				ClampFullResolutionPixel(int2(renderPixel) + int2(x, y))) * weight;
		}
	}
	coverage *= (1.0f / 256.0f);
	return lerp(centre, coverage, 0.40f);
}

float GetMoonFarDepthProtection(uint2 renderPixel)
{
	if (KeepSkySharp == 0)
		return 0.0f;

	// Validated sea views place the moon at a raw-depth clear gap of 1e-7..3e-7.
	// Even the farthest water and terrain remained at
	// 3e-6 or more. Classify only pixels actually written immediately below the
	// clear-depth far-plane value: untouched sky is excluded, as are nearer occluders.
	float rawDepth = SkyMaskDepthTexture[GetInputPixel(renderPixel)];
	float clearGap = SharedData::GetFarPlaneGap(rawDepth);
	return !SharedData::IsClearDepth(rawDepth) && clearGap > 0.0f && clearGap < 1e-6f ? 1.0f : 0.0f;
}

[numthreads(8, 8, 1)] void CS_Silhouette(uint2 DTid : SV_DispatchThreadID)
{
	if (IsOutsideFullResolution(DTid))
		return;

	float skyMask = SilhouetteSmoothEdges != 0 ?
		GetAntialiasedSkyCoverage(DTid) : GetSilhouetteSkyMask(DTid);
	float3 color = lerp(SilhouetteColor.rgb, SilhouetteBackgroundColor.rgb, skyMask);
	RWTexOut[DTid] = float4(color, 1.0f);
}

float GetSkyHighlightEligibility(float2 renderUV)
{
	if (KeepSkySharp == 0)
		return 1.0f;

	// Bright-bokeh extraction and the general highlight amplifier operate on the
	// same render-space coordinates as the blur gather. Classify the corresponding
	// full-resolution source texel with the unfiltered main depth so clear sky
	// cannot become a bright-bokeh source. Ordinary gather weights remain intact.
	float2 clampedUV = ClampFullResolutionUV(renderUV);
	uint2 renderPixel = ClampFullResolutionPixel(int2(clampedUV * SharedData::BufferDim.xy));
	float rawDepth = SkyMaskDepthTexture[GetInputPixel(renderPixel)];
	float clearGap = SharedData::GetFarPlaneGap(rawDepth);
	float skyMask = SharedData::IsClearDepth(rawDepth) ? 1.0f : 0.0f;
	float moonMask = clearGap > 0.0f && clearGap < 1e-6f ? 1.0f : 0.0f;
	float skyOrMoon = max(skyMask, moonMask);
	return 1.0f - skyOrMoon;
}

float GetDeepSkyBlurBlendFromRadius(float blurRadiusInPixels)
{
	// Only mode 2 reproduces Test8's frame-uniform transition during strong far
	// blur. OFF and mode 1 keep the completed exact-sky path unchanged.
	return ExperimentalTransparencyMode == 2 ?
		smoothstep(6.0f, 16.0f, max(blurRadiusInPixels, 0.0f)) : 0.0f;
}

float GetDeepSkyBlurBlend()
{
	if (ExperimentalTransparencyMode != 2)
		return 0.0f;
	float farBlurRadiusInPixels = (max(FarPlaneMaxBlur, 0.0f) * 0.01f) * invBlurPixelSizeLength;
	return GetDeepSkyBlurBlendFromRadius(farBlurRadiusInPixels);
}

float GetSkyGatherEligibility(float2 renderUV, float deepBlurBlend)
{
	float eligibility = 1.0f;
	if (ExperimentalTransparencyMode != 2) {
		eligibility = GetSkyHighlightEligibility(renderUV);
	} else if (KeepSkySharp != 0) {
		float2 clampedUV = ClampFullResolutionUV(renderUV);
		uint2 renderPixel = ClampFullResolutionPixel(int2(clampedUV * SharedData::BufferDim.xy));
		float rawDepth = SkyMaskDepthTexture[GetInputPixel(renderPixel)];
		float clearGap = SharedData::GetFarPlaneGap(rawDepth);
		float skyMask = SharedData::IsClearDepth(rawDepth) ? 1.0f : 0.0f;
		float moonMask = clearGap > 0.0f && clearGap < 1e-6f ? 1.0f : 0.0f;
		eligibility = (1.0f - moonMask) *
			(1.0f - skyMask * (1.0f - saturate(deepBlurBlend)));
	}
	return eligibility;
}

float GetSkyRingSafety(uint2 renderPixel, int radius)
{
	int2 pixel = int2(renderPixel);
	float clearCount = 0.0f;
	clearCount += GetSkyClearDepthMask(ClampFullResolutionPixel(pixel + int2(radius, 0)));
	clearCount += GetSkyClearDepthMask(ClampFullResolutionPixel(pixel + int2(-radius, 0)));
	clearCount += GetSkyClearDepthMask(ClampFullResolutionPixel(pixel + int2(0, radius)));
	clearCount += GetSkyClearDepthMask(ClampFullResolutionPixel(pixel + int2(0, -radius)));
	return smoothstep(0.75f, 1.0f, clearCount * 0.25f);
}

float GetSkyInteriorProtection(uint2 renderPixel)
{
	if (KeepSkySharp == 0)
		return 0.0f;

	float centre = GetSkyClearDepthMask(renderPixel);
	if (centre < 0.5f || ExperimentalTransparencyMode != 2)
		return centre;

	float resolutionScale = max(SharedData::BufferDim.y / 1440.0f, 0.5f);
	float farBlurRadiusInPixels = (max(FarPlaneMaxBlur, 0.0f) * 0.01f) * invBlurPixelSizeLength;
	int nearRadius = max(1, (int)round(resolutionScale));
	int farRadius = max(
		nearRadius + 2,
		(int)round(clamp(farBlurRadiusInPixels * 0.20f, 4.0f * resolutionScale, 12.0f * resolutionScale)));
	int middleRadius = max(nearRadius + 1, (int)round(lerp((float)nearRadius, (float)farRadius, 0.45f)));

	float nearSafety = GetSkyRingSafety(renderPixel, nearRadius);
	float middleSafety = GetSkyRingSafety(renderPixel, middleRadius);
	float farSafety = GetSkyRingSafety(renderPixel, farRadius);
	float legacyProtection = centre * (0.25f * nearSafety + 0.35f * middleSafety + 0.40f * farSafety);
	return lerp(centre, legacyProtection, GetDeepSkyBlurBlend());
}

float GetLocalSkyCoverage(uint2 renderPixel)
{
	// Estimate sub-pixel coverage at the final full-resolution boundary.  A clear
	// sky texel surrounded only by other clear texels remains fully protected;
	// clear texels beside thin branches, leaves, mountains, or buildings retain a
	// fractional geometry coverage that can receive the already-filtered far layer.
	float skyCoverage = 0.0f;
	[unroll] for (int y = -1; y <= 1; ++y)
	{
		[unroll] for (int x = -1; x <= 1; ++x)
		{
			uint2 samplePixel = ClampFullResolutionPixel(int2(renderPixel) + int2(x, y));
			skyCoverage += GetSkyClearDepthMask(samplePixel);
		}
	}
	return skyCoverage / 9.0f;
}

float GetBodyTargetGuard(float2 uv)
{
	if (!TargetGuardEnabled)
		return 0.0f;
	// Actor targets provide the projected head-to-feet half-axis.  A thin capsule
	// follows standing, crouching, and lying poses while avoiding the large area
	// of same-depth foreground that the previous axis-aligned ellipse protected.
	if (dot(TargetGuardAxis, TargetGuardAxis) > 1e-6f)
	{
		float aspect = SharedData::BufferDim.x / max(SharedData::BufferDim.y, 1.0f);
		float2 samplePoint = float2(uv.x * aspect, uv.y);
		float2 centre = float2(TargetGuardCenter.x * aspect, TargetGuardCenter.y);
		float2 axis = float2(TargetGuardAxis.x * aspect, TargetGuardAxis.y);
		float2 start = centre - axis;
		float2 segment = axis * 2.0f;
		float segmentLengthSquared = max(dot(segment, segment), 1e-6f);
		float along = saturate(dot(samplePoint - start, segment) / segmentLengthSquared);
		float distanceToAxis = length(samplePoint - (start + segment * along));
		float radius = max(TargetGuardRadius.x, 1e-4f);
		return 1.0f - smoothstep(radius * 0.72f, radius, distanceToAxis);
	}
	// Non-actor console targets retain their projected-bound ellipse.
	float2 ellipse = (uv - TargetGuardCenter) / max(TargetGuardRadius, float2(1e-4f, 1e-4f));
	return 1.0f - smoothstep(0.72f, 1.0f, length(ellipse));
}

float GetHeadTargetGuard(float2 uv)
{
	if (!TargetGuardEnabled || HeadGuardRadius <= 0.0f)
		return 0.0f;
	// Measure the head circle in screen-pixel aspect rather than raw UV space,
	// so it remains circular on 16:9, ultrawide, and other resolutions.
	float aspect = SharedData::BufferDim.x / max(SharedData::BufferDim.y, 1.0f);
	float2 headDelta = float2((uv.x - HeadGuardCenter.x) * aspect, uv.y - HeadGuardCenter.y);
	return 1.0f - smoothstep(0.72f, 1.0f, length(headDelta) / HeadGuardRadius);
}

float GetTargetGuard(float2 uv)
{
	return max(GetBodyTargetGuard(uv), GetHeadTargetGuard(uv));
}

float PreviousFocus()
{
	return TexPreviousFocus[uint2(0, 0)].x;
}

float GetFocusRangeProtection(float2 uv)
{
	float focusDepthInM = PreviousFocus() * 1000.0f;
	float pixelDepthInM = GetDepth(uv) * 1000.0f;
	float signedFocusDistance = pixelDepthInM - focusDepthInM;
	float focusRange = signedFocusDistance < 0.0f ? NearFocusRangeMeters : FarFocusRangeMeters;
	if (focusRange <= 0.0f)
		return 0.0f;
	// The CoC pass makes the configured range perfectly sharp.  Apply the same
	// rule to the separately expanded near-blur layer, with a small falloff just
	// outside the range to avoid a hard depth contour.
	float feather = min(0.05f, max(0.01f, focusRange * 0.2f));
	return 1.0f - smoothstep(focusRange, focusRange + feather, abs(signedFocusDistance));
}

float GetTargetDepthProtection(float2 uv)
{
	if (!TargetGuardEnabled)
		return 0.0f;
	float focusDepthInM = PreviousFocus() * 1000.0f;
	float pixelDepthInM = GetDepth(uv) * 1000.0f;
	float signedFocusDistance = pixelDepthInM - focusDepthInM;
	// Confirm every projected actor guard with depth.  This keeps the face, torso,
	// and hands on one protection path while preventing the head circle from
	// sharpening neck gaps or background pixels during close-ups and edge framing.
	// Substantially nearer foreground and farther background remain unguarded.
	float subjectDepthGate = 1.0f - smoothstep(0.20f, 0.75f, abs(signedFocusDistance));
	return GetTargetGuard(uv) * subjectDepthGate;
}

void GetDepthFrameProjectedMaskData(
	float2 uv,
	uint2 renderPixel,
	out float spatialMask,
	out float depthSupport,
	out float finalMask)
{
	spatialMask = 0.0f;
	depthSupport = 0.0f;
	finalMask = 0.0f;
	if (DepthFrameOptions.y == 0 || DepthFrameOptions.z == 0)
		return;

	float aspect = SharedData::BufferDim.x / max(SharedData::BufferDim.y, 1.0f);
	float2 samplePoint = float2(uv.x * aspect, uv.y);
	float bodyCoreMask = 0.0f;
	float bodyExpandedMask = 0.0f;
	uint segmentCount = min(DepthFrameOptions.w, 12u);
	if (segmentCount > 0)
	{
		[loop] for (uint index = 0; index < segmentCount; ++index)
		{
			float4 endpoints = DepthFrameGuardSegments[index];
			float2 start = float2(endpoints.x * aspect, endpoints.y);
			float2 end = float2(endpoints.z * aspect, endpoints.w);
			float2 segment = end - start;
			float along = saturate(dot(samplePoint - start, segment) / max(dot(segment, segment), 1e-6f));
			float distanceToSegment = length(samplePoint - (start + segment * along));
			float coreRadius = DepthFrameGuardSegmentRadii[index / 4u][index % 4u];
			// Keep expansion conservative around calves and feet so the ground does
			// not become part of the subject merely because it shares their depth.
			float expansionScale = index >= 5u && index <= 8u ? 0.25f : 1.0f;
			float expandedRadius = coreRadius + DepthFrameGuardAxisExpansion.z * expansionScale;
			bodyCoreMask = max(bodyCoreMask,
				1.0f - smoothstep(coreRadius * 0.80f, coreRadius, distanceToSegment));
			bodyExpandedMask = max(bodyExpandedMask,
				1.0f - smoothstep(expandedRadius * 0.82f, expandedRadius, distanceToSegment));
		}
	}
	else
	{
		float2 centre = float2(DepthFrameGuardCenterRadius.x * aspect, DepthFrameGuardCenterRadius.y);
		float2 axis = float2(DepthFrameGuardAxisExpansion.x * aspect, DepthFrameGuardAxisExpansion.y);
		float2 start = centre - axis;
		float2 segment = axis * 2.0f;
		float along = saturate(dot(samplePoint - start, segment) / max(dot(segment, segment), 1e-6f));
		float distanceToAxis = length(samplePoint - (start + segment * along));
		float coreRadius = max(DepthFrameGuardCenterRadius.z, 1e-4f);
		float expandedRadius = coreRadius + DepthFrameGuardAxisExpansion.z;
		bodyCoreMask = 1.0f - smoothstep(coreRadius * 0.80f, coreRadius, distanceToAxis);
		bodyExpandedMask = 1.0f - smoothstep(expandedRadius * 0.82f, expandedRadius, distanceToAxis);
	}

	float2 headDelta = float2(
		(uv.x - DepthFrameHeadData.x) * aspect,
		uv.y - DepthFrameHeadData.y);
	float headCoreRadius = DepthFrameHeadData.z;
	float headExpandedRadius = headCoreRadius + DepthFrameGuardAxisExpansion.z;
	float headCoreMask = headCoreRadius > 0.0f ?
		1.0f - smoothstep(headCoreRadius * 0.80f, headCoreRadius, length(headDelta)) : 0.0f;
	float headExpandedMask = headExpandedRadius > 0.0f ?
		1.0f - smoothstep(headExpandedRadius * 0.82f, headExpandedRadius, length(headDelta)) : 0.0f;

	float rawDepth = SkyMaskDepthTexture[GetInputPixel(renderPixel)];
	float coreMask = max(bodyCoreMask, headCoreMask);
	float expandedMask = max(bodyExpandedMask, headExpandedMask);
	spatialMask = expandedMask;
	if (SharedData::IsClearDepth(rawDepth))
		return;
	float pixelDepthMeters = SharedData::GetScreenDepth(rawDepth) * GAME_UNIT_TO_M;
	float targetDepthMeters = max(DepthFrameGuardAxisExpansion.w, 0.01f);
	float depthDifference = abs(pixelDepthMeters - targetDepthMeters);
	// Test16 restores the player-depth classification used by the earlier
	// transparency diagnostics.  The projected articulated mask supplies spatial
	// ownership, while depth agreement prevents floors and scenery inside the
	// actor's screen-space bounds from breaking through the matte.
	float coreTolerance = clamp(targetDepthMeters * 0.08f, 0.45f, 1.25f);
	float fringeTolerance = clamp(targetDepthMeters * 0.045f, 0.30f, 0.80f);
	float coreDepthGate = 1.0f - smoothstep(coreTolerance * 0.45f, coreTolerance, depthDifference);
	float fringeDepthGate = 1.0f - smoothstep(fringeTolerance * 0.25f, fringeTolerance, depthDifference);
	float fringeMask = saturate(expandedMask - coreMask);
	depthSupport = saturate(expandedMask * max(coreDepthGate, fringeDepthGate));
	finalMask = saturate(coreMask * coreDepthGate + fringeMask * fringeDepthGate);
}

// Test22 uses CoC for detail, with a broad box only to reject distant scenery.
// The box is deliberately wider than the old skeletal capsules; it is not an actor ID mask.
float GetDepthFrameCoCSubjectMask(float2 uv)
{
	float aspect = SharedData::BufferDim.x / max(SharedData::BufferDim.y, 1.0f);
	float2 samplePosition = float2(uv.x * aspect, uv.y);
	float2 centre = float2(DepthFrameGuardCenterRadius.x * aspect, DepthFrameGuardCenterRadius.y);
	float2 axis = float2(DepthFrameGuardAxisExpansion.x * aspect, DepthFrameGuardAxisExpansion.y);
	float2 radius = max(float2(DepthFrameGuardCenterRadius.z * aspect,
		DepthFrameGuardCenterRadius.w), float2(0.001f, 0.001f));
	float2 lower = min(centre - radius, centre - abs(axis));
	float2 upper = max(centre + radius, centre + abs(axis));
	uint segmentCount = min(DepthFrameOptions.w, 12u);
	[loop] for (uint index = 0; index < segmentCount; ++index)
	{
		float4 endpoints = DepthFrameGuardSegments[index];
		float2 start = float2(endpoints.x * aspect, endpoints.y);
		float2 end = float2(endpoints.z * aspect, endpoints.w);
		float segmentRadius = max(DepthFrameGuardSegmentRadii[index / 4u][index % 4u], 0.0f);
		lower = min(lower, min(start, end) - segmentRadius);
		upper = max(upper, max(start, end) + segmentRadius);
	}
	if (DepthFrameHeadData.z > 0.0f)
	{
		float2 head = float2(DepthFrameHeadData.x * aspect, DepthFrameHeadData.y);
		lower = min(lower, head - DepthFrameHeadData.z);
		upper = max(upper, head + DepthFrameHeadData.z);
	}
	float bodyHeight = max(upper.y - lower.y, 0.05f);
	float expansion = DepthFrameGuardAxisExpansion.z;
	float2 padding = float2(max(bodyHeight * 0.28f, 0.06f), max(bodyHeight * 0.12f, 0.035f)) + expansion;
	lower -= padding;
	upper += padding;
	float outside = max(max(lower.x - samplePosition.x, samplePosition.x - upper.x),
		max(lower.y - samplePosition.y, samplePosition.y - upper.y));
	float envelope = 1.0f - smoothstep(-0.01f, 0.0f, outside);
	if (envelope <= 0.0f)
		return 0.0f;

	uint cocWidth, cocHeight;
	TexCoCInput.GetDimensions(cocWidth, cocHeight);
	if (cocWidth == 0u || cocHeight == 0u)
		return 0.0f;
	uint2 cocPixel = min(uint2(uv * float2(cocWidth, cocHeight)), uint2(cocWidth, cocHeight) - 1u);
	float coc = TexCoCInput.Load(int3(cocPixel, 0));
	if (!isfinite(coc))
		return 0.0f;
	// Keep only the brightest part of Test21's confidence, feathering marginal grass.
	float focusMask = 1.0f - smoothstep(0.01f, 0.05f, abs(coc));
	return saturate(focusMask * envelope);
}
float GetDepthFrameSubjectMask(float2 uv, uint2 renderPixel)
{
	if (DepthFrameOptions.y == 0 || DepthFrameOptions.z == 0)
		return 0.0f;

	// Test24: a frozen one-frame mask copied from dedicated player replays.
	if (DepthFrameOptions.y != 0 && DepthFrameOptions.z == 6u)
	{
		uint width, height;
		SubjectStencilTexture.GetDimensions(width, height);
		uint2 pixel = uint2(max(DepthFrameHeadData.xy + uv * DepthFrameHeadData.zw, 0.0f));
		pixel = min(pixel, max(uint2(width, height), uint2(1, 1)) - 1u);
		uint stencil = SubjectStencilTexture.Load(int3(pixel, 0)).g;
        if (DepthFrameOptions.w > 1u) stencil |= SubjectStencilLayer1.Load(int3(pixel, 0)).g;
        if (DepthFrameOptions.w > 2u) stencil |= SubjectStencilLayer2.Load(int3(pixel, 0)).g;
        if (DepthFrameOptions.w > 3u) stencil |= SubjectStencilLayer3.Load(int3(pixel, 0)).g;
        float mask = stencil == 1u ? 1.0f : 0.0f;
		return mask;
	}

	if (DepthFrameOptions.z == 5u)
		return GetDepthFrameCoCSubjectMask(uv);

	float spatialMask;
	float depthSupport;
	float finalMask;
	GetDepthFrameProjectedMaskData(uv, renderPixel, spatialMask, depthSupport, finalMask);
	return finalMask;
}

void FillFocusInfoData(inout FocusInfo toFill);
float CalculateBlurDiscSize(FocusInfo focusInfo);

[numthreads(8, 8, 1)] void CS_DepthFrame(uint2 DTid : SV_DispatchThreadID)
{
	if (IsOutsideFullResolution(DTid))
		return;

	float2 uv = (float2(DTid) + 0.5f) * SharedData::BufferDim.zw;
	if (DepthFrameOptions.z == 7u)
	{
		float focus = PreviousFocus();
		if (!isfinite(focus) || focus <= 0.0f)
		{
			RWTexOut[DTid] = TexColor[DTid];
			return;
		}

		FocusInfo focusInfo;
		focusInfo.texcoord = uv;
		FillFocusInfoData(focusInfo);
		float coc = CalculateBlurDiscSize(focusInfo);
		float sharpness = 1.0f - saturate(4.0f * abs(coc));
		RWTexOut[DTid] = isfinite(coc) ? float4(sharpness.xxx, 1.0f) : TexColor[DTid];
		return;
	}

	float2 frameUV = uv;
    if (DepthFrameEdgeAdjustment.y != 1.0f || DepthFrameEdgeAdjustment.z != 0.0f)
    {
        float aspect = SharedData::BufferDim.w / SharedData::BufferDim.z;
        float2 p = (uv - 0.5f) * float2(aspect, 1.0f);
        float c = DepthFrameEdgeAdjustment.y;
        float s = DepthFrameEdgeAdjustment.z;
        frameUV = float2((c * p.x + s * p.y) / aspect, -s * p.x + c * p.y) + 0.5f;
    }
    // Edge order matches the INI bit mask: top, bottom, left, right.
    float4 distances = float4(frameUV.y, 1.0f - frameUV.y, frameUV.x, 1.0f - frameUV.x);
    float4 edges = DepthFrameParameters.yyxx - distances;
    if (DepthFrameOptions.x == 0u)
        edges.zw = -1.0f;
    else if (DepthFrameOptions.x == 2u)
    {
        float4 widths = DepthFrameGuardCenterRadius;
        edges = widths - distances;
        edges = float4(widths.x > 0 ? edges.x : -1, widths.y > 0 ? edges.y : -1,
            widths.z > 0 ? edges.z : -1, widths.w > 0 ? edges.w : -1);
    }
    float softness = max(DepthFrameParameters.w, SharedData::BufferDim.w);
    float frameMask = smoothstep(-softness, softness, max(max(edges.x, edges.y), max(edges.z, edges.w)));
    uint blockedSides = (uint)DepthFrameEdgeAdjustment.w;
    float blockedEdge = max(
        max((blockedSides & 1u) != 0u ? edges.x : -1.0f, (blockedSides & 2u) != 0u ? edges.y : -1.0f),
        max((blockedSides & 4u) != 0u ? edges.z : -1.0f, (blockedSides & 8u) != 0u ? edges.w : -1.0f));
    float blockedMask = smoothstep(-softness, softness, blockedEdge);
    bool canBreakOut = frameMask > blockedMask;
    float subjectMask = canBreakOut ? GetDepthFrameSubjectMask(uv, DTid) : 0.0f;
    bool insideSubject = subjectMask > 0.0f;
    // Use the saved 0–0.30 range for up to six output pixels of mask growth.
    // The inset offsets that growth before the existing edge treatment.
    float maskOffset = saturate(DepthFrameGuardAxisExpansion.z / 0.30f) * 6.0f - DepthFrameEdgeAdjustment.x;
    if (DepthFrameOptions.y != 0u && DepthFrameOptions.z == 6u &&
        canBreakOut && subjectMask == 0.0f && maskOffset > 0.0f)
    {
        int radius = (int)ceil(maskOffset);
        [loop] for (int y = -radius; y <= radius && subjectMask < 1.0f; ++y)
        {
            [loop] for (int x = -radius; x <= radius && subjectMask < 1.0f; ++x)
            {
                float2 offset = float2(x, y);
                float weight = saturate(maskOffset + 1.0f - length(offset));
                if (weight > subjectMask)
                {
                    float2 sampleUV = saturate(uv + offset * SharedData::BufferDim.zw);
                    float coverage = GetDepthFrameSubjectMask(sampleUV, DTid);
                    if (coverage > 0.0f && ExperimentalTransparencyMode != 0u)
                    {
                        uint2 samplePixel = min(uint2(sampleUV * SharedData::BufferDim.xy),
                            uint2(SharedData::BufferDim.xy) - 1u);
                        float transparency = GetDualDepthTransparencyCandidate(samplePixel);
                        coverage *= 1.0f - 0.75f * transparency;
                    }
                    subjectMask = max(subjectMask, weight * coverage);
                }
            }
        }
    }
	if (DepthFrameOptions.z == 6u && frameMask > 0.0f && insideSubject)
    {
        // Only fade covered pixels next to the outer or inner silhouette boundary.
        float2 pixelUV = SharedData::BufferDim.zw;
        float coverage =
            GetDepthFrameSubjectMask(saturate(uv + float2(pixelUV.x, 0)), DTid) +
            GetDepthFrameSubjectMask(saturate(uv - float2(pixelUV.x, 0)), DTid) +
            GetDepthFrameSubjectMask(saturate(uv + float2(0, pixelUV.y)), DTid) +
            GetDepthFrameSubjectMask(saturate(uv - float2(0, pixelUV.y)), DTid);
        float2 outerUV = pixelUV * 2.0f;
        float outerCoverage =
            GetDepthFrameSubjectMask(saturate(uv + float2(outerUV.x, 0)), DTid) +
            GetDepthFrameSubjectMask(saturate(uv - float2(outerUV.x, 0)), DTid) +
            GetDepthFrameSubjectMask(saturate(uv + float2(0, outerUV.y)), DTid) +
            GetDepthFrameSubjectMask(saturate(uv - float2(0, outerUV.y)), DTid);
        float feather = max(4.0f - coverage, (4.0f - outerCoverage) * 0.5f);
        subjectMask *= 1.0f - feather * 0.1125f;
        float inset = max(-maskOffset, 0.0f);
        if (inset > 0.0f)
        {
            for (int radius = 1; radius <= (int)ceil(inset); ++radius)
            {
                float2 stepUV = pixelUV * radius;
                float minimum = 1.0f;
                [unroll]
                for (int y = -1; y <= 1; ++y)
                {
                    [unroll]
                    for (int x = -1; x <= 1; ++x)
                    {
                        minimum = min(minimum, GetDepthFrameSubjectMask(saturate(uv + float2(x, y) * stepUV), DTid));
                    }
                }
                subjectMask *= lerp(1.0f, minimum, saturate(inset - radius + 1.0f));
            }
        }
    }
    float blend = saturate(max(blockedMask, frameMask * (1.0f - subjectMask)) * DepthFrameParameters.z);
	float4 source = TexColor[DTid];
	RWTexOut[DTid] = float4(lerp(source.rgb, DepthFrameColor.rgb, blend), source.a);
}

void FillFocusInfoData(inout FocusInfo toFill)
{
	// Reshade depth buffer ranges from 0.0->1.0, where 1.0 is 1000 in world units. All camera element sizes are in mm, so we state 1 in world units is
	// 1 meter. This means to calculate from the linearized depth buffer value to meter we have to multiply by 1000.
	// Manual focus value is already in meter (well, sort of. This differs per game so we silently assume it's meter), so we first divide it by
	// 1000 to make it equal to a depth value read from the depth linearized depth buffer.
	// Read from sampler on current focus which is a 1x1 texture filled with the actual depth value of the focus point to use.
	toFill.focusDepth = PreviousFocus();
	toFill.focusDepthInM = toFill.focusDepth * 1000.0;          // km to m
	toFill.focusDepthInMM = toFill.focusDepthInM * 1000.0;      // m to mm
	toFill.pixelSizeLength = length(SharedData::BufferDim.xy);  // in pixels

	// HyperFocal calculation, see https://photo.stackexchange.com/a/33898. Useful to calculate the edges of the depth of field area
	float hyperFocal = (FocalLength * FocalLength) / (FNumber * SENSOR_SIZE);
	float hyperFocalFocusDepthFocus = (hyperFocal * toFill.focusDepthInMM);
	toFill.nearPlaneInMM = (hyperFocalFocusDepthFocus / (hyperFocal + (toFill.focusDepthInMM - FocalLength)));  // in mm
	toFill.farPlaneInMM = hyperFocalFocusDepthFocus / (hyperFocal - (toFill.focusDepthInMM - FocalLength));     // in mm
}

// Return the radial boundary of a regular polygon at this angle. The polygon is
// inscribed in the normal circular gather disc; roundness and strength blend its
// boundary back toward the original circle. Moving the gather samples themselves
// makes the aperture silhouette visible without relying on a sampled mask weight.
uint GetApertureShapeType()
{
	return (ApertureOptions >> 1) & 3;
}

bool IsApertureFillEnabled()
{
	return (ApertureOptions & 1) != 0;
}

float GetApertureRadius(float angle)
{
	float blades = max((float)ApertureBlades, 3.0f);
	float sector = Math::TAU / blades;
	float halfSector = sector * 0.5f;
	float rotation = Math::TAU * HighlightShapeRotationAngle;
	float localAngle = fmod(angle - rotation + halfSector + Math::TAU * 2.0f, sector) - halfSector;
	float polygonRadius = cos(halfSector) / max(cos(localAngle), 1e-4f);
	return lerp(polygonRadius, 1.0f, saturate(ApertureRoundness));
}

// Intersect the current ray with one edge of a regular concave star polygon.
// ApertureBlades doubles as the number of star points.
float GetStarApertureRadius(float angle)
{
	float points = max((float)ApertureBlades, 3.0f);
	float halfSector = Math::PI / points;
	float rotation = Math::TAU * HighlightShapeRotationAngle;
	float localAngle = abs(fmod(angle - rotation + halfSector + Math::TAU * 2.0f, halfSector * 2.0f) - halfSector);
	const float innerRadius = 0.48f;
	float numerator = innerRadius * sin(halfSector);
	float denominator = cos(localAngle) * innerRadius * sin(halfSector) -
		sin(localAngle) * (innerRadius * cos(halfSector) - 1.0f);
	float starRadius = numerator / max(denominator, 1e-4f);
	return lerp(starRadius, 1.0f, saturate(ApertureRoundness));
}

// Find the radial boundary of the classic implicit heart curve. Bisection keeps
// the optical centre inside every scaled ring and avoids twisting while shape
// strength or roundness is adjusted.
float GetHeartApertureRadius(float angle)
{
	// The implicit curve points downward in texture space at zero rotation.
	// Add half a turn so the UI default shows the familiar upright heart.
	float localAngle = angle - Math::TAU * HighlightShapeRotationAngle + Math::PI;
	float sine;
	float cosine;
	sincos(localAngle, sine, cosine);
	float directionTerm = -cosine * cosine * sine * sine * sine;
	float lowRadius = 0.0f;
	float highRadius = 2.0f;
	[unroll]
	for (int iteration = 0; iteration < 7; ++iteration) {
		float radius = (lowRadius + highRadius) * 0.5f;
		float radius2 = radius * radius;
		float radialBase = radius2 - 1.0f;
		float implicitValue = radialBase * radialBase * radialBase -
			radius2 * radius2 * radius * directionTerm;
		if (implicitValue > 0.0f)
			highRadius = radius;
		else
			lowRadius = radius;
	}
	return lerp((lowRadius + highRadius) * 0.5f, 1.0f, saturate(ApertureRoundness));
}

float2 ApplyApertureShape(float2 pointOffset, float angle)
{
	if (HighlightShape == 0)
		return pointOffset;

	uint shapeType = GetApertureShapeType();
	float shapeStrength = saturate(ApertureShapeStrength);
	float apertureRadius = shapeType == 2 ? GetHeartApertureRadius(angle) :
		(shapeType == 1 ? GetStarApertureRadius(angle) : GetApertureRadius(angle));
	return pointOffset * lerp(1.0f, apertureRadius, shapeStrength);
}

// The near gather already produces a useful aperture silhouette with the
// inscribed polygon above. The far gather needs a stronger but energy-neutral
// response: normalize the regular polygon to the area of the original disc, so
// its sides contract while its vertices expand. This changes the actual blur
// footprint instead of adding or subtracting a post-blur highlight layer.
float GetEqualAreaFarApertureRadius(float angle)
{
	float blades = max((float)ApertureBlades, 3.0f);
	float polygonArea = 0.5f * blades * sin(Math::TAU / blades);
	float equalAreaScale = sqrt(Math::PI / max(polygonArea, 1e-4f));

	// A fully area-normalized triangle reaches 1.55x at its vertices. Limit only
	// the most extreme case to avoid excessive screen-edge sampling.
	equalAreaScale = min(equalAreaScale, 1.45f);
	return GetApertureRadius(angle) * equalAreaScale;
}

float2 ApplyFarApertureShape(float2 pointOffset, float angle)
{
	if (HighlightShape == 0)
		return pointOffset;

	float shapeStrength = sqrt(saturate(ApertureShapeStrength));
	uint shapeType = GetApertureShapeType();
	if (shapeType == 2) {
		float equalAreaScale = lerp(0.93f, 1.0f, saturate(ApertureRoundness));
		float apertureRadius = GetHeartApertureRadius(angle) * equalAreaScale;
		return pointOffset * lerp(1.0f, apertureRadius, shapeStrength);
	}
	if (shapeType == 1) {
		float points = max((float)ApertureBlades, 3.0f);
		float starArea = points * 0.48f * sin(Math::PI / points);
		float equalAreaScale = min(sqrt(Math::PI / max(starArea, 1e-4f)), 1.45f);
		equalAreaScale = lerp(equalAreaScale, 1.0f, saturate(ApertureRoundness));
		float apertureRadius = GetStarApertureRadius(angle) * equalAreaScale;
		return pointOffset * lerp(1.0f, apertureRadius, shapeStrength);
	}

	float apertureRadius = GetEqualAreaFarApertureRadius(angle);
	return pointOffset * lerp(1.0f, apertureRadius, shapeStrength);
}

// Optional screenshot-quality filled aperture sampling. Off preserves the
// completed kernel exactly; On uses the validated dense single-quality path.
float GetFilledApertureRingCount(float baseRingCount)
{
	if (!IsApertureFillEnabled())
		return baseRingCount;
	return min(baseRingCount + 2.0f, 34.0f);
}

float GetFilledAperturePointsFirstRing()
{
	return IsApertureFillEnabled() ? 9.0f : 7.0f;
}

float GetApertureRimFactor(float normalizedRadius)
{
	return smoothstep(0.50f, 0.85f, normalizedRadius);
}

float GetApertureRimBlend()
{
	return IsApertureFillEnabled() ? 0.0f : 0.60f;
}

// Far samples keep a mild rim preference so small distant lights retain a
// readable aperture outline after the soft-highlight averaging stage.
float CalculateApertureHighlightWeight(float3 color, float normalizedRadius, float defocusAmount)
{
	if (HighlightShape == 0 || HighlightBoost <= 0.0f)
		return 0.0f;

	float luma = Color::RGBToLuminance(color);
	float brightMask = smoothstep(0.25f, 0.85f, luma);
	float rimWeight = IsApertureFillEnabled() ? 1.0f :
		lerp(0.15f, 1.0f, smoothstep(0.25f, 1.0f, normalizedRadius));
	float defocusWeight = smoothstep(0.20f, 1.0f, saturate(defocusAmount));
	return brightMask * rimWeight * defocusWeight * saturate(ApertureShapeStrength);
}

// Near-camera objects are extended sources rather than distant point lights.
// Give their complete aperture footprint equal highlight eligibility instead of
// preferring the outer rings, which otherwise makes bright foreground details
// look hollow after a strong blur.
float CalculateNearApertureHighlightWeight(float3 color, float defocusAmount)
{
	if (HighlightShape == 0 || HighlightBoost <= 0.0f)
		return 0.0f;

	float luma = Color::RGBToLuminance(color);
	float brightMask = smoothstep(0.25f, 0.85f, luma);
	float defocusWeight = smoothstep(0.20f, 1.0f, saturate(defocusAmount));
	return brightMask * defocusWeight * saturate(ApertureShapeStrength);
}

// Highlights use a soft bright-sample mean instead of a per-channel maximum. A
// uniform bright area therefore remains unchanged, while isolated lights still
// gain a controlled polygonal footprint. The square-root coverage response
// keeps small lights visible without turning one tap into a full-strength
// morphological dilation.
float3 BlendSoftApertureHighlight(
	float3 blurredColor,
	float3 highlightSum,
	float highlightWeight,
	float gatherWeight)
{
	if (HighlightShape == 0 || HighlightBoost <= 0.0f || highlightWeight <= 0.0f)
		return blurredColor;

	float3 highlightMean = highlightSum / highlightWeight;
	float coverage = sqrt(saturate((highlightWeight * 8.0f) / max(gatherWeight, 1e-4f)));
	float highlightBlend = saturate(HighlightBoost) * coverage;
	return lerp(blurredColor, max(blurredColor, highlightMean), highlightBlend);
}

float3 ExtractEffectHighlight(float2 uv, float extractionScale = 1.0f)
{
	float3 tap = max(TexFarBlur.SampleLevel(LinearSampler, ClampHalfResolutionUV(uv), 0).rgb, 0.0f);
	float luma = Color::RGBToLuminance(tap);
	float threshold = max(HighlightExtractionThreshold * extractionScale, 0.01f);
	float eligibility = smoothstep(threshold, threshold + 0.35f * extractionScale, luma);
	float excess = max(luma - threshold, 0.0f) / max(luma, 1e-4f);
	return tap * eligibility * excess;
}

// Broad screen-space lens flare can already be present in the completed blur
// layer.  Compare each candidate with a wider four-tap ring so a compact light
// remains eligible while a large, nearly uniform flare does not seed rays.
// This filtered path is deliberately starburst-only: aperture core fill keeps
// using ExtractEffectHighlight unchanged.
float3 ExtractStarburstHighlight(float2 uv)
{
	const float extractionScale = rcp(clamp(StarburstHighlightSensitivity, 1.0f, 4.0f));
	float3 sourceHighlight = ExtractEffectHighlight(uv, extractionScale);
	float rejection = saturate(StarburstWideFlareSuppression);
	float wideFlareScale = 1.0f;
	if (rejection > 0.0f) {
		float centerLuma = Color::RGBToLuminance(sourceHighlight);

		float resolutionScale = max(SharedData::BufferDim.y / 1080.0f, 0.5f);
		float ringPixels = lerp(32.0f, 56.0f, saturate(StarburstLength)) * resolutionScale;
		float2 ringStep = float2(SharedData::BufferDim.z, SharedData::BufferDim.w) * ringPixels;
		float surroundLuma = 0.0f;
		surroundLuma += Color::RGBToLuminance(ExtractEffectHighlight(uv + float2( ringStep.x, 0.0f), extractionScale));
		surroundLuma += Color::RGBToLuminance(ExtractEffectHighlight(uv + float2(-ringStep.x, 0.0f), extractionScale));
		surroundLuma += Color::RGBToLuminance(ExtractEffectHighlight(uv + float2(0.0f,  ringStep.y), extractionScale));
		surroundLuma += Color::RGBToLuminance(ExtractEffectHighlight(uv + float2(0.0f, -ringStep.y), extractionScale));
		surroundLuma *= 0.25f;

		float separation = saturate((centerLuma - surroundLuma) / max(centerLuma, 1e-4f));
		float compactSource = smoothstep(0.04f, 0.42f, separation);
		wideFlareScale = lerp(1.0f, compactSource, rejection);
	}
	float3 filteredHighlight = sourceHighlight * wideFlareScale;

	// Compress the extracted highlight with a strictly monotonic curve.  A
	// simple brightness-dependent multiplier can invert the radial gradient and
	// expose contour rings around a bright source; this curve never makes a
	// brighter input darker than a dimmer one.
	float strongLightSuppression = saturate(StarburstStrongLightSuppression);
	float strongLightScale = 1.0f;
	if (strongLightSuppression > 0.0f) {
		float highlightLuma = Color::RGBToLuminance(filteredHighlight);
		float threshold = max(HighlightExtractionThreshold, 0.01f);
		float referenceRange = max(1.0f - threshold, 0.35f);
		float compressionKnee = referenceRange * 0.35f;
		if (highlightLuma > compressionKnee) {
			float highExcess = highlightLuma - compressionKnee;
			float compressionRate = 12.0f * strongLightSuppression * strongLightSuppression / referenceRange;
			float compressedLuma = compressionKnee + highExcess / (1.0f + highExcess * compressionRate);
			strongLightScale = compressedLuma / max(highlightLuma, 1e-4f);
		}
	}
	return filteredHighlight * strongLightScale;
}

// Screenshot-oriented diffraction rays. Sampling the completed far-blur layer
// keeps the effect attached to defocused lights instead of reshaping the
// aperture gather itself.
float3 CalculateDiffractionStarburst(float2 uv)
{
	if (StarburstEnabled == 0 || StarburstStrength <= 0.0f)
		return 0.0f;

	uint rayCount = clamp(StarburstRays, 4, 12);
	float stoppedDown = smoothstep(2.8f, 16.0f, FNumber);
	float strengthScale = lerp(0.30f, 1.0f, stoppedDown);
	float lengthScale = lerp(0.35f, 1.0f, stoppedDown);
	float resolutionScale = max(SharedData::BufferDim.y / 1080.0f, 0.5f);
	float radiusPixels = max(2.0f, 96.0f * clamp(StarburstLength, 0.05f, 1.5f) * lengthScale * resolutionScale);
	float rotation = StarburstRotationAngle * Math::TAU;
	float3 streak = 0.0f;

	[loop]
	for (uint rayIndex = 0; rayIndex < rayCount; ++rayIndex)
	{
		float angle = rotation + Math::TAU * ((float)rayIndex / (float)rayCount);
		float sine;
		float cosine;
		sincos(angle, sine, cosine);
		float2 pixelDirection = float2(cosine * SharedData::BufferDim.z, sine * SharedData::BufferDim.w);
		[unroll]
		for (uint sampleIndex = 1; sampleIndex <= 8; ++sampleIndex)
		{
			float distanceFraction = (float)sampleIndex / 8.0f;
			float distancePixels = radiusPixels * distanceFraction;
			float weight = pow(1.0f - 0.92f * distanceFraction, 1.5f);
			float2 offset = pixelDirection * distancePixels;
			streak += ExtractStarburstHighlight(uv + offset) * weight;
		}
	}

	return streak * (StarburstStrength * 2.0f * strengthScale * (0.44f / (float)rayCount));
}

// Returns nearby highlight energy only where the local highlight is weaker.
// The circular gather avoids introducing another preferred direction and keeps
// this control visually separate from the diffraction rays.
float3 CalculateBokehCoreFill(float2 uv, float blurAmount)
{
	if (HighlightShape == 0 || BokehCoreFill <= 0.0f)
		return 0.0f;

	float resolutionScale = max(SharedData::BufferDim.y / 1080.0f, 0.5f);
	float radiusPixels = lerp(3.0f, 18.0f, saturate(blurAmount)) * resolutionScale;
	float3 centerHighlight = ExtractEffectHighlight(uv);
	float3 neighborhood = 0.0f;
	float totalWeight = 0.0f;

	[unroll]
	for (uint ringIndex = 1; ringIndex <= 2; ++ringIndex)
	{
		float ringFraction = (float)ringIndex * 0.5f;
		float ringWeight = lerp(1.0f, 0.55f, ringFraction);
		[unroll]
		for (uint sampleIndex = 0; sampleIndex < 8; ++sampleIndex)
		{
			float angle = Math::TAU * ((float)sampleIndex / 8.0f) + (ringIndex == 2 ? Math::PI / 8.0f : 0.0f);
			float sine;
			float cosine;
			sincos(angle, sine, cosine);
			float2 offset = float2(cosine * SharedData::BufferDim.z, sine * SharedData::BufferDim.w) *
				radiusPixels * ringFraction;
			neighborhood += ExtractEffectHighlight(uv + offset) * ringWeight;
			totalWeight += ringWeight;
		}
	}

	float3 neighborhoodMean = neighborhood / max(totalWeight, 1e-4f);
	float3 missingCore = max(neighborhoodMean - centerHighlight * 0.35f, 0.0f);
	return missingCore * (BokehCoreFill * 0.65f);
}


float CalculateBlurDiscSize(FocusInfo focusInfo)
{
	float pixelDepth = GetDepth(focusInfo.texcoord);
	float pixelDepthInM = pixelDepth * 1000.0;  // in meter
	float signedFocusDistance = pixelDepthInM - focusInfo.focusDepthInM;
	float addedFocusRange = signedFocusDistance < 0.0f ? NearFocusRangeMeters : FarFocusRangeMeters;
	float distanceOutsideFocusRange = max(abs(signedFocusDistance) - addedFocusRange, 0.0f);
	if (distanceOutsideFocusRange <= 0.0f)
		return 0.0f;
	// Move only the CoC calculation toward the focus plane by the configured
	// range.  The real depth buffer remains unchanged, and sufficiently distant
	// pixels still reach the existing near/far maximum blur limits.
	pixelDepthInM = focusInfo.focusDepthInM +
		(signedFocusDistance < 0.0f ? -distanceOutsideFocusRange : distanceOutsideFocusRange);
	pixelDepthInM = max(pixelDepthInM, 0.001f);

	// CoC (blur disc size) calculation based on [Lee2008]
	// CoC = ((EF / Zf - F) * (abs(Z-Zf) / Z)
	// where E is aperture size in mm, F is focal length in mm, Zf is depth of focal plane in mm, Z is depth of pixel in mm.
	// To calculate aperture in mm, we use D = F/N, where F is focal length and N is f-number
	// For the people getting confused:
	// Remember element sizes are in mm, our depth sizes are in meter, so we have to divide S1 by 1000 to get from meter -> mm. We don't have to
	// divide the elements in the 'abs(x-S1)/x' part, as the 1000.0 will then simply be muted out (as  a / (x/1000) == a * (1000/x))
	// formula: (((f*f) / N) / ((S1/1000.0) -f)) * (abs(x - S1) / x)
	// where f = FocalLength, N = FNumber, S1 = focusInfo.focusDepthInM, x = pixelDepthInM. In-lined to save on registers.
	float cocInMM = (((FocalLength * FocalLength) / FNumber) / ((focusInfo.focusDepthInM / 1000.0) - FocalLength)) *
	                (abs(pixelDepthInM - focusInfo.focusDepthInM) / (pixelDepthInM + (pixelDepthInM == 0)));
	float toReturn = max(abs(cocInMM) * SENSOR_SIZE, 0);  // divide by sensor size to get coc in % of screen (or better: in sampler units)
	return signedFocusDistance < 0.0f ? -toReturn : toReturn;
}

float RecoverSkyInteriorProtection(uint2 renderPixel, float2 uv, float protectedCoC)
{
	if (KeepSkySharp == 0)
		return 0.0f;

	if (GetSkyClearDepthMask(renderPixel) < 0.5f)
		return 0.0f;

	FocusInfo focusInfo;
	focusInfo.texcoord = uv;
	FillFocusInfoData(focusInfo);
	float unprotectedCoC = abs(CalculateBlurDiscSize(focusInfo));
	if (unprotectedCoC <= 1e-6f)
		return 1.0f;

	// CS_CalculateCoC stores CoC * (1 - protection). Recover that protection
	// here instead of repeating the twelve neighbouring depth reads.
	return saturate(1.0f - abs(protectedCoC) / unprotectedCoC);
}

float GetBlurDiscRadiusFromSource(Texture2D<float> source, float2 texcoord, bool flattenToZero, float2 sourceTexelSize)
{
	float coc = source.SampleLevel(LinearSampler, ClampToTexelCentres(texcoord, sourceTexelSize), 0).x;
	// we're only interested in negative coc's (near plane). All coc's in focus/far plane are flattened to 0. Return the
	// absolute value of the coc as we're working with positive blurred CoCs (as the sign is no longer needed)
	return (flattenToZero && coc >= 0) ? 0 : abs(coc);
}

float PerformSingleValueGaussianBlur(Texture2D<float> source, float2 texcoord, float2 offsetWeight, bool flattenToZero, float2 sourceTexelSize)
{
	const float offset[18] = { 0.0, 1.4953705027, 3.4891992113, 5.4830312105, 7.4768683759, 9.4707125766, 11.4645656736, 13.4584295168, 15.4523059431, 17.4461967743, 19.4661974725, 21.4627427973, 23.4592916956, 25.455844494, 27.4524015179, 29.4489630909, 31.445529535, 33.4421011704 };
	const float weight[18] = { 0.033245, 0.0659162217, 0.0636705814, 0.0598194658, 0.0546642566, 0.0485871646, 0.0420045997, 0.0353207015, 0.0288880982, 0.0229808311, 0.0177815511, 0.013382297, 0.0097960001, 0.0069746748, 0.0048301008, 0.0032534598, 0.0021315311, 0.0013582974 };

	float coc = GetBlurDiscRadiusFromSource(source, texcoord, flattenToZero, sourceTexelSize);
	coc *= weight[0];

	float2 factorToUse = offsetWeight * NearPlaneMaxBlur * 0.8f;
	for (int i = 1; i < 18; ++i) {
		float2 coordOffset = factorToUse * offset[i];
		float weightSample = weight[i];
		coc += GetBlurDiscRadiusFromSource(source, texcoord + coordOffset, flattenToZero, sourceTexelSize) * weightSample;
		coc += GetBlurDiscRadiusFromSource(source, texcoord - coordOffset, flattenToZero, sourceTexelSize) * weightSample;
	}

	return saturate(coc);
}

float3 ConeOverlap(float3 fragment)
{
	float k = 0.4 * 0.33;
	float2 f = float2(1 - 2 * k, k);
	float3x3 m = float3x3(f.xyy, f.yxy, f.yyx);
	return mul(fragment, m);
}

float3 AccentuateWhites(float3 fragment, float2 renderUV)
{
    if (HighlightBoost <= 0.0f && ReflectionHighlightBoost <= 0.0f)
        return fragment;
    if (GetSkyHighlightEligibility(renderUV) <= 0.0f)
        return fragment;

    float luminance = Color::RGBToLuminance(max(fragment, 0.0f));
    // Preserve the public 1.0.14 gain exactly when the new control is zero.
    float legacyGain = HighlightBoost > 0.0f ?
        rcp(max(1.001f - saturate(HighlightBoost) * saturate(luminance), 0.5f)) : 1.0f;
    if (ReflectionHighlightBoost <= 0.0f)
        return fragment * legacyGain;
    float reflectionGain = ReflectionHighlightGain(luminance, ReflectionHighlightBoost, ReflectionHighlightThreshold);
    // Add only the new contribution; never multiply two gain stages.
    float gain = min(legacyGain + reflectionGain - 1.0f, 6.0f);
    return fragment * gain;
}

// returns 2 vectors, (x,y) are up vector, (z,w) are right vector.
// In: pixelVector which is the current pixel converted into a vector where (0,0) is the center of the screen.
float2 ApplyPetzvalMorph(float2 pointOffset, float2 texcoord)
{
	float2 centeredUV = texcoord;
	float2 fromCenter = centeredUV - 0.5f;
	float distanceFromCenter = length(fromCenter);
	float radius = saturate(distanceFromCenter * 2.0f);
	if (PetzvalStrength <= 0.001f || distanceFromCenter <= 0.0001f)
		return pointOffset;

	float2 radialAxis = fromCenter / distanceFromCenter;
	float2 tangentialAxis = float2(-radialAxis.y, radialAxis.x);
	float radialComponent = dot(pointOffset, radialAxis);
	float tangentialComponent = dot(pointOffset, tangentialAxis);
	float petzvalAmount = PetzvalStrength * radius * radius * 1.35f;
	float tangentialScale = 1.0f + petzvalAmount;
	float radialScale = rcp(tangentialScale);

	return radialAxis * (radialComponent * radialScale) + tangentialAxis * (tangentialComponent * tangentialScale);
}

// calculate the sample weight based on the values specified.
float CalculateSampleWeight(float sampleRadiusInCoC, float ringDistanceInCoC)
{
	return saturate(sampleRadiusInCoC - (ringDistanceInCoC * NearFarDistanceCompensation) + 0.5);
}

float CalculateSampleWeightWithCompensation(
	float sampleRadiusInCoC,
	float ringDistanceInCoC,
	float distanceCompensation)
{
	return saturate(sampleRadiusInCoC - (ringDistanceInCoC * distanceCompensation) + 0.5f);
}

float2 MorphPointOffsetWithAnamorphicDeltas(float2 pointOffset, float4 anamorphicFactors, float2x2 anamorphicRotationMatrix)
{
	pointOffset.x = pointOffset.x * anamorphicFactors.x + pointOffset.x * anamorphicFactors.z;
	pointOffset.y = pointOffset.y * anamorphicFactors.y + pointOffset.y * anamorphicFactors.w;
	return mul(pointOffset, anamorphicRotationMatrix);
}

// Gathers min CoC from a horizontal range of pixels around the pixel at texcoord, for a range of -TILE_SIZE+1 to +TILE_SIZE+1.
// returns minCoC
float PerformTileGatherHorizontal(uint2 DTid)
{
	float tileSize = 1;
	float minCoC = 10;
	float coc;
	float2 offset = uint2(1, 0);
	for (float i = 0; i <= tileSize; ++i) {
		coc = TexCoCInput[ClampFullResolutionPixel(int2(DTid) + int2(offset))].r;
		minCoC = min(minCoC, coc);
		coc = TexCoCInput[ClampFullResolutionPixel(int2(DTid) - int2(offset))].r;
		minCoC = min(minCoC, coc);
		offset.x += 1;
	}
	return minCoC;
}

// Gathers min CoC from a vertical range of pixels around the pixel at texcoord from the high-res focus plane, for a range of -TILE_SIZE+1 to +TILE_SIZE+1.
// returns min CoC
float PerformTileGatherVertical(uint2 DTid)
{
	float tileSize = 1;
	float minCoC = 10;
	float coc;
	float2 offset = uint2(0, 1);
	for (float i = 0; i <= tileSize; ++i) {
		coc = TexCoCInput[ClampFullResolutionPixel(int2(DTid) + int2(offset))].r;
		minCoC = min(minCoC, coc);
		coc = TexCoCInput[ClampFullResolutionPixel(int2(DTid) - int2(offset))].r;
		minCoC = min(minCoC, coc);
		offset.y += 1;
	}
	return minCoC;
}

// Gathers the min CoC of the tile at texcoord and the 8 tiles around it.
float PerformNeighborTileGather(uint2 DTid)
{
	float minCoC = 10;
	float tileSizeX = 1;
	float tileSizeY = 1;
	// tile is TILE_SIZE*2+1 wide. So add that and substract that to get to neighbor tile right/left.
	// 3x3 around center.
	uint2 baseOffset = uint2(tileSizeX * 2 + 1, tileSizeY * 2 + 1);
	for (float i = -1; i < 2; i++) {
		for (float j = -1; j < 2; j++) {
			int2 coordOffset = int2(baseOffset) * int2(i, j);
			float coc = TexCoCInput[ClampFullResolutionPixel(int2(DTid) + coordOffset)].r;
			minCoC = min(minCoC, coc);
		}
	}
	return minCoC;
}

// Performs a small blur to the out of focus areas using a lower amount of rings. Additionally it calculates the luma of the fragment into alpha
// and makes sure the fragment post-blur has the maximum luminosity from the taken samples to preserve harder edges on highlights.
// In:	blurInfo, the pre-calculated disc blur information from the vertex shader.
// 		source, the source buffer to read RGBA data from
// Out: RGBA fragment that's the result of the disc-blur on the pixel at texcoord in source. A contains luma of RGB.
float4 PerformPreDiscBlur(DiscBlurInfo blurInfo, Texture2D source)
{
	const float radiusFactor = 1.0 / max(blurInfo.numberOfRings, 1);
	const float pointsFirstRing = max(blurInfo.numberOfRings - 3, 2);  // each ring has a multiple of this value of sample points.

	float4 fragment = source.SampleLevel(LinearSampler, GetInputUV(blurInfo.texcoord), 0);
	fragment.rgb = AccentuateWhites(fragment.rgb, blurInfo.texcoord);
	return fragment;
}

float4 PerformFullFragmentGaussianBlur(Texture2D source, float2 texcoord, uint2 DTid, float2 offsetWeight)
{
	float offset[6] = { 0.0, 1.4584295168, 3.40398480678, 5.3518057801, 7.302940716, 9.2581597095 };
	float weight[6] = { 0.13298, 0.23227575, 0.1353261595, 0.0511557427, 0.01253922, 0.0019913644 };

	float coc = TexCoCInput[DTid].r;
	float4 fragment = source[DTid];
	float fragmentLuma = Color::RGBToLuminance(fragment.rgb);
	float4 originalFragment = fragment;
	float absoluteCoC = abs(coc);
	float lengthPixelSize = length(float2(SharedData::BufferDim.z, SharedData::BufferDim.w));

	if (absoluteCoC < 0.2 || PostBlurSmoothing < 0.01 || fragmentLuma < 0.3) {
		// in focus or postblur smoothing isn't enabled or not really a highlight, ignore
		return fragment;
	}

	fragment *= weight[0];
	float2 factorToUse = offsetWeight * PostBlurSmoothing;

	for (int i = 1; i < 6; ++i) {
		float2 coordOffset = factorToUse * offset[i];
		float weightSample = weight[i];
		float2 positiveUV = ClampFullResolutionUV(texcoord + coordOffset);
		float sampleCoC = TexCoCInput.SampleLevel(LinearSampler, positiveUV, 0).r;
		float maskFactor = abs(sampleCoC) < 0.2;

		fragment += (originalFragment * maskFactor * weightSample) +
		            (source.SampleLevel(LinearSampler, positiveUV, 0) * (1 - maskFactor) * weightSample);

		float2 negativeUV = ClampFullResolutionUV(texcoord - coordOffset);
		sampleCoC = TexCoCInput.SampleLevel(LinearSampler, negativeUV, 0).r;
		maskFactor = abs(sampleCoC) < 0.2;

		fragment += (originalFragment * maskFactor * weightSample) +
		            (source.SampleLevel(LinearSampler, negativeUV, 0) * (1 - maskFactor) * weightSample);
	}
	return fragment;
}

[numthreads(1, 1, 1)] void CS_UpdateFocus(uint2 DTid : SV_DispatchThreadID) {
	float depth = AutoFocus ? max(GetDepth(FocusCoord) + AutoFocusOffsetPlane, 1e-6f) : ManualFocusPlane;
	float previousFocus = TexPreviousFocus[uint2(0, 0)];
	RWFocus[DTid] = lerp(previousFocus, depth, TransitionSpeed);
}

	[numthreads(8, 8, 1)] void CS_CalculateCoC(uint2 DTid : SV_DispatchThreadID)
{
	if (DTid.x >= (uint)SharedData::BufferDim.x || DTid.y >= (uint)SharedData::BufferDim.y)
		return;

	float2 uv = (DTid.xy + 0.5f) * SharedData::BufferDim.zw;
	float4 color = TexColor[GetInputPixel(DTid)];

	FocusInfo focusInfo;
	focusInfo.texcoord = uv;
	FillFocusInfoData(focusInfo);

	float coc = CalculateBlurDiscSize(focusInfo);
	// Keep only the interior of the clear-depth sky outside the blur. Pixels close
	// to depth-writing geometry retain progressively more of the normal CoC so the
	// boundary does not become a hard cut-out.
	float skyProtection = GetSkyInteriorProtection(DTid);
	coc = lerp(coc, 0.0f, skyProtection);
	// The moon writes a depth value immediately below the clear value even when
	// only a sliver is visible. Zero its CoC per pixel, without tracking a centre,
	// fitting a circle, or retaining any off-screen history.
	float moonProtection = GetMoonFarDepthProtection(DTid);
	coc = lerp(coc, 0.0f, moonProtection);
	// Use one depth-confirmed subject guard on both sides of the focus plane.  The
	// previous close-up head exception ignored depth and could expose its projected
	// circle around the neck or near a screen edge.
	float targetProtection = GetTargetDepthProtection(uv);
	coc = lerp(coc, 0.0f, targetProtection);
	RWTexCoC[DTid] = coc;
}

[numthreads(8, 8, 1)] void CS_CoCTile1(uint2 DTid : SV_DispatchThreadID) {
	if (IsOutsideFullResolution(DTid))
		return;

	RWTexCoC[DTid] = PerformTileGatherHorizontal(DTid);
}

	[numthreads(8, 8, 1)] void CS_CoCTile2(uint2 DTid : SV_DispatchThreadID)
{
	if (IsOutsideFullResolution(DTid))
		return;

	RWTexCoC[DTid] = PerformTileGatherVertical(DTid);
}

[numthreads(8, 8, 1)] void CS_CoCTileNeighbor(uint2 DTid : SV_DispatchThreadID) {
	if (IsOutsideFullResolution(DTid))
		return;

	RWTexCoC[DTid] = PerformNeighborTileGather(DTid);
}

	[numthreads(8, 8, 1)] void CS_CoCGaussian1(uint2 DTid : SV_DispatchThreadID)
{
	if (IsOutsideHalfResolution(DTid))
		return;

	float2 uv = 2.0f * (DTid.xy + 0.5f) * SharedData::BufferDim.zw;
	RWTexCoC[DTid] = PerformSingleValueGaussianBlur(
		TexCoCInput, uv, float2(2.0f * SharedData::BufferDim.z, 0.0f), true, SharedData::BufferDim.zw);
}

[numthreads(8, 8, 1)] void CS_CoCGaussian2(uint2 DTid : SV_DispatchThreadID) {
	if (IsOutsideHalfResolution(DTid))
		return;

	float2 uv = 2.0f * (DTid.xy + 0.5f) * SharedData::BufferDim.zw;
	RWTexCoC[DTid] = PerformSingleValueGaussianBlur(
		TexCoCInput, uv, float2(0.0f, 2.0f * SharedData::BufferDim.w), false,
		rcp(float2(GetHalfResolutionDimensions())));
}

	[numthreads(8, 8, 1)] void CS_Blur(uint2 DTid : SV_DispatchThreadID)
{
	if (IsOutsideHalfResolution(DTid))
		return;

	DiscBlurInfo blurInfo;
	blurInfo.texcoord = 2.0f * (DTid.xy + 0.5f) * SharedData::BufferDim.zw;
	blurInfo.numberOfRings = round(BlurQuality);
	blurInfo.farPlaneMaxBlurInPixels = (FarPlaneMaxBlur * 0.01f) * invBlurPixelSizeLength;
	blurInfo.nearPlaneMaxBlurInPixels = (NearPlaneMaxBlur * 0.01f) * invBlurPixelSizeLength;
	blurInfo.cocFactorPerPixel = blurPixelSizeLength * blurInfo.farPlaneMaxBlurInPixels;  // not needed for near plane.
	// Pre Blur
	float4 color = PerformPreDiscBlur(blurInfo, TexColor);
	if (ExperimentalTransparencyMode != 0)
	{
		int2 basePixel = int2(2 * DTid);
		float transparencyCandidate = 0.0f;
		transparencyCandidate = max(transparencyCandidate, GetDualDepthTransparencyCandidate(ClampFullResolutionPixel(basePixel + int2(0, 0))));
		transparencyCandidate = max(transparencyCandidate, GetDualDepthTransparencyCandidate(ClampFullResolutionPixel(basePixel + int2(1, 0))));
		transparencyCandidate = max(transparencyCandidate, GetDualDepthTransparencyCandidate(ClampFullResolutionPixel(basePixel + int2(0, 1))));
		transparencyCandidate = max(transparencyCandidate, GetDualDepthTransparencyCandidate(ClampFullResolutionPixel(basePixel + int2(1, 1))));
		color.a = transparencyCandidate;
	}
	RWTexOut[DTid] = color;
}

// First-stage density experiment: build a three-level color pyramid from the
// existing half-resolution pre-blur.  Only far-plane gather consumes it; the
// near plane, CoC preparation, combiner, and Test 4 aperture math are unchanged.
[numthreads(8, 8, 1)] void CS_ReduceColor(uint2 DTid : SV_DispatchThreadID)
{
	uint sourceWidth;
	uint sourceHeight;
	TexColor.GetDimensions(sourceWidth, sourceHeight);
	uint2 outputDimensions = max(uint2(1, 1), (uint2(sourceWidth, sourceHeight) + 1u) / 2u);
	if (any(DTid >= outputDimensions))
		return;

	int2 basePixel = int2(DTid) * 2;
	int2 sourceMaximum = int2(sourceWidth, sourceHeight) - 1;
	if (ExperimentalTransparencyMode == 0)
	{
		float4 color = 0.0f;
		[unroll] for (int sampleIndex = 0; sampleIndex < 4; ++sampleIndex)
		{
			int2 offset = int2(sampleIndex & 1, sampleIndex >> 1);
			color += TexColor[clamp(basePixel + offset, int2(0, 0), sourceMaximum)];
		}
		RWTexOut[DTid] = color * 0.25f;
		return;
	}

	float3 reducedColor = 0.0f;
	float transparencyCandidate = 0.0f;
	[unroll] for (int experimentalSampleIndex = 0; experimentalSampleIndex < 4; ++experimentalSampleIndex)
	{
		int2 offset = int2(experimentalSampleIndex & 1, experimentalSampleIndex >> 1);
		float4 sampleValue = TexColor[clamp(basePixel + offset, int2(0, 0), sourceMaximum)];
		reducedColor += sampleValue.rgb;
		transparencyCandidate = max(transparencyCandidate, sampleValue.a);
	}
	RWTexOut[DTid] = float4(reducedColor * 0.25f, transparencyCandidate);
}

float GetFarGatherMip(float kernelRadiusInPixels, float ringCount)
{
	// Preserve the completed renderer's early protected result for OFF and mode 1.
	if (KeepSkySharp != 0 && ExperimentalTransparencyMode != 2)
		return 0.0f;

	// Mip 0 is already half resolution. Match each tap to the average radial
	// spacing of the current concentric-ring kernel. Each coarser-level transition
	// waits until the spacing reaches the next full power of two, preserving more
	// aperture-edge detail.
	float halfResolutionRadius = kernelRadiusInPixels * 0.5f;
	float sampleSpacing = halfResolutionRadius / max(ringCount + 0.5f, 1.0f);
	float gatherMip = clamp(floor(log2(max(sampleSpacing, 1.0f))), 0.0f, 3.0f);
	if (KeepSkySharp != 0)
	{
		// The completed path and mode 1 stay on the protected half-resolution
		// source. Mode 2 starts from Test8's delayed/capped protected choice and
		// transitions toward its coarser 1.0.2-style choice at strong blur.
		float protectedMip = ExperimentalTransparencyMode == 2 ?
			clamp(gatherMip - 1.0f, 0.0f, 1.0f) : 0.0f;
		gatherMip = lerp(protectedMip, gatherMip, GetDeepSkyBlurBlend());
	}
	return gatherMip;
}

float4 SampleFarGatherColor(float2 uv, float mip)
{
	uint width = 1;
	uint height = 1;
	float4 color = 0.0f;
	if (mip < 0.5f)
	{
		TexColor.GetDimensions(width, height);
		color = TexColor.SampleLevel(LinearSampler, ClampToTexelCentres(uv, rcp(float2(width, height))), 0);
	}
	else if (mip < 1.5f)
	{
		TexFarGatherColor1.GetDimensions(width, height);
		color = TexFarGatherColor1.SampleLevel(LinearSampler, ClampToTexelCentres(uv, rcp(float2(width, height))), 0);
	}
	else if (mip < 2.5f)
	{
		TexFarGatherColor2.GetDimensions(width, height);
		color = TexFarGatherColor2.SampleLevel(LinearSampler, ClampToTexelCentres(uv, rcp(float2(width, height))), 0);
	}
	else
	{
		TexFarGatherColor3.GetDimensions(width, height);
		color = TexFarGatherColor3.SampleLevel(LinearSampler, ClampToTexelCentres(uv, rcp(float2(width, height))), 0);
	}
	return color;
}

[numthreads(8, 8, 1)] void CS_FarBlur(uint2 DTid : SV_DispatchThreadID) {
	if (IsOutsideHalfResolution(DTid))
		return;

	DiscBlurInfo blurInfo;
	blurInfo.texcoord = 2.0f * (DTid.xy + 0.5f) * SharedData::BufferDim.zw;
	blurInfo.numberOfRings = GetFilledApertureRingCount(round(BlurQuality));
	blurInfo.farPlaneMaxBlurInPixels = (FarPlaneMaxBlur * 0.01f) * invBlurPixelSizeLength;
	blurInfo.nearPlaneMaxBlurInPixels = (NearPlaneMaxBlur * 0.01f) * invBlurPixelSizeLength;
	blurInfo.cocFactorPerPixel = blurPixelSizeLength * blurInfo.farPlaneMaxBlurInPixels;  // not needed for near plane.

	const float pointsFirstRing = GetFilledAperturePointsFirstRing();  // each ring has a multiple of this value of sample points.
	float4 color = TexColor[ClampHalfResolutionPixel(int2(DTid))];
	float colorRadius = TexCoCInput[ClampFullResolutionPixel(int2(2 * DTid))].r;
	// we'll not process near plane fragments as they're processed in a separate pass.
	if (colorRadius < blurPixelSizeLength || blurInfo.farPlaneMaxBlurInPixels <= 0) {
		// near plane fragment, will be done in near plane pass
		RWTexOut[DTid] = color;
		return;
	}
	float bokehBusyFactorToUse = saturate(1.0 - BokehBusyFactor);  // use the busy factor as an edge bias on the blur, not the highlights
	float4 average = float4(color.rgb * colorRadius * bokehBusyFactorToUse, bokehBusyFactorToUse);
	float3 apertureHighlightSum = 0.0f;
	float apertureHighlightWeightSum = 0.0f;
	float3 apertureHighlightRimSum = 0.0f;
	float apertureHighlightRimWeightSum = 0.0f;
	if (IsApertureFillEnabled())
	{
		float centerHighlightWeight = CalculateApertureHighlightWeight(color.rgb, 0.0f, colorRadius);
		if (centerHighlightWeight > 0.0f)
			centerHighlightWeight *= GetSkyHighlightEligibility(blurInfo.texcoord);
		apertureHighlightSum = color.rgb * centerHighlightWeight;
		apertureHighlightWeightSum = centerHighlightWeight;
	}
	float2 pointOffset = float2(0, 0);
	float2 ringRadiusDeltaCoords = (SharedData::BufferDim.zw * blurInfo.farPlaneMaxBlurInPixels * colorRadius) / blurInfo.numberOfRings;
	float2 currentRingRadiusCoords = ringRadiusDeltaCoords;
	float cocPerRing = (colorRadius * FarPlaneMaxBlur) / blurInfo.numberOfRings;
	float gatherMip = GetFarGatherMip(blurInfo.farPlaneMaxBlurInPixels * colorRadius, blurInfo.numberOfRings);
	float deepSkyBlurBlend = GetDeepSkyBlurBlend();
	float effectiveFarBlurRadius = blurInfo.farPlaneMaxBlurInPixels * colorRadius;
	float transparencySuppressionRamp = ExperimentalTransparencyMode != 0 ?
		smoothstep(8.0f, 24.0f, effectiveFarBlurRadius) : 0.0f;
	float centerTransparencyCandidate = ExperimentalTransparencyMode != 0 ? saturate(color.a) : 0.0f;
	// Transparency Edge-Only Boundary Test6: broad transparent interiors already
	// contain the scenery composited behind them. Applying the stronger boundary
	// compensation across the whole candidate region sharpens that scenery along
	// with the veil. Erode the half-resolution candidate mask with its four direct
	// neighbours and reserve the stronger compensation for candidate-side edges.
	// Keep this work inside the optional branch so the completed OFF path remains
	// byte-for-byte equivalent in its gather decisions.
	float transparencyCandidateConfidence = 0.0f;
	float transparencyBoundaryConfidence = 0.0f;
	if (ExperimentalTransparencyMode != 0)
	{
		float minimumTransparencyNeighbour = centerTransparencyCandidate;
		minimumTransparencyNeighbour = min(
			minimumTransparencyNeighbour,
			saturate(TexColor[ClampHalfResolutionPixel(int2(DTid) + int2(1, 0))].a));
		minimumTransparencyNeighbour = min(
			minimumTransparencyNeighbour,
			saturate(TexColor[ClampHalfResolutionPixel(int2(DTid) + int2(-1, 0))].a));
		minimumTransparencyNeighbour = min(
			minimumTransparencyNeighbour,
			saturate(TexColor[ClampHalfResolutionPixel(int2(DTid) + int2(0, 1))].a));
		minimumTransparencyNeighbour = min(
			minimumTransparencyNeighbour,
			saturate(TexColor[ClampHalfResolutionPixel(int2(DTid) + int2(0, -1))].a));
		float transparencyBoundaryBand = smoothstep(
			0.025f,
			0.20f,
			saturate(centerTransparencyCandidate - minimumTransparencyNeighbour));
		transparencyCandidateConfidence = smoothstep(0.05f, 0.50f, centerTransparencyCandidate);
		transparencyBoundaryConfidence = transparencyCandidateConfidence * transparencyBoundaryBand;
	}
	float transparencyInteriorCompensation = ExperimentalTransparencyMode == 2 ?
		lerp(
			NearFarDistanceCompensation,
			max(NearFarDistanceCompensation, 3.25f),
			transparencyCandidateConfidence) : NearFarDistanceCompensation;
	float adaptiveDistanceCompensation = lerp(
		transparencyInteriorCompensation,
		max(NearFarDistanceCompensation, 5.0f),
		transparencyBoundaryConfidence);
	float ringDistance = 0;
	float pointsOnRing = pointsFirstRing;
	for (float ringIndex = 0; ringIndex < blurInfo.numberOfRings; ringIndex++) {
		float anglePerPoint = Math::TAU / pointsOnRing;
		float angle = anglePerPoint;
		float ringWeight = IsApertureFillEnabled() ? 1.0f :
			lerp(ringIndex / blurInfo.numberOfRings, 1, bokehBusyFactorToUse);
		ringDistance += cocPerRing;
		float normalizedRingRadius = (ringIndex + 1.0f) / blurInfo.numberOfRings;
		float apertureRimFactor = GetApertureRimFactor(normalizedRingRadius);
		for (float pointNumber = 0; pointNumber < pointsOnRing; pointNumber++) {
			sincos(angle, pointOffset.y, pointOffset.x);
			float2 shapedPointOffset = ApplyFarApertureShape(pointOffset, angle);
			float2 layeredPointOffset = ApplyPetzvalMorph(shapedPointOffset, blurInfo.texcoord);
				float2 tapCoords = float2(
					blurInfo.texcoord + (layeredPointOffset * currentRingRadiusCoords));
				float2 fullResolutionTap = ClampFullResolutionUV(tapCoords);
				float2 halfResolutionTap = ClampHalfResolutionUV(tapCoords);
				float sampleRadius = TexCoCInput.SampleLevel(LinearSampler, fullResolutionTap, 0).r;
				float4 tap = 0;
				float sampleWeight = CalculateSampleWeight(
					sampleRadius * FarPlaneMaxBlur, ringDistance);
				if (ExperimentalTransparencyMode != 0)
					sampleWeight = CalculateSampleWeightWithCompensation(
						sampleRadius * FarPlaneMaxBlur, ringDistance, adaptiveDistanceCompensation);
				float weight = (sampleRadius >= 0) * ringWeight * sampleWeight;
				// Keep Sky Sharp now treats the raw depth classification as a gather
				// boundary as well as a final compositing mask.
				weight *= GetSkyGatherEligibility(fullResolutionTap, deepSkyBlurBlend);
				weight *= (1.0 + min(FarPlaneMaxBlur, 3.0f) * saturate(colorRadius - sampleRadius));
				if (weight > 0) {
					tap = SampleFarGatherColor(halfResolutionTap, gatherMip);
					if (ExperimentalTransparencyMode != 0)
					{
						float tapTransparencyCandidate = smoothstep(0.05f, 0.50f, saturate(tap.a));
						float outwardTransparencyTransport =
							tapTransparencyCandidate * (1.0f - centerTransparencyCandidate);
						weight *= 1.0f -
							0.70f * transparencySuppressionRamp * outwardTransparencyTransport;
					}
					float apertureHighlightWeight = CalculateApertureHighlightWeight(
						tap.rgb, normalizedRingRadius, colorRadius);
					if (apertureHighlightWeight > 0.0f)
						apertureHighlightWeight *= GetSkyHighlightEligibility(fullResolutionTap);
					float weightedHighlight = apertureHighlightWeight * weight;
					apertureHighlightSum += tap.rgb * weightedHighlight;
					apertureHighlightWeightSum += weightedHighlight;
					float weightedRimHighlight = weightedHighlight * apertureRimFactor;
					apertureHighlightRimSum += tap.rgb * weightedRimHighlight;
					apertureHighlightRimWeightSum += weightedRimHighlight;
				}
				average.rgb += tap.rgb * weight;
				average.w += weight;
			angle += anglePerPoint;
		}
		pointsOnRing += pointsFirstRing;
		currentRingRadiusCoords += ringRadiusDeltaCoords;
	}
	// A strict CoC-compatibility test can reject every far-gather tap. Avoid
	// normalizing an empty colour sum in that exceptional case.
	if (average.w <= 1e-5f) {
		color.a = 0.0f;
		RWTexOut[DTid] = color;
		return;
	}
	float inverseWeight = rcp(average.w + (average.w == 0));
	color.rgb = average.rgb * inverseWeight;
	color.rgb = BlendSoftApertureHighlight(color.rgb, apertureHighlightSum, apertureHighlightWeightSum, average.w);
	RWTexOut[DTid] = color;
}

	[numthreads(8, 8, 1)] void CS_NearBlur(uint2 DTid : SV_DispatchThreadID)
{
	if (IsOutsideHalfResolution(DTid))
		return;

	DiscBlurInfo blurInfo;
	blurInfo.texcoord = 2.0f * (DTid.xy + 0.5f) * SharedData::BufferDim.zw;
	blurInfo.numberOfRings = round(BlurQuality);
	blurInfo.farPlaneMaxBlurInPixels = (FarPlaneMaxBlur * 0.01f) * invBlurPixelSizeLength;
	blurInfo.nearPlaneMaxBlurInPixels = (NearPlaneMaxBlur * 0.01f) * invBlurPixelSizeLength;
	blurInfo.cocFactorPerPixel = blurPixelSizeLength * blurInfo.farPlaneMaxBlurInPixels;  // not needed for near plane.

	float4 color = TexColor[ClampHalfResolutionPixel(int2(DTid))];
	// r contains blurred CoC, g contains original CoC. Original is negative.
	float2 colorRadii = float2(
		TexCoCBlurredInput[ClampHalfResolutionPixel(int2(DTid))],
		TexCoCInput[ClampFullResolutionPixel(int2(2 * DTid))]);
	float colorRadiusToUse = colorRadii.r;

	if (colorRadii.r <= blurPixelSizeLength) {
		// the blurred CoC value is still 0, we'll never end up with a pixel that has a different value than color, so abort now by
		// returning the color we already read.
		color.a = 0;
		RWTexOut[DTid] = color;
		return;
	}

	// use one extra ring as undersampling is really prominent in near-camera objects.
	float numberOfRings = GetFilledApertureRingCount(max(blurInfo.numberOfRings, 1) + 1);
	float pointsFirstRing = GetFilledAperturePointsFirstRing();
	// luma is stored in alpha
	float bokehBusyFactorToUse = saturate(1.0 - BokehBusyFactor);  // use the busy factor as an edge bias on the blur, not the highlights
	float4 average = float4(color.rgb * colorRadiusToUse * bokehBusyFactorToUse, bokehBusyFactorToUse);
	// Include the centre sample in the highlight estimate. The previous near path
	// only inspected the concentric rings, so a small highlight at the centre of
	// its own blur could be weaker than the outline surrounding it.
	float centerApertureHighlightWeight = CalculateNearApertureHighlightWeight(color.rgb, colorRadiusToUse);
	if (centerApertureHighlightWeight > 0.0f)
		centerApertureHighlightWeight *= GetSkyHighlightEligibility(blurInfo.texcoord);
	float3 apertureHighlightSum = color.rgb * centerApertureHighlightWeight;
	float apertureHighlightWeightSum = centerApertureHighlightWeight;
	// Keep a second mean from the aperture perimeter. It reintroduces a small
	// amount of polygon definition without returning to the brightest-tap rim
	// enhancement that made foreground highlights look hollow.
	float3 apertureHighlightRimSum = 0.0f;
	float apertureHighlightRimWeightSum = 0.0f;
	float2 pointOffset = float2(0, 0);
	float nearPlaneBlurInPixels = blurInfo.nearPlaneMaxBlurInPixels * colorRadiusToUse;
	float2 ringRadiusDeltaCoords = float2(SharedData::BufferDim.z, SharedData::BufferDim.w) * (nearPlaneBlurInPixels / (numberOfRings - 1));
	float pointsOnRing = pointsFirstRing;
	float2 currentRingRadiusCoords = ringRadiusDeltaCoords;
	for (float ringIndex = 0; ringIndex < numberOfRings; ringIndex++) {
		float anglePerPoint = Math::TAU / pointsOnRing;
		float angle = anglePerPoint;
		// no further weight needed, bleed all you want.
		float weight = IsApertureFillEnabled() ? 1.0f :
			lerp(ringIndex / numberOfRings, 1, smoothstep(0, 1, bokehBusyFactorToUse));
		float normalizedRingRadius = (ringIndex + 1.0f) / numberOfRings;
		float apertureRimFactor = GetApertureRimFactor(normalizedRingRadius);
		for (float pointNumber = 0; pointNumber < pointsOnRing; pointNumber++) {
			sincos(angle, pointOffset.y, pointOffset.x);
			float2 shapedPointOffset = ApplyApertureShape(pointOffset, angle);
			float2 layeredPointOffset = ApplyPetzvalMorph(shapedPointOffset, blurInfo.texcoord);
				float2 tapCoords = float2(
					blurInfo.texcoord + (layeredPointOffset * currentRingRadiusCoords));
				float2 fullResolutionTap = ClampFullResolutionUV(tapCoords);
				float2 halfResolutionTap = ClampHalfResolutionUV(tapCoords);
				float4 tap = TexColor.SampleLevel(LinearSampler, halfResolutionTap, 0);
				float apertureHighlightWeight = CalculateNearApertureHighlightWeight(
					tap.rgb, colorRadiusToUse);
				if (apertureHighlightWeight > 0.0f)
					apertureHighlightWeight *= GetSkyHighlightEligibility(fullResolutionTap);
				float weightedHighlight = apertureHighlightWeight * weight;
				apertureHighlightSum += tap.rgb * weightedHighlight;
				apertureHighlightWeightSum += weightedHighlight;
				float weightedRimHighlight = weightedHighlight * apertureRimFactor;
				apertureHighlightRimSum += tap.rgb * weightedRimHighlight;
				apertureHighlightRimWeightSum += weightedRimHighlight;
				average.rgb += tap.rgb * weight;
				average.w += weight;
			angle += anglePerPoint;
		}
		pointsOnRing += pointsFirstRing;
		currentRingRadiusCoords += ringRadiusDeltaCoords;
	}
	// Keep the validated empty-gather safety guard. It is normally unreachable
	// with the restored 1.0.2 colour gather, but remains harmless protection
	// against invalid normalization if a future aperture produces no samples.
	if (average.w <= 1e-5f) {
		color.a = 0.0f;
		RWTexOut[DTid] = color;
		return;
	}
	float inverseWeight = rcp(average.w + (average.w == 0));
	average.rgb *= inverseWeight;
	float apertureRimBlend = GetApertureRimBlend();
	if (apertureRimBlend > 0.0f && apertureHighlightWeightSum > 0.0f && apertureHighlightRimWeightSum > 0.0f) {
		float3 fullHighlightMean = apertureHighlightSum / apertureHighlightWeightSum;
		float3 rimHighlightMean = apertureHighlightRimSum / apertureHighlightRimWeightSum;
		apertureHighlightSum = lerp(fullHighlightMean, rimHighlightMean, apertureRimBlend) * apertureHighlightWeightSum;
	}
	average.rgb = BlendSoftApertureHighlight(average.rgb, apertureHighlightSum, apertureHighlightWeightSum, average.w);
	float alpha = saturate((min(2.5, NearPlaneMaxBlur) + 0.4) * (colorRadiusToUse > 0.1 ? (colorRadii.g <= 0 ? 2 : 1) * colorRadiusToUse : max(colorRadiusToUse, -colorRadii.g)));
	color.rgb = average.rgb;
	color.a = alpha;
	RWTexOut[DTid] = color;
}

[numthreads(8, 8, 1)] void CS_TentFilter(uint2 DTid : SV_DispatchThreadID) {
	if (IsOutsideHalfResolution(DTid))
		return;

	float4 average;
	int2 pixel = int2(DTid);
	average = TexColor[ClampHalfResolutionPixel(pixel + int2(-1, -1))];
	average += TexColor[ClampHalfResolutionPixel(pixel + int2(0, -1))] * 2;
	average += TexColor[ClampHalfResolutionPixel(pixel + int2(1, -1))];
	average += TexColor[ClampHalfResolutionPixel(pixel + int2(-1, 0))] * 2;
	average += TexColor[ClampHalfResolutionPixel(pixel)] * 4;
	average += TexColor[ClampHalfResolutionPixel(pixel + int2(1, 0))] * 2;
	average += TexColor[ClampHalfResolutionPixel(pixel + int2(-1, 1))];
	average += TexColor[ClampHalfResolutionPixel(pixel + int2(0, 1))] * 2;
	average += TexColor[ClampHalfResolutionPixel(pixel + int2(1, 1))];
	average /= 16;
	RWTexOut[DTid] = average;
}

	[numthreads(8, 8, 1)] void CS_Combiner(uint2 DTid : SV_DispatchThreadID)
{
	if (IsOutsideFullResolution(DTid))
		return;

	float2 uv = (DTid.xy + 0.5f) * SharedData::BufferDim.zw;
	// first blend far plane with original buffer, then near plane on top of that.
	float4 sourceFragment = TexColor[GetInputPixel(DTid)];
	float4 originalFragment = sourceFragment;
	originalFragment.rgb = AccentuateWhites(originalFragment.rgb, uv);
	float2 halfResolutionUV = ClampHalfResolutionUV(uv);
	float4 farFragment = TexFarBlur.SampleLevel(LinearSampler, halfResolutionUV, 0);
	float4 nearFragment = TexNearBlur.SampleLevel(LinearSampler, halfResolutionUV, 0);
	float pixelCoC = TexCoCInput[DTid].r;
	// multiply with far plane max blur so if we need to have 0 blur we get full res
	float realCoC = pixelCoC * saturate(FarPlaneMaxBlur);
	// all CoC's > 0.1 are full far fragment, below that, we're going to blend. This avoids shimmering far plane without the need of a
	// 'magic' number to boost up the alpha.
	float blendFactor = (realCoC > 0.1) ? 1 : smoothstep(0, 1, (realCoC / 0.1));
	float4 color;
	color = lerp(originalFragment, farFragment, blendFactor);
	float nearBlend = nearFragment.a * (NearPlaneMaxBlur != 0);
	float nearBlurProtection = max(GetTargetDepthProtection(uv), GetFocusRangeProtection(uv));
	nearBlend *= 1.0f - nearBlurProtection;
	color.rgb = lerp(color.rgb, nearFragment.rgb, nearBlend);
	float highlightEffectDepthMask = smoothstep(0.02f, 0.18f, realCoC);
	color.rgb += (CalculateDiffractionStarburst(uv) + CalculateBokehCoreFill(uv, realCoC)) * highlightEffectDepthMask;
	float skyProtection = RecoverSkyInteriorProtection(DTid, uv, pixelCoC);
	color.rgb = lerp(color.rgb, sourceFragment.rgb, skyProtection);
	// Exact sky restoration can make alpha-tested foliage and other thin
	// silhouettes look sharp only where they cross the sky. Reapply
	// a fractional amount of the filtered far layer to clear-depth boundary pixels
	// using local geometry coverage. Interior sky remains exact and sharp, while
	// the one-pixel transition can carry the same DoF softness as the object.
	if (KeepSkySharp != 0 && GetSkyClearDepthMask(DTid) > 0.5f)
	{
		float geometryCoverage = 1.0f - GetLocalSkyCoverage(DTid);
		// Mode 2's broad Test8 feather replaces this one-pixel repair at strong blur,
		// so fade the repair out with the same frame-wide transition.
		float boundaryBlend = geometryCoverage * saturate(FarPlaneMaxBlur) * (1.0f - GetDeepSkyBlurBlend());
		color.rgb = lerp(color.rgb, farFragment.rgb, boundaryBlend);
	}
	// Restore the exact source texel for the moon. This is deliberately repeated
	// after both blur layers so a near foreground object cannot punch a blurred
	// circular or historical mask into the scene.
	float moonProtection = GetMoonFarDepthProtection(DTid);
	color.rgb = lerp(color.rgb, sourceFragment.rgb, moonProtection);
	color.a = 1.0;
	RWTexOut[DTid] = color;
}

uint2 HighlightGlowDimensions();

[numthreads(8, 8, 1)] void CS_PostSmoothing1(uint2 DTid : SV_DispatchThreadID) {
	if (IsOutsideFullResolution(DTid))
		return;

	float2 uv = (DTid.xy + 0.5f) * SharedData::BufferDim.zw;

	RWTexOut[DTid] = PerformFullFragmentGaussianBlur(TexColor, uv, DTid, float2((SharedData::BufferDim.z), 0.0));
}

	[numthreads(8, 8, 1)] void CS_PostSmoothing2AndFocusing(uint2 DTid : SV_DispatchThreadID)
{
	if (IsOutsideFullResolution(DTid))
		return;

	float2 uv = (DTid.xy + 0.5f) * SharedData::BufferDim.zw;

	float4 color = PerformFullFragmentGaussianBlur(TexPostSmoothInput, uv, DTid, float2(0.0, (SharedData::BufferDim.w)));
	float4 originalColor = TexColor[GetInputPixel(DTid)];

	float coc = abs(TexCoCInput[DTid].r);
	color.rgb = lerp(originalColor.rgb, color.rgb, saturate(coc < length(SharedData::BufferDim.zw) ? 0 : 4 * coc));
	if (ExperimentalTransparencyMode != 0)
	{
		float transparencyCandidate = GetDualDepthTransparencyCandidate(DTid);
		float blurParticipation = saturate(4.0f * coc);
		float confidenceDetailGain = lerp(0.90f, 1.55f, transparencyCandidate);
		float detailBlend = transparencyCandidate * blurParticipation * confidenceDetailGain;
		float3 fineDetail;
		float3 mediumBand;
		float fineContrast;
		GetOriginalSceneBands(DTid, fineDetail, mediumBand, fineContrast);
		color.rgb += fineDetail * detailBlend;

		float effectiveFarBlurRadius =
			(FarPlaneMaxBlur * 0.01f) * invBlurPixelSizeLength * max(TexCoCInput[DTid].r, 0.0f);
		float mediumBlurRamp = smoothstep(8.0f, 24.0f, effectiveFarBlurRadius);
		float alignedTransparencyCoverage;
		float transparencyInterior = GetAlignedTransparencyInterior(uv, alignedTransparencyCoverage);
		float smoothSurface = 1.0f - smoothstep(0.025f, 0.125f, fineContrast);
		float mediumStrength =
			0.35f * transparencyCandidate * transparencyInterior * mediumBlurRamp * smoothSurface;
		float originalLuminance = dot(originalColor.rgb, float3(0.2126f, 0.7152f, 0.0722f));
		float mediumLimit = max(0.015f, 0.08f * max(originalLuminance, 0.25f));
		float3 veilMediumBand = clamp(mediumBand, -mediumLimit.xxx, mediumLimit.xxx);
		color.rgb = max(color.rgb + veilMediumBand * mediumStrength, 0.0f);

		float thinTransparency = saturate(alignedTransparencyCoverage - transparencyInterior);
		float structuredSurface = smoothstep(0.035f, 0.160f, fineContrast);
		float thinBlurRamp = smoothstep(3.0f, 14.0f, effectiveFarBlurRadius);
		float thinHairStrength =
			0.65f * transparencyCandidate * thinTransparency * thinBlurRamp * structuredSurface;
		float thinHairLimit = max(0.020f, 0.12f * max(originalLuminance, 0.25f));
		float3 thinHairBand = clamp(mediumBand, -thinHairLimit.xxx, thinHairLimit.xxx);
		color.rgb = max(color.rgb + thinHairBand * thinHairStrength, 0.0f);
	}
	// Final restoration prevents the full-resolution smoothing passes from
	// softening a moon pixel whose CoC was deliberately set to zero.
	float moonProtection = GetMoonFarDepthProtection(DTid);
	color.rgb = lerp(color.rgb, originalColor.rgb, moonProtection);

	if (HighlightGlowStrength > 0.0f) {
        // t10 is otherwise unused in this pass; the normal far-gather role stays unchanged.
        uint2 glowDim=HighlightGlowDimensions();
        float2 glowUV=clamp(uv,0.5f/float2(glowDim),1.0f-0.5f/float2(glowDim));
        color.rgb+=TexFarGatherColor3.SampleLevel(LinearSampler,glowUV,0).rgb*HighlightGlowStrength;
    }
    RWTexOut[DTid] = float4(color.rgb, 1.0f);
}

#include "Common/HighlightGlow.hlsli"
