#include "Object.hpp"
#include "Generated/Scripts.hpp"

#define GetRefError(expected, actual) \
	FATAL("Unexpected variable type (expected " + TypeName(expected) + ", actual: " + TypeName(actual) + ")");

namespace CppProject
{
	// Materialize references and recursively copy nested arrays for temporary pose evaluation.
	static VarType CopyStateValue(const VarType& source)
	{
		VarType value;
		value.SetVar(source, true);
		if (value.IsArray())
		{
			ArrType copy;
			for (IntType i = 0; i < value.Arr().Size(); i++)
				copy.Append(CopyStateValue(value.Arr().Value(i)));
			return copy;
		}
		return value;
	}

	Object::State Object::CaptureState() const
	{
		State state;
		const QVector<Member> members = memberMap.value(subAssetId).members;
		for (IntType memberId = 0; memberId < members.size(); memberId++)
		{
			const Member& mem = members.at(memberId);
			const char* ptr = reinterpret_cast<const char*>(this) + mem.memoryOffset;
			// Generated metadata calls inherited id a Variant, but Asset stores it as IntType.
			if (ptr == reinterpret_cast<const char*>(&id) ||
				ptr == reinterpret_cast<const char*>(&assetId) || ptr == reinterpret_cast<const char*>(&subAssetId))
				continue;
			VarType value;
			switch (mem.type)
			{
				case REAL_t: value = *reinterpret_cast<const RealType*>(ptr); break;
				case INTEGER_t: value = *reinterpret_cast<const IntType*>(ptr); break;
				case BOOLEAN_t: value = *reinterpret_cast<const BoolType*>(ptr); break;
				case STRING_t: value = *reinterpret_cast<const StringType*>(ptr); break;
				case VECTOR_t: value = *reinterpret_cast<const VecType*>(ptr); break;
				case MATRIX_t: value = *reinterpret_cast<const MatrixType*>(ptr); break;
				case ARRAY_t: value = *reinterpret_cast<const ArrType*>(ptr); break;
				case VARIANT_t: value.SetVar(*reinterpret_cast<const VarType*>(ptr), true); break;
				default: continue;
			}
			state.members.insert(memberId, CopyStateValue(value));
		}
		for (auto it = dynamicMemberMap.cbegin(); it != dynamicMemberMap.cend(); ++it)
			state.dynamicMembers.insert(it.key(), CopyStateValue(it.value()));
		return state;
	}

	void Object::RestoreState(const State& state)
	{
		const auto members = memberMap.value(subAssetId);
		for (auto it = state.members.cbegin(); it != state.members.cend(); ++it)
		{
			const Member mem = members.value(it.key());
			char* ptr = reinterpret_cast<char*>(this) + mem.memoryOffset;
			VarType value = it.value();
			switch (mem.type)
			{
				case REAL_t: *reinterpret_cast<RealType*>(ptr) = value.Real(); break;
				case INTEGER_t: *reinterpret_cast<IntType*>(ptr) = value.Int(); break;
				case BOOLEAN_t: *reinterpret_cast<BoolType*>(ptr) = value.Bool(); break;
				case STRING_t: *reinterpret_cast<StringType*>(ptr) = value.Str(); break;
				case VECTOR_t: *reinterpret_cast<VecType*>(ptr) = value.Vec(); break;
				case MATRIX_t: *reinterpret_cast<MatrixType*>(ptr) = value.Mat(); break;
				case ARRAY_t: *reinterpret_cast<ArrType*>(ptr) = value.Arr(); break;
				case VARIANT_t: *reinterpret_cast<VarType*>(ptr) = value; break;
				default: break;
			}
		}
		dynamicMemberMap = state.dynamicMembers;
	}

	QHash<IntType, QVector<IntType>> Object::objectIdsMap;
	QHash<IntType, Object::MemberTable> Object::memberMap;

	BoolType Object::IsIndexed(IntType subAssetId)
	{
		return global::objects_indexed_array.Find(subAssetId) >= 0;
	}

	Object::Object(QString name, IntType subAssetId) :
		Asset(ID_Object, subAssetId, name)
	{
		if (IsIndexed(subAssetId))
			objectIdsMap[subAssetId].append(id);
	};

	Object::~Object()
	{
		if (IsIndexed(subAssetId))
			objectIdsMap[subAssetId].removeOne(id);
	}

	void* Object::GetRefSlow(IntType memberId, Type enumType)
	{
		if (!memMap)
			memMap = &memberMap[subAssetId];

		// Struct member of another type
		const Member mem = memMap->value(memberId);
		if (mem.type != UNDEFINED_t)
		{
			if (mem.type != enumType)
				GetRefError(enumType, mem.type);

			return reinterpret_cast<char*>(this) + mem.memoryOffset;
		}

		// Create/get member from dynamic map
		VarType& dynMem = dynamicMemberMap[memberId];
		Type dynType = dynMem.GetType();
		if (dynType != UNDEFINED_t && dynType != enumType && enumType != VARIANT_t)
			GetRefError(enumType, dynType);

		switch (enumType)
		{
			case REAL_t: return &dynMem.Real();
			case INTEGER_t: return &dynMem.Int();
			case BOOLEAN_t: return &dynMem.Bool();
			case STRING_t: return &dynMem.Str();
			case VECTOR_t: return &dynMem.Vec();
			case MATRIX_t: return &dynMem.Mat();
			case ARRAY_t: return &dynMem.Arr();
			default: return &dynMem.Var();
		}
	}

	function<VarType(VarArgs)>& Object::GetInstanceFunc(IntType funcId)
	{
		if (!instanceFuncMap.contains(funcId))
			FATAL("Call to unknown function " + NumStr(funcId));

		return instanceFuncMap[funcId];
	}
}
