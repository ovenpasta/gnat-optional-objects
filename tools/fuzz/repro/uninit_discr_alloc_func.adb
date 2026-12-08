--  Review 7 observation (tools/review7/c/repro/c_uninit_discr.adb), copied
--  here with its control. M := Make (I) on an optional target is expanded
--  into "(_p => new Stmt'(Make (I)))" (optional_objects.adb,
--  Resolve_Optional_Conversion); the allocator is then expanded by stock
--  code exactly as for an access type (P := new Stmt with No_Initialization;
--  R : constant Kind := P.all.K; subtype S is Stmt (R); P.all := Make (I)),
--  which reads the uninitialised discriminant in the size function.
--
--  Commands: gnatmake -q -f -gnatX0 -g -O0 uninit_discr_alloc_func.adb
--            valgrind -q --track-origins=yes ./uninit_discr_alloc_func
--  Actual:   AC 8
--            ==N== Conditional jump or move depends on uninitialised value(s)
--            ==N==    at ...: <_GLOBAL__SZ5__ada_uninit_discr_alloc_func> (line of Make)
--            ==N==  Uninitialised value was created by a heap allocation
--  Expected: AC 8, no valgrind error (also with -gnatp; output is correct).
--  Not caused by optional objects: stock GNAT 16.1 does the same with an
--  access type (stock_uninit_discr_alloc_func_pristine_also.adb).
with Ada.Text_IO; use Ada.Text_IO;
procedure Uninit_Discr_Alloc_Func is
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
   M : null or Stmt;
   N : null or Stmt;
begin
   for I in 1 .. 3 loop
      M := Make (I);
      N := M;
      M := Make (4 - I);
   end loop;
   Put_Line (M.K'Image & N.K'Image & N.Z'Image);
end Uninit_Discr_Alloc_Func;
