#include "Generated/Scripts.hpp"
#include <iostream>
#include <stdexcept>
#include <algorithm>
#include <cmath>

namespace CppProject
{
	int KeyframeSelfTest()
	{
		int checks = 0;
		auto require = [&](bool condition) {
			if (!condition) throw std::runtime_error("Native keyframe check failed");
			checks++;
		};
		app application;
		application.history_redo = false;
		application.timeline_length = 0;
		global::history_data = null_;
		struct Track : Object {
			Track() : Object("keyframe-test", 99999989) { InitMembers(); }
			void InitMembers() override {}
		} track;
		track.GetIntRef(M_keyframe_list) = ds_list_create();
		track.GetIntRef(M_keyframe_current) = null_;
		track.GetIntRef(M_keyframe_next) = null_;
		// A track-local value must never decide whether an app action is Redo.
		track.GetRealRef(M_history_redo) = true;
		ArrType values;
		for (int i = 0; i < e_value_amount; i++) values.Append(0);
		values[e_value_SOUND_OBJ] = null_;
		values[e_value_TRANSITION] = StringType("instant");
		values[e_value_POS_X] = 42;
		track.GetVarRef(M_value) = values;
		try {
			for (const char* kind : {"linear", "instant", "bezier", "smooth", "spline"}) {
				application.setting_default_keyframe_type = StringType(kind);
				IntType id = tl_keyframe_add(ScopeAny(track.id), 20 - checks);
				auto* key = ObjType(obj_keyframe, id);
				require(key->value.Value(e_value_TRANSITION) == StringType(kind));
				require(key->value.Value(e_value_POS_X) == 42);
			}
			application.setting_default_keyframe_type = StringType("instant");
			IntType inherited = tl_keyframe_add(ScopeAny(track.id), 30);
			require(ObjType(obj_keyframe, inherited)->value.Value(e_value_TRANSITION) == StringType("linear"));
			obj_history history;
			history.save_default_keyframe_type = StringType("spline");
			global::history_data = history.id;
			application.history_redo = true;
			track.GetRealRef(M_history_redo) = false;
			application.setting_default_keyframe_type = StringType("linear");
			IntType redo = tl_keyframe_add(ScopeAny(track.id), 0);
			require(ObjType(obj_keyframe, redo)->value.Value(e_value_TRANSITION) == StringType("spline"));
			application.history_redo = false;
			global::history_data = null_;
			while (ds_list_size(track.GetIntRef(M_keyframe_list)))
				delete ObjType(obj_keyframe, DsList(track.GetIntRef(M_keyframe_list)).Value(0));
			ds_list_destroy(track.GetIntRef(M_keyframe_list));

			// KURG parent switch: converting a pose into a new parent's space must keep the world pose exactly.
			struct Pose { double p[3], r[3], s[3]; };
			const Pose objects[] = {
				{{3, -2, 7}, {10, 20, 30}, {1, 1, 1}},
				{{-12.5, 4, 0.25}, {-75, 140, 5}, {2, 0.5, 1.5}},
				{{0, 0, 16}, {0, 89.5, 0}, {1, 1, 1}},
				{{1, 2, 3}, {179, -60, 270}, {0.75, 0.75, 3}}};
			const Pose parents[] = {
				{{0, 0, 0}, {0, 0, 0}, {1, 1, 1}},
				{{40, -8, 12}, {0, 0, 90}, {1, 1, 1}},
				{{-5, 30, 2}, {35, -20, 110}, {2, 2, 2}},
				{{9, 9, -9}, {-150, 45, -30}, {0.5, 0.5, 0.5}}};
			auto build = [](const Pose& q) {
				return matrix_create(VecType(q.p[0], q.p[1], q.p[2]), VecType(q.r[0], q.r[1], q.r[2]), VecType(q.s[0], q.s[1], q.s[2]));
			};
			for (const Pose& obj : objects)
				for (const Pose& oldp : parents)
					for (const Pose& newp : parents) {
						MatrixType world = matrix_multiply(build(obj), build(oldp));
						ArrType local = tl_parent_switch_local(world, build(newp));
						require(local.Size() == 9);
						MatrixType again = matrix_multiply(matrix_create(
							VecType(VarGetReal(local.Value(0)), VarGetReal(local.Value(1)), VarGetReal(local.Value(2))),
							VecType(VarGetReal(local.Value(3)), VarGetReal(local.Value(4)), VarGetReal(local.Value(5))),
							VecType(VarGetReal(local.Value(6)), VarGetReal(local.Value(7)), VarGetReal(local.Value(8)))), build(newp));
						// Uniform scale converts exactly. Non-uniform scale is applied along the parent's axes in this engine,
						// so under a rotated parent it would need shear; there only the position must stay exact.
						const bool uniform = (obj.s[0] == obj.s[1] && obj.s[1] == obj.s[2]);
						double worst = 0;
						for (int i = 0; i < 16; i++)
							if (uniform || i >= 12)
								worst = std::max(worst, std::abs((double)again.matrix.m[i] - (double)world.matrix.m[i]));
						if (!(worst < 1e-4)) {
							std::cerr << "parent switch pose mismatch " << worst << " obj " << (&obj - objects) << " old " << (&oldp - parents) << " new " << (&newp - parents) << " local";
							for (int i = 0; i < 9; i++) std::cerr << " " << VarGetReal(local.Value(i));
							std::cerr << std::endl << " world"; for (int i = 0; i < 16; i++) std::cerr << " " << world.matrix.m[i];
							std::cerr << std::endl << " again"; for (int i = 0; i < 16; i++) std::cerr << " " << again.matrix.m[i];
							std::cerr << std::endl;
						}
						require(worst < 1e-4);
					}

			// KURG follow-through: the swing rotation turns a segment onto the simulated tip around its pivot,
			// composes after the part's world matrix, and local rotations survive the scale-free Euler round trip.
			const double swings[][9] = {
				{0, 0, 0, 0, 0, -8, 3, 0, -7},
				{12, -4, 30, 1, 2, -9, -2, 1, -9},
				{-5, 5, 5, 0, 6, 0, 0, 5.9, -1},
				{2, 2, 2, 4, 0, 0, -4, 0.01, 0}};
			for (const auto& q : swings) {
				VecType c(q[0], q[1], q[2]), from(q[3], q[4], q[5]), to(q[6], q[7], q[8]);
				MatrixType swing = followthrough_rotate_about(c, from, to);
				require((point3D_mul_matrix(c, swing) - c).GetLength() < 1e-5);
				VecType expected = c + vec3_normalize(to) * from.GetLength();
				require((point3D_mul_matrix(c + from, swing) - expected).GetLength() < 1e-4);
				MatrixType part = matrix_create(VecType(7, -3, 11), VecType(25, -40, 130), VecType(1, 1, 1));
				MatrixType both = matrix_multiply(part, swing);
				VecType probe(1.5, -2, 4);
				require((point3D_mul_matrix(probe, both) - point3D_mul_matrix(point3D_mul_matrix(probe, part), swing)).GetLength() < 1e-4);
			}
			const double rots[][6] = {{10, 20, 30, 1, 1, 1}, {-75, 140, 5, 2, 0.5, 1.5}, {0, 89.5, 0, 1, 1, 1}, {179, -60, 270, 0.75, 0.75, 3}, {370, 15, -400, 1, 2, 1}};
			for (const auto& q : rots) {
				MatrixType local = matrix_create(VecType(3, 4, 5), VecType(q[0], q[1], q[2]), VecType(q[3], q[4], q[5]));
				ArrType euler = view_transform_rotation_near(followthrough_unscaled(local), ArrType::From({q[0], q[1], q[2]}));
				MatrixType a = matrix_create(VecType(0, 0, 0), VecType(VarGetReal(euler.Value(0)), VarGetReal(euler.Value(1)), VarGetReal(euler.Value(2))), VecType(1, 1, 1));
				MatrixType b = matrix_create(VecType(0, 0, 0), VecType(q[0], q[1], q[2]), VecType(1, 1, 1));
				double worst = 0;
				for (int i = 0; i < 16; i++) worst = std::max(worst, std::abs((double)a.matrix.m[i] - (double)b.matrix.m[i]));
				require(worst < 1e-5);
				for (int k = 0; k < 3; k++) require(std::abs(VarGetReal(euler.Value(k)) - q[k]) < 1e-3);
			}

			// KURG: a NaN written by an older version must not make the project unreadable, and must never be saved.
			IntType repaired = json_decode("{ \"focus\": [ nan, -nan(ind), 16.5 ], \"zoom\": -inf, \"name\": \"a: nan, \\\" inf\" }");
			require(repaired >= 0);
			IntType focus = VarGetInt(ds_map_find_value(repaired, "focus"));
			require(ds_list_size(focus) == 3);
			require(VarGetReal(DsList(focus).Value(0)) == 0 && VarGetReal(DsList(focus).Value(1)) == 0 && VarGetReal(DsList(focus).Value(2)) == 16.5);
			require(VarGetReal(ds_map_find_value(repaired, "zoom")) == 0);
			require(ds_map_find_value(repaired, "name") == StringType("a: nan, \" inf"));
			require(json_decode("{ \"focus\": [ nan, 1") < 0); // really damaged files still fail
			global::buffer_current = buffer_create(8, buffer_grow, 1);
			for (RealType bad : { (RealType)std::nan(""), -(RealType)std::nan(""), (RealType)INFINITY, -(RealType)INFINITY })
				json_save_value(bad);
			json_save_value(-12.25);
			json_save_value((IntType)7);
			std::string saved;
			for (IntType i = 0, n = buffer_tell(global::buffer_current); i < n; i++)
				saved += (char)VarGetInt(buffer_peek(global::buffer_current, i, buffer_u8));
			if (saved != "0000-12.257") std::cerr << "saved numbers: " << saved << std::endl;
			require(saved == "0000-12.257");
			buffer_delete(global::buffer_current);

			// KURG: an invalid viewport camera must recover in one update.
			application.window_busy = StringType("");
			global::tl_edit = null_;
			global::delta = 1.0;
			for (int broken = 0; broken < 3; broken++) {
				camera_work_reset(ScopeAny(application.id));
				application.cam_work_jump = false;
				if (broken == 0) application.cam_work_zoom = std::nan("");
				if (broken == 1) application.cam_work_zoom_goal = INFINITY;
				if (broken == 2) application.cam_work_focus = point3D(std::nan(""), 0.0, 0.0);
				app_update_work_camera(ScopeAny(application.id));
				require(std::isfinite((double)VarGetReal(application.cam_work_zoom)) && std::isfinite((double)VarGetReal(application.cam_work_angle_xy)));
				VecType from(application.cam_work_from), focus(application.cam_work_focus);
				require(std::isfinite((double)from.GetLength()) && std::isfinite((double)focus.GetLength()));
			}
		} catch (const QString& error) {
			std::cerr << error.toStdString() << std::endl;
			return 1;
		} catch (const std::exception& error) {
			std::cerr << error.what() << " after " << checks << " checks" << std::endl;
			return 1;
		}
		std::cout << checks << " native keyframe creation checks passed." << std::endl;
		return 0;
	}
}
