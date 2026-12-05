// Two-tone toon ramp with a soft rim. Hit flash is a material_overlay (ToonRig.set_flash), not a shader uniform.
shader_type spatial;
render_mode diffuse_toon, specular_disabled;

uniform vec4 albedo : source_color = vec4(0.8, 0.8, 0.8, 1.0);
uniform float shade_floor : hint_range(0.0, 1.0) = 0.45;
uniform float rim_strength : hint_range(0.0, 1.0) = 0.25;

void fragment() {
	ALBEDO = albedo.rgb;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * rim_strength;
	EMISSION = albedo.rgb * rim;
}

void light() {
	float d = dot(NORMAL, LIGHT);
	float band = mix(shade_floor, 1.0, smoothstep(0.0, 0.04, d));
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * band / PI;
}
