#pragma once

#include <cmath>
#include <cstdint>

namespace CppProject
{
	namespace legacy_block_cache
	{
		// KURG: tall (48 row) caches use the texture order of MISU's 26.1/26.2 assets. 2.1 dropped the dried ghast
		// tentacles and the shelves from that list, shelves get the planks of their wood instead.
		constexpr int64_t MoveTallSlot(int64_t slot)
		{
			constexpr int planks[] = { 8, 9, 10, 11, 12, 13, 756, 803, 944, 792, 568, 580 };
			if (slot < 987)
				return slot;
			if (slot < 1009)
				return slot - ((slot - 987) / 7 + 1);
			if (slot < 1057)
				return planks[(slot - 1009) / 4];
			return slot - 52;
		}
		static_assert(MoveTallSlot(986) == 986 && MoveTallSlot(988) == 987 && MoveTallSlot(1007) == 1004 &&
			MoveTallSlot(1041) == 944 && MoveTallSlot(1056) == 580 && MoveTallSlot(1057) == 1005, "Moved texture slots");

		inline bool MapFaceUv(const double* u, const double* v, int count,
			int legacySheetWidth, int legacySheetHeight, int sheetWidth, int sheetHeight,
			double* mappedU, double* mappedV)
		{
			if (!u || !v || !mappedU || !mappedV || count < 3 || count > 4 ||
				legacySheetWidth <= 0 || legacySheetHeight <= 0 || sheetWidth <= 0 || sheetHeight <= 0)
				return false;

			double centerU = 0, centerV = 0;
			for (int i = 0; i < count; i++)
			{
				if (!std::isfinite(u[i]) || !std::isfinite(v[i]))
					return false;

				centerU += u[i];
				centerV += v[i];
			}

			if (!std::isfinite(centerU) || !std::isfinite(centerV))
				return false;

			const double scaledCenterU = centerU * legacySheetWidth / count;
			const double scaledCenterV = centerV * legacySheetHeight / count;
			if (!std::isfinite(scaledCenterU) || !std::isfinite(scaledCenterV) ||
				scaledCenterU < 0 || scaledCenterU >= legacySheetWidth ||
				scaledCenterV < 0 || scaledCenterV >= legacySheetHeight)
				return false;

			const int col = static_cast<int>(std::floor(scaledCenterU));
			const int row = static_cast<int>(std::floor(scaledCenterV));
			if (col < 0 || col >= legacySheetWidth || row < 0 || row >= legacySheetHeight)
				return false;

			int64_t slot = int64_t(row) * legacySheetWidth + col;
			if (legacySheetHeight == 48)
				slot = MoveTallSlot(slot);
			if (slot >= int64_t(sheetWidth) * sheetHeight)
				return false;

			const int targetCol = int(slot % sheetWidth);
			const int targetRow = int(slot / sheetWidth);
			for (int i = 0; i < count; i++)
			{
				mappedU[i] = (targetCol + u[i] * legacySheetWidth - col) / sheetWidth;
				mappedV[i] = (targetRow + v[i] * legacySheetHeight - row) / sheetHeight;
				if (!std::isfinite(mappedU[i]) || !std::isfinite(mappedV[i]))
					return false;
			}

			return true;
		}
	}
}