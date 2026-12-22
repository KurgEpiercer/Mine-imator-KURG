/// @arg valueid

function tl_value_is_string(vid)
{
	return (vid = e_value.TEXT ||
			vid = e_value.TEXT_HALIGN ||
			vid = e_value.TEXT_VALIGN ||
			vid = e_value.TRANSITION ||
			vid = e_value.ENV_BIOME ||
			vid = e_value.CAM_FX_OUTLINE_BLEND_MODE ||
			vid = e_value.FOG_COLOR_RAMP ||
			vid = e_value.FOG_DENSITY_RAMP ||
			(vid >= e_value.AXIS_TRANS_POS_X && vid <= e_value.AXIS_TRANS_SCA_Z))
}
