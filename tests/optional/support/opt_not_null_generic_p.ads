--  Types and generic units for opt_not_null_generic.adb

package Opt_Not_Null_Generic_P is
   type Score is range -100 .. 100;
   subtype Opt_Score is null or Score;
   subtype Good is Score range 0 .. 100;
   subtype Opt_Good is null or Good;
   subtype Ten is Opt_Good range 1 .. 10;

   --  S and its scalar subtype declared outside of the generic unit

   generic
      Start : Integer;
   package Counter is
      type Vec is array (1 .. 2) of not null Opt_Good;
      type Rec is record
         A : not null Opt_Not_Null_Generic_P.Opt_Good := 1;
         B : Opt_Good range 1 .. 10;
         C : Opt_Not_Null_Generic_P.Opt_Good range 1 .. 10 := 2;
      end record;
      function Next (X : not null Opt_Good) return not null Opt_Good;
      function Keep (X : Opt_Good) return Opt_Good;
      Low  : not null Opt_Good := Score (Start);
      Last : Opt_Good range 0 .. 50;
   end Counter;

   --  S and its scalar type local to the generic unit

   generic
      Max : Integer;
   package Local is
      type Base is range 0 .. 100;
      subtype T is Base range 0 .. Base (Max);
      subtype Opt_T is null or T;
      subtype Req_T is not null Opt_T;
      type Vec is array (1 .. 2) of not null Opt_T;
      function Value (X : Opt_T; Default : not null Opt_T)
        return not null Opt_T;
      generic
      package Nested is
         N : not null Opt_T := 3;
         R : Req_T := 4;
      end Nested;
   end Local;

   --  S local to the generic unit, its scalar subtype declared outside

   generic
   package Mixed is
      subtype Integer is null or Standard.Integer;
      X : not null Integer := 5;
      Y : Integer range 1 .. 10;
      procedure Set (V : not null Integer);
   end Mixed;

   generic
      with function F (X : not null Opt_Good) return not null Opt_Good;
   function Twice (X : not null Opt_Good) return not null Opt_Good;
end Opt_Not_Null_Generic_P;
