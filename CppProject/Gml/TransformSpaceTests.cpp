#include "Generated/Scripts.hpp"
#include <cmath>
#include <iostream>
#include <stdexcept>

namespace CppProject
{
	// Runs generated transform math against native matrices without opening a project or graphics.
	int TransformSpaceSelfTest()
	{
		std::cerr << "Starting native transform space checks." << std::endl;
		int checks = 0;
		auto require = [&](bool condition) {
			if (!condition) {
				std::cerr << "FAILED native transform space check " << checks + 1 << std::endl;
				throw std::runtime_error("Native transform space self-test failed");
			}
			checks++;
		};
		auto rotation = [](VecType r) { return matrix_create(VecType(0, 0, 0), r, VecType(1, 1, 1)); };
		auto equal = [](MatrixType a, MatrixType b) {
			for (int i = 0; i < 16; i++) if (std::abs(a.Real(i) - b.Real(i)) > 0.000001) return false;
			return true;
		};
		const VecType cases[] = { {0,0,0}, {30,70,15}, {90,35,75}, {-90,40,-65},
			{89.99999,12,55}, {170,-270,890}, {450,720,-450}, {91,20,30}, {181,-10,30} };
		for (const auto& r : cases)
		{
			ArrType result = view_transform_rotation_near(rotation(r), r);
			if (!equal(rotation(VecType(result)), rotation(r))) {
				VecType actual(result);
				std::cerr.precision(16);
				std::cerr << "Input " << r.x << ", " << r.y << ", " << r.z << "; result " << actual.x << ", " << actual.y << ", " << actual.z << std::endl;
			}
			require(equal(rotation(VecType(result)), rotation(r)));
		}
		MatrixType identity = rotation(VecType(0, 0, 0));
		for (const auto& r : cases)
		{
			MatrixType parent = rotation(VecType(20, 80, -35));
			MatrixType world = matrix_multiply(rotation(r), parent);
			for (int axis = 0; axis < 3; axis++)
			{
				VecType delta(0, 0, 0); delta.Real(axis) = 15;
				ArrType global = view_transform_rotation_matrix(r, world, identity, axis, 15, r);
				require(equal(matrix_multiply(rotation(VecType(global)), parent), matrix_multiply(world, rotation(delta))));
				ArrType local = view_transform_rotation_matrix(r, world, world, axis, 15, r);
				require(equal(matrix_multiply(rotation(VecType(local)), parent), matrix_multiply(rotation(delta), world)));
			}
		}
		MatrixType sheared = matrix_multiply(matrix_build(0, 0, 0, 35, 45, 15, 2, 3, 4), rotation(VecType(20, 35, 0)));
		ArrType basis = view_transform_basis(sheared);
		VecType rows[3];
		for (int i = 0; i < 3; i++) rows[i] = VecType(basis.Value(i*4).Real(), basis.Value(i*4+1).Real(), basis.Value(i*4+2).Real());
		for (int i = 0; i < 3; i++)
		{
			require(std::abs(rows[i].GetLength() - 1) < 0.000001);
			for (int j = i + 1; j < 3; j++) require(std::abs(VecType::DotProduct(rows[i], rows[j])) < 0.000001);
		}
		require(equal(MatrixType(view_transform_basis(matrix_build(0,0,0,0,0,0,0,0,0))), identity));
		for (const auto& r : cases)
		{
			MatrixType world = rotation(r);
			VecType origin(10, 20, 30);
			VecType endpoint = point3D_add(origin, vec3_mul_matrix(VecType(0, 0, -12), world));
			ArrType offset = rigid_target_offset(world, origin, endpoint);
			MatrixType aim = rotation(point_direction_3d(origin, endpoint));
			MatrixType aimed = matrix_multiply(rotation(VecType(offset)), aim);
			require(equal(aimed, world));
			// Exercise the same blend helper used by the Look At constraint.
			require(equal(rotation(VecType(look_at_rotation_blend(world, aimed, 1))), world));
			require(equal(rotation(VecType(look_at_rotation_blend(world, aimed, 0))), world));
		}
		MatrixType turn(rigid_chain_turn(VecType(0,0,0),ArrType::From({VecType(1,0,0)}),ArrType::From({VecType(0,1,0)}),ArrType::From({1}),3.141592653589793));
		require((point3D_mul_matrix(VecType(1,0,0),turn)-VecType(0,1,0)).GetLength()<0.000001);
		require(matrix_position(turn).GetLength()<0.000001);
		MatrixType opposite(rigid_chain_turn(VecType(0,0,0),ArrType::From({VecType(1,0,0)}),ArrType::From({VecType(-1,0,0)}),ArrType::From({1}),3.141592653589793));
		require((point3D_mul_matrix(VecType(1,0,0),opposite)-VecType(-1,0,0)).GetLength()<0.000001);
		MatrixType child=matrix_build(0,0,10,0,0,0,1,1,1);
		ArrType chain=ArrType::From({identity,child});
		ArrType result=rigid_chain_solve(chain,ArrType::From({-1,0}),ArrType::From({true,true}),ArrType::From({1}),
			ArrType::From({VecType(0,0,10)}),ArrType::From({VecType(10,0,10)}),ArrType::From({1}));
		require((point3D_mul_matrix(VecType(0,0,10),MatrixType(result.Value(1).ToArr()))-VecType(10,0,10)).GetLength()<0.002);
		require(matrix_position(MatrixType(result.Value(0).ToArr())).GetLength()<0.000001);
		require(std::abs((matrix_position(MatrixType(result.Value(1).ToArr()))-matrix_position(MatrixType(result.Value(0).ToArr()))).GetLength()-10)<0.000001);
		require(equal(MatrixType(chain.Value(1).ToArr()),child));
		for (int scenario=0;scenario<2;scenario++)
		{
			MatrixType external=scenario?matrix_build(3,5,2,20,35,10,2,2,2):identity;
			const int parents[]={-1,0,1,1,0,0};
			VecType rests[]={VecType(0,0,0),VecType(0,0,12),VecType(5,0,6),VecType(-5,0,6),VecType(2,0,12),VecType(-2,0,12)};
			ArrType worlds;
			for(int i=0;i<6;i++)worlds.Append(matrix_multiply(matrix_create(rests[i],VecType(0,0,0),VecType(1,1,1)),i?MatrixType(worlds.Value(parents[i]).ToArr()):external));
			VecType handGoal=point3D_mul_matrix(VecType(5,14,12),external);
			VecType foot1=point3D_mul_matrix(VecType(2,0,0),external),foot2=point3D_mul_matrix(VecType(-2,0,0),external);
			MatrixType arm(worlds.Value(2).ToArr());
			VecType pivot=matrix_position(arm),initialEnd=point3D_mul_matrix(VecType(0,0,-12),arm);
			ArrType calibration=rigid_target_offset(arm,pivot,initialEnd);
			MatrixType aim=matrix_multiply(rotation(VecType(calibration)),rotation(point_direction_3d(pivot,handGoal)));
			MatrixType aimed=matrix_multiply(matrix_build(0,0,0,0,0,0,scenario?2:1,scenario?2:1,scenario?2:1),aim);
			aimed.Real(12)=pivot.x;aimed.Real(13)=pivot.y;aimed.Real(14)=pivot.z;worlds[2]=aimed;
			ArrType solved=rigid_chain_solve(worlds,ArrType::From({-1,0,1,1,0,0}),ArrType::From({true,true,true,false,true,true}),
				ArrType::From({2,4,5}),ArrType::From({VecType(0,0,-12),VecType(0,0,-12),VecType(0,0,-12)}),
				ArrType::From({handGoal,foot1,foot2}),ArrType::From({1,64,64}));
			require((matrix_position(MatrixType(solved.Value(0).ToArr()))-matrix_position(external)).GetLength()<0.000001);
			require(!equal(MatrixType(solved.Value(1).ToArr()),MatrixType(worlds.Value(1).ToArr())));
			require((point3D_mul_matrix(VecType(0,0,-12),MatrixType(solved.Value(2).ToArr()))-handGoal).GetLength()<0.08*(scenario?2:1));
			require((point3D_mul_matrix(VecType(0,0,-12),MatrixType(solved.Value(4).ToArr()))-foot1).GetLength()<0.03*(scenario?2:1));
			require((point3D_mul_matrix(VecType(0,0,-12),MatrixType(solved.Value(5).ToArr()))-foot2).GetLength()<0.03*(scenario?2:1));
			for(int i=0;i<6;i++)
			{
				MatrixType previousParent=i?MatrixType(worlds.Value(parents[i]).ToArr()):external;
				MatrixType newParent=i?MatrixType(solved.Value(parents[i]).ToArr()):external;
				MatrixType parentFrame=matrix_multiply(matrix_create(rests[i],VecType(0,0,0),VecType(1,1,1)),previousParent);
				ArrType local=rigid_chain_local(MatrixType(solved.Value(i).ToArr()),parentFrame,previousParent,newParent,VecType(0,0,0));
				MatrixType rebuilt=matrix_multiply(matrix_create(VecType(0,0,0),VecType(local),VecType(1,1,1)),matrix_multiply(matrix_create(rests[i],VecType(0,0,0),VecType(1,1,1)),newParent));
				require(equal(rebuilt,MatrixType(solved.Value(i).ToArr())));
			}
		}
		MatrixType degenerate(rigid_chain_turn(VecType(0,0,0),ArrType::From({VecType(0,0,0)}),ArrType::From({VecType(0,0,0)}),ArrType::From({1}),0.2));
		require(equal(degenerate,identity));
		std::cout << checks << " native transform space checks passed." << std::endl;
		return 0;
	}
}
