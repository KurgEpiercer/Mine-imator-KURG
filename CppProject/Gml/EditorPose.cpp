#include "Generated/Scripts.hpp"
#include <vector>
#include <iostream>
#include <stdexcept>

namespace CppProject
{
	struct PoseTransaction
	{
		struct Saved { Object* object; Object::State state; };
		std::vector<Saved> saved;
		// Matrix updates mark views and the world as changed; a sample must not cause a redraw.
		struct SavedView { IntType id; BoolType update, gizmos; };
		std::vector<SavedView> views;
		IntType worldId = global::render_world_id;
		PoseTransaction()
		{
			for (const auto id : Object::GetAll(ID_obj_view))
				views.push_back({id, ObjType(obj_view, id)->update, ObjType(obj_view, id)->update_gizmos});
		}
		void Save(Object* object) { saved.push_back({object, object->CaptureState()}); }
		~PoseTransaction()
		{
			for (auto& entry : saved)
				entry.object->RestoreState(entry.state);
			for (auto& view : views)
			{
				ObjType(obj_view, view.id)->update = view.update;
				ObjType(obj_view, view.id)->update_gizmos = view.gizmos;
			}
			global::render_world_id = worldId;
		}
	};

	static ArrType EvaluatePose(RealType frame, IntType root, const QVector<IntType>& timelines)
	{
		ArrType result;
		auto scene = global::_app;
		if (!scene || (root != scene->id && !ObjTypeOpt(obj_timeline, root)))
			return result;
		scene->editor_pose_sampling = true;
		scene->timeline_marker = frame;
		scene->project_ik_part_array = null_;
		scene->project_inherit_pose_array = ArrType();
		for (const auto id : timelines)
		{
			auto tl = ObjType(obj_timeline, id);
			tl->update_matrix = true; // Also makes the keyframe value cache evaluate every channel
			tl_update_values(ScopeAny(tl->id), true);
		}
		tl_update_matrix(ScopeAny(scene->id), false, true, false);
		// Existing path geometry remains read-only; apply its sampled offset and transform.
		for (const auto id : timelines)
			ObjType(obj_timeline, id)->update_matrix = true;
		tl_update_matrix(ScopeAny(scene->id), true, true, false);

		for (const auto id : timelines)
		{
			auto tl = ObjType(obj_timeline, id);
			auto ancestor = tl;
			bool included = (root == scene->id && tl->type == e_tl_type_MODEL_PART);
			while (ancestor)
			{
				if (ancestor->id == root) { included = true; break; }
				ancestor = ObjTypeOpt(obj_timeline, (IntType)ancestor->parent);
			}
			if (!included || tl->hide || (root != scene->id && !tl->render_visible) || !VarGetBool(tl->value_inherit[e_value_VISIBLE]))
				continue;
			ArrType pose;
			pose.Append(id);
			pose.Append(tl->matrix_render);
			pose.Append(VecType(VarGetReal(tl->value_inherit[e_value_BEND_ANGLE_X]),
				VarGetReal(tl->value_inherit[e_value_BEND_ANGLE_Y]), VarGetReal(tl->value_inherit[e_value_BEND_ANGLE_Z])));
			pose.Append(tl->value.Value(e_value_SMEAR_ACTIVE));
			result.Append(pose);
		}
		return result;
	}

	ArrType editor_pose_capture(RealType frame, IntType root)
	{
		auto scene = global::_app;
		if (!scene || (root != scene->id && !ObjTypeOpt(obj_timeline, root))) return ArrType();
		const auto timelines = Object::GetAll(ID_obj_timeline);
		PoseTransaction transaction;
		transaction.saved.reserve(timelines.size()+1);
		transaction.Save(scene);
		for (const auto id : timelines) transaction.Save(ObjType(obj_timeline,id));
		return EvaluatePose(frame,root,timelines);
	}

	ArrType editor_pose_capture_batch(ArrType frames, IntType root)
	{
		ArrType result;
		auto scene = global::_app;
		if (!frames.Size() || !scene || (root != scene->id && !ObjTypeOpt(obj_timeline,root))) return result;
		const auto timelines = Object::GetAll(ID_obj_timeline);
		PoseTransaction transaction;
		transaction.saved.reserve(timelines.size()+1);
		transaction.Save(scene);
		for (const auto id : timelines) transaction.Save(ObjType(obj_timeline,id));
		// Every evaluation resets keyed values and matrices; all samples share one rollback snapshot.
		for (IntType i=0;i<frames.Size();i++) result.Append(EvaluatePose(VarGetReal(frames.Value(i)),root,timelines));
		return result;
	}

