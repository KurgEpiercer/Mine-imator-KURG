function json_save_value(value)
{
	if (is_bool(value))
		buffer_write_string(value ? "true" : "false")
	else if (is_real(value) || is_int32(value) || is_int64(value))
		buffer_write_string((value * 0 = 0) ? string_decimals(value) : "0") // NaN/infinity would make the file unreadable
	else if (is_array(value))
		json_save_array(value, array_length(value))
	else
	{
		buffer_write_byte(e_json_char.QUOTE)
		buffer_write_string(value)
		buffer_write_byte(e_json_char.QUOTE)
	}
}
