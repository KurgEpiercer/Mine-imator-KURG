function toasts_startup()
{
	toast_list = ds_list_create()
	toast_amount = 0
	
	toast_script = null
	toast_script_value = null
	toast_mouseon = false
	toast_last = null
	
	var newsurl = link_news;
	// The server only knows plain numbers: "2.1 Pre-release 1" would return news for every old release
	newsurl += "?version=" + string_copy(mineimator_version + " ", 1, string_pos(" ", mineimator_version + " ") - 1)
	newsurl += "&platform=" + string(platform_get())
	newsurl += "&os=" + string(os_get())
	http_alert_news = http_get(newsurl)
}
