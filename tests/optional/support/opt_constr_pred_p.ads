--  Subtypes and subprograms for opt_constr_pred.adb

package Opt_Constr_Pred_P is
   Calls : Natural := 0;

   function Not_Seven (X : null or Integer) return Boolean;
   --  Counts its calls. X /= 7

   subtype Opt_Int is null or Integer;
   subtype Op is Opt_Int with Dynamic_Predicate => Not_Seven (Op);

   type Rec is record
      Y : Op range 1 .. 9;
   end record;

   Glob : Op range 1 .. 9 := 2;

   function Is_Op (X : Opt_Int) return Boolean is (X in Op);

   generic
      Start : Integer;
   package Gen is
      subtype Loc is Opt_Int with Predicate => Loc /= Start;
      subtype Loc_5 is Loc range 1 .. 5;
      B : Op range 1 .. 9;
      D : Loc_5;
      function Is_Loc (X : Opt_Int) return Boolean is (X in Loc);
      procedure Set (V : Opt_Int; K : Positive);
   end Gen;
end Opt_Constr_Pred_P;