	// Runs before application startup; no project, settings or graphics resources are opened.
	int EditorPoseSelfTest()
	{
		std::cerr << "Starting native editor pose rollback checks." << std::endl;
		struct TestObject : Object
		{
			RealType real = 1.25;
			IntType integer = 7;
			BoolType boolean = true;
			StringType string = "pose";
			VecType vector = VecType(1, 2, 3);
			MatrixType matrix = matrix_build(0, 0, 0, 0, 0, 0, 1, 1, 1);
			ArrType array = ArrType::From({ArrType::From({1, 2}), 3});
			VarType variant = ArrType::From({4, 5});
			TestObject() : Object("pose-test", 99999988) { InitMembers(); }
			void InitMembers() override
			{
				// Reproduce the generated app/timeline metadata for inherited Asset::id.
				memberMap[subAssetId][M_id] = {VARIANT_t, reinterpret_cast<char*>(&id) - reinterpret_cast<char*>(this)};
				#define POSE_TEST_MEMBER(id, field, kind) memberMap[subAssetId][id] = {kind, reinterpret_cast<char*>(&field) - reinterpret_cast<char*>(this)}
				POSE_TEST_MEMBER(1, real, REAL_t);
				POSE_TEST_MEMBER(2, integer, INTEGER_t);
				POSE_TEST_MEMBER(3, boolean, BOOLEAN_t);
				POSE_TEST_MEMBER(4, string, STRING_t);
				POSE_TEST_MEMBER(5, vector, VECTOR_t);
				POSE_TEST_MEMBER(6, matrix, MATRIX_t);
				POSE_TEST_MEMBER(7, array, ARRAY_t);
				POSE_TEST_MEMBER(8, variant, VARIANT_t);
				#undef POSE_TEST_MEMBER
			}
		} object;
		int checks = 0;
		std::function<bool(const VarType&, const VarType&)> equal = [&](const VarType& a, const VarType& b) {
			if (a.GetType() != b.GetType()) return false;
			if (a.IsContainer()) {
				const ArrType aa = a.ToArr(), bb = b.ToArr();
				if (aa.Size() != bb.Size()) return false;
				for (IntType i = 0; i < aa.Size(); i++)
					if (!equal(aa.Value(i), bb.Value(i))) return false;
				return true;
			}
			if (a.IsUndefined()) return true;
			return a == b;
		};
		auto require = [&](bool condition) {
			if (!condition) {
				std::cerr << "FAILED native rollback check " << checks + 1 << std::endl;
				throw std::runtime_error("Editor pose snapshot self-test failed");
			}
			checks++;
		};
		object.GetVarRef(100) = ArrType::From({ArrType::From({9, 10})});
		const IntType originalId = object.id;
		const auto before = object.CaptureState();
		require(!before.members.contains(M_id));
		try
		{
			PoseTransaction transaction;
			transaction.Save(&object);
			object.real = 9;
			object.integer = 42;
			object.boolean = false;
			object.string = "changed";
			object.vector[0] = 999;
			object.matrix[0] = 999;
			object.array[0][0] = 999;
			object.variant[0] = 999;
			object.GetVarRef(100)[0][0] = 999;
			object.GetVarRef(101) = 123;
			throw std::runtime_error("intentional rollback");
		}
		catch (const std::runtime_error&) {}
		const auto after = object.CaptureState();
		for (auto it = before.members.cbegin(); it != before.members.cend(); ++it)
		{
			if (!equal(after.members.value(it.key()), it.value()))
				std::cerr << "Mismatched member " << it.key() << std::endl;
			require(equal(after.members.value(it.key()), it.value()));
		}
		for (auto it = before.dynamicMembers.cbegin(); it != before.dynamicMembers.cend(); ++it)
			require(equal(after.dynamicMembers.value(it.key()), it.value()));
		require(after.dynamicMembers.size() == 1);
		require(VarGetInt(object.array[0][0]) == 1);
		require(VarGetInt(object.GetVarRef(100)[0][0]) == 9);
		require(object.id == originalId && ObjOpt(originalId) == &object);
		std::cout << checks << " native editor pose rollback checks passed." << std::endl;
		return 0;
	}
}
