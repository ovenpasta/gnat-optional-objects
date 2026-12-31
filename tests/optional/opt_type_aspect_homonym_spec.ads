--  As opt_type_aspect_homonym.adb: no use of the types follows

package Opt_Type_Aspect_Homonym_Spec is
   type R is record T, B : Integer; end record;
   Obj : R := (3, 4);

   package N is
      type T is null or range 0 .. 100
        with Dynamic_Predicate => T > 3 and then Obj.T = 3;
   end N;

   package O is
      type V is range 0 .. 100 with Dynamic_Predicate => Obj.T = 3;
      subtype T is null or V;
      procedure Late (X : T) is null;
   end O;

   package Boxed is
      type V is record X : Integer; end record
        with Dynamic_Predicate => X > 3 and then Obj.B = 4;
      subtype B is null or V;
      procedure Late (X : B) is null;
   end Boxed;
end Opt_Type_Aspect_Homonym_Spec;

--  TEST: compile -gnatX0 -gnata
