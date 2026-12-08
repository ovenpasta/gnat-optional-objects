--  Control (review 7 observation c_uninit_discr.adb, uninitialised
--  discriminant read on M := Make (I)): stock GNAT 16.1, no optional object,
--  no -gnatX0, an ordinary access type. For "new Stmt'(Make (I))" (mutable
--  discriminated record whose variants differ in size, function-call
--  operand) exp_ch4.adb (Expand_Allocator_Expression, Build_Explicit_
--  Assignment) generates "P := new Stmt" with No_Initialization and then
--  "P.all := Make (I)"; Analyze_Assignment (sem_ch5.adb, Set_Assignment_Type,
--  Build_Actual_Subtype_Of_Component for the dereferenced target) declares
--  "R : constant Kind := P.all.K; subtype S is Stmt (R);" before the
--  assignment, which reads the discriminant of the uninitialised block; the
--  size function of Stmt (R) branches on it.
--
--  Commands: gnatmake -q -f -g -O0 stock_uninit_discr_alloc_func_pristine_also.adb -cargs -Bgcc/pristine/
--            valgrind -q --track-origins=yes ./stock_uninit_discr_alloc_func_pristine_also
--  Actual:   AC 8
--            ==N== Conditional jump or move depends on uninitialised value(s)
--            ==N==    at ...: <_GLOBAL__SZ5__ada_stock_uninit_discr_alloc_func_pristine_also> (line of Make)
--            ==N==    by ...: (line of the allocator)
--            ==N==  Uninitialised value was created by a heap allocation (the allocator)
--  Expected: AC 8, no valgrind error. (Output is correct; the subtype is
--  not used for the copy, the block has the maximum size.)
--  The same with "M : null or Stmt; M := Make (I);" (uninit_discr_alloc_func.adb,
--  = tools/review7/c/repro/c_uninit_discr.adb). Pre-existing upstream behaviour.
with Ada.Text_IO; use Ada.Text_IO;
procedure Stock_Uninit_Discr_Alloc_Func_Pristine_Also is
   type Kind is (A, B, C);
   type Stmt (K : Kind := A) is record
      case K is
         when A => X : Integer;
         when B => Ch : Character;
         when C => Y, Z : Long_Long_Integer;
      end case;
   end record;
   function Make (I : Integer) return Stmt is
     (if I = 1 then Stmt'(A, I) elsif I = 2 then Stmt'(B, 'b') else Stmt'(C, 7, 8));
   type Stmt_Ptr is access Stmt;
   M : Stmt_Ptr;
   N : Stmt_Ptr;
begin
   for I in 1 .. 3 loop
      M := new Stmt'(Make (I));
      N := new Stmt'(M.all);
      M := new Stmt'(Make (4 - I));
   end loop;
   Put_Line (M.K'Image & N.K'Image & N.Z'Image);
end Stock_Uninit_Discr_Alloc_Func_Pristine_Also;
