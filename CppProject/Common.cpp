#include "Common.hpp"
#if OS_WINDOWS
#define NOMINMAX
#include <windows.h>
#endif

namespace CppProject
{
	void Printer::Line(QString text)
	{
	#if OS_WINDOWS
	#if RELEASE_MODE
		QString logFile = QCoreApplication::applicationDirPath() + "/Data/log.txt";
	#else
		QString logFile = QDir::currentPath() + "/log.txt";
	#endif
	#else
		QString logFile = QDir::homePath() + "/Mine-imator/log.txt";
	#endif
		QFile file(logFile);
		AddPerms(file);
		if (!file.open(QFile::Append))
			return;

		int ind = indent;
		while (ind--)
			text.insert(0, "   ");

		static QLocale localFormat;
		text.insert(0, QDateTime::currentDateTime().toString(localFormat.timeFormat(QLocale::LongFormat)) + " ");

		QTextStream stream(&file);
		stream << text << "\n";

	#if DEBUG_MODE
		std::cout << text.toStdString() << std::endl;
	#endif
	}

	void Printer::Warning(QString text)
	{
		Printer::Line("[WARNING] " + text);
	}

	void Printer::Fatal(QString text)
	{
		Printer::Line("[FATAL ERROR] " + text);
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