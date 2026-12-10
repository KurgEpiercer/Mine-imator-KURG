#include "Object.hpp"

#define GetRefImpl(rawType, enumType, varTypeFunc) \
	if (!memMap) \
		memMap = &memberMap[subAssetId]; \
	const Member& mem = memMap->value(memberId); \
	if (mem.type != UNDEFINED_t) /* Get member from struct memory */ \
	{ \
		if (mem.type != enumType) \
			GetRefError(enumType, mem.type); \
		return *(rawType*)((long long)this + (long long)mem.memoryOffset); \
	} \
	else /* Create/get member from dynamic map */ \
	{ \
		VarType& dynMem = dynamicMemberMap[memberId]; \
		Type dynType = dynMem.GetType(); \
		if (dynType != UNDEFINED_t && dynType != enumType && enumType != VARIANT_t) \
			GetRefError(enumType, dynType); \
		return dynMem.varTypeFunc(); \
	}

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
		const auto members = memberMap.value(subAssetId);
		for (auto it = members.cbegin(); it != members.cend(); ++it)
		{
			const char* ptr = reinterpret_cast<const char*>(this) + it->memoryOffset;
			// Generated metadata calls inherited id a Variant, but Asset stores it as IntType.
			if (ptr == reinterpret_cast<const char*>(&id) ||
				ptr == reinterpret_cast<const char*>(&assetId) || ptr == reinterpret_cast<const char*>(&subAssetId))
				continue;
			VarType value;
			switch (it->type)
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
			state.members.insert(it.key(), CopyStateValue(value));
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
	QHash<IntType, QHash<IntType, Object::Member>> Object::memberMap;

	Object::Object(QString name, IntType subAssetId) :
		Asset(ID_Object, subAssetId, name)
	{
		objectIdsMap[subAssetId].insert(0, id);
	};

	Object::~Object()
	{
		objectIdsMap[subAssetId].removeOne(id);
	}

	RealType& Object::GetRealRef(IntType memberId)
	{
		GetRefImpl(RealType, REAL_t, Real);
	}

	IntType& Object::GetIntRef(IntType memberId)
	{
		GetRefImpl(IntType, INTEGER_t, Int);
	}

	BoolType& Object::GetBoolRef(IntType memberId)
	{
		GetRefImpl(BoolType, BOOLEAN_t, Bool);
	}

	StringType& Object::GetStrRef(IntType memberId)
	{
		GetRefImpl(StringType, STRING_t, Str);
	}

	VecType& Object::GetVecRef(IntType memberId)
	{
		GetRefImpl(VecType, VECTOR_t, Vec);
	}

	MatrixType& Object::GetMatRef(IntType memberId)
	{
		GetRefImpl(MatrixType, MATRIX_t, Mat);
	}

	ArrType& Object::GetArrRef(IntType memberId)
	{
		GetRefImpl(ArrType, ARRAY_t, Arr);
	}

	VarType& Object::GetVarRef(IntType memberId)
	{
		GetRefImpl(VarType, VARIANT_t, Var);
	}

	function<VarType(VarArgs)>& Object::GetInstanceFunc(IntType funcId)
	{
		if (!instanceFuncMap.contains(funcId))
			FATAL("Call to unknown function " + NumStr(funcId));

		return instanceFuncMap[funcId];
	}
}
