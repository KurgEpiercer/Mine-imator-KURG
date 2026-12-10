#include "Generated/Scripts.hpp"
#include <cmath>
#include <iostream>
#include <stdexcept>

namespace CppProject
{
	int SmearSelfTest()
	{
		int checks = 0;
		auto require = [&](bool condition) {
			if (!condition) throw std::runtime_error("Native smear geometry check failed");
			checks++;
		};
		MatrixType current = matrix_build(0,0,0,0,0,0,1,1,1);
		MatrixType previous = matrix_build(0,-10,0,0,0,0,1,1,1);
		VecType lo(-2,-2,-12), hi(2,2,0);
		require(smear_vertices(ArrType::From({current,current}),lo,hi,1,.44).Size()==0);
		ArrType mesh=smear_vertices(ArrType::From({current,previous}),lo,hi,1,.44);
		require(mesh.Size()>=6 && mesh.Size()%6==0);
		bool faded=false, opaque=false;
		for(IntType i=0;i<mesh.Size();i++) {
			ArrType v=mesh.Value(i).ToArr();
			VecType p(v.Value(0).ToArr()),n(v.Value(1).ToArr());
			require(std::isfinite(p[0]) && std::isfinite(p[1]) && std::isfinite(p[2]));
			require(std::abs(n.GetLength()-1)<.000001);
			RealType alpha=VarGetReal(v.Value(2));
			require(alpha>=0 && alpha<=.44);
			faded|=alpha==0;opaque|=std::abs(alpha-.44)<.000001;
		}
		require(faded && opaque);
		MatrixType turned=matrix_build(0,0,0,0,0,90,1,1,1);
		require(smear_vertices(ArrType::From({current,turned}),lo,hi,1,.44).Size()>0);
		require(smear_vertices(ArrType::From({current,null_}),lo,hi,1,.44).Size()==0);
		require(smear_vertices(ArrType::From({current,turned}),VecType(0,0,0),VecType(0,0,0),1,.44).Size()==0);
		ArrType defaults=smear_defaults();
		require(!VarGetBool(defaults.Value(0)) && !smear_custom(defaults));
		defaults[4]=3;
		require(smear_custom(defaults));
		ArrType loaded=smear_validate(ArrType::From({1,1,-1,-10,99,0,2,16777216}));
		require(loaded.Value(2)==0 && loaded.Value(3)==0 && loaded.Value(4)==8);
		require(loaded.Value(5)==.1 && loaded.Value(6)==1 && loaded.Value(7)==16777215);
		ArrType arc;
		for(int angle : {0,30,60,90}) arc.Append(matrix_build(0,0,0,angle,0,0,1,1,1));
		IntType counts[3];
		for(int style=1;style<=3;style++) {
			ArrType stroke=smear_vertices(arc,lo,hi,1,.8,style);
			counts[style-1]=stroke.Size();
			require(stroke.Size()>0 && stroke.Size()%6==0);
			bool finite=true;
			for(IntType i=0;i<stroke.Size();i++) {
				ArrType v=stroke.Value(i).ToArr();VecType p(v.Value(0).ToArr()),n(v.Value(1).ToArr());
				finite &= std::isfinite(p[0]) && std::isfinite(p[1]) && std::isfinite(p[2]) && std::abs(n.GetLength()-1)<.000001;
			}
			require(finite);
			require(smear_vertices(ArrType::From({current,current}),lo,hi,1,.8,style).Size()==0);
		}
		require(counts[0]!=counts[1] && counts[1]!=counts[2] && counts[0]!=counts[2]);
		require(VarGetBool(tl_value_default(e_value_SMEAR_ACTIVE)));
		require(tl_value_is_bool(e_value_SMEAR_ACTIVE));
		require(!VarGetBool(tl_value_interpolate(Scope<obj_timeline>((obj_timeline*)nullptr),e_value_SMEAR_ACTIVE,.5,false,true,true)));
		// Exercise the real native batch evaluator and rollback without project or GPU resources.
		app scene;
		const auto members=Object::memberMap.value(scene.subAssetId);
		for(auto it=members.cbegin();it!=members.cend();++it) {
			char* address=reinterpret_cast<char*>(&scene)+it->memoryOffset;
			if(address==reinterpret_cast<char*>(&scene.id)||address==reinterpret_cast<char*>(&scene.assetId)||address==reinterpret_cast<char*>(&scene.subAssetId)) continue;
			if(it->type==REAL_t) *reinterpret_cast<RealType*>(address)=0;
			else if(it->type==INTEGER_t) *reinterpret_cast<IntType*>(address)=0;
			else if(it->type==BOOLEAN_t) *reinterpret_cast<BoolType*>(address)=false;
			else if(it->type==MATRIX_t) *reinterpret_cast<MatrixType*>(address)=current;
			else if(it->type==VECTOR_t) *reinterpret_cast<VecType*>(address)=VecType(0,0,0);
		}
		scene.project_timeline_list=ds_list_create();
		scene.timeline_marker=17;
		scene.setting_viewport_optimization=true;
		scene.editor_pose_sampling=false;
		scene.project_ik_part_array=ArrType::From({123});
		ArrType batch=editor_pose_capture_batch(ArrType::From({8,9}),scene.id);
		require(batch.Size()==2);
		require(batch.Value(0).ToArr().Size()==0 && batch.Value(1).ToArr().Size()==0);
		require(scene.timeline_marker==17);
		require(VarGetBool(scene.setting_viewport_optimization));
		require(!VarGetBool(scene.editor_pose_sampling));
		require(scene.project_ik_part_array.ToArr().Value(0)==123);
		require(scene.animation_layers_depth==0);
		ds_list_destroy(scene.project_timeline_list);
		std::cout<<checks<<" native smear geometry checks passed."<<std::endl;
		return 0;
	}
}
