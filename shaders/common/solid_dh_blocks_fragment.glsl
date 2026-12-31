#include "/lib/config.glsl"

// == Uniforms
uniform float light_mix;
uniform float nightVision;
uniform float rainStrength;
uniform float wetness;
uniform vec3 fogColor;
uniform float pixelSizeX;
uniform float pixelSizeY;
uniform sampler2D gaux4;
uniform float dhNearPlane;
uniform float dhFarPlane;
uniform float far;
uniform vec3 cameraPosition;
uniform int dhRenderDistance;
uniform float viewWidth;
uniform float viewHeight;
uniform float day_moment;
uniform float day_mixer;
uniform float night_mixer;

// == Varyings
varying vec2 texcoord;
varying vec4 tint_color;
varying vec3 direct_light_color;
varying vec3 candle_color;
varying float direct_light_strength;
varying vec3 omni_light;
varying vec4 position;
varying vec4 sub_position;
varying float fog_adj;
varying float dist_ratio;
varying float sunInfluence;

// == Utility
#include "/lib/luma.glsl"
#include "/lib/dither.glsl"
#include "/lib/day_blend.glsl"

vec3 computeRealLightDH(vec3 omni, vec3 directColor, float directStrength, float shadow, vec3 candle, float rain) {
    return omni + vec3(shadow) * directColor * directStrength * (1.0 - (rain * 0.75)) + candle;
}

// == Main function

void main() {
    //if(fragment_cull()) discard;
    #if AA_TYPE > 0 
        float dither = shifted_dither13(gl_FragCoord.xy);
    #else
        float dither = r_dither(gl_FragCoord.xy);
    #endif

    // Avoid render unnecessary DH
    float t = far - dhNearPlane;
    float inf = t * TRANSITION_DH_INF;
    float view_dist = length(position.xyz);
    if(view_dist < dhNearPlane + inf) {
        discard;
        return;
    }

    vec4 block_color = tint_color;
    
    // Synthetic pseudo-texture
    vec3 synth_pos = (position.xyz + cameraPosition) * 8.0;
    synth_pos = floor(synth_pos + 0.01);
    float synth_noise = (hash13(synth_pos) - 0.5) * 0.1;
    block_color.rgb += vec3(synth_noise);
    block_color.rgb = clamp(block_color.rgb, vec3(0.0), vec3(1.0));
    block_color.rgb = saturate(block_color.rgb, mix(1.0, 0.75, rainStrength));
    float block_luma = luma(tint_color.rgb);

    vec3 final_candle_color = candle_color;

    float shadow_c = abs((light_mix * 2.0) - 1.0);

    vec3 real_light = computeRealLightDH(omni_light, direct_light_color, direct_light_strength, shadow_c, final_candle_color, rainStrength);

    block_color.rgb *= mix(real_light, vec3(1.0), nightVision * 0.125);
    block_color.rgb *= mix(vec3(1.0, 1.0, 1.0), vec3(NV_COLOR_R, NV_COLOR_G, NV_COLOR_B), nightVision);

    block_color = clamp(block_color, vec4(0.0), vec4(vec3(50.0), 1.0));

    #include "/src/finalcolor_dh.glsl"
    #include "/src/writebuffers.glsl"
}
