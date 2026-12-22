#include "Generated/Scripts.hpp"
#if OS_WINDOWS
#define NOMINMAX
#include <windows.h>
#endif
#include "Diagnostics.hpp"

namespace CppProject
{
	void Printer::Line(QString text)
	{
		int ind = indent;
		while (ind--)
			text.insert(0, "   ");

		Diagnostics::LogInfo(text);
	}

	void Printer::Debug(QString text)
	{
		int ind = indent;
		while (ind--)
			text.insert(0, "   ");

		Diagnostics::LogDebug(text);

	}

	void Printer::Warning(QString text)
	{
		Diagnostics::LogWarning(text);
	}

	void Printer::Fatal(QString text)
	{
		Diagnostics::LogError(text);
	#if OS_WINDOWS
		// KURG: log the call stack as offsets into the exe; map them with a linker /MAP of the same build.
		void* frames[32];
		USHORT count = RtlCaptureStackBackTrace(0, 32, frames, nullptr);
		quintptr base = (quintptr)GetModuleHandleW(nullptr);
		QString stack = "[FATAL STACK]";
		for (USHORT i = 0; i < count; i++)
			stack += " 0x" + QString::number((quintptr)frames[i] - base, 16);
		Printer::Line(stack);
	#endif
		throw text;
	}

	RealType Random::Get(RealType max)
	{
		ThreadData& data = threadData[omp_get_thread_num()];
		return data.dist(data.gen) * max;
	}

	void Random::Set(IntType seed)
	{
		ThreadData& data = threadData[omp_get_thread_num()];
		data.seed = seed;
		data.gen = std::mt19937(data.seed);
	}

	uint16_t Random::GetSeed()
	{
		ThreadData& data = threadData[omp_get_thread_num()];
		return data.seed;
	}
}
