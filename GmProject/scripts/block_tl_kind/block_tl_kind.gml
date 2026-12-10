/// block_tl_kind(block)
/// @arg block
/// @desc KURG: the kind a timeline block is grouped under when importing (wall and standing signs share "sign").

function block_tl_kind(block)
{
	if (block.tl_model_name != "")
		return block.tl_model_name
	return block.name
}
