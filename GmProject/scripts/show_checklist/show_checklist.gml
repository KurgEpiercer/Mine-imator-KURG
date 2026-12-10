/// CppSeparate ArrType show_checklist(StringType, ArrType)
/// show_checklist(text, labels)
/// @arg text
/// @arg labels
/// @desc KURG: modal dialog with one ticked checkbox per label. Returns an array of booleans (all false on "Skip all").
/// The native version (Gml/UtilFunc.cpp) shows a Qt dialog; this fallback keeps everything.

function show_checklist(text, labels)
{
	var result = array();
	for (var i = 0; i < array_length(labels); i++)
		result[i] = true
	return result
}
