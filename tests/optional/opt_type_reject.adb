--  Not yet supported (NS) or illegal (IL) for a type declared with a null
--  inclusion: every such line has an error. Lines marked OK are legal.

procedure Opt_Type_Reject is
   package P is
      type A is null or range 1 .. 5 with Size => 8;              --  NS
      type B is null or (X, Y)
        with Default_Value => X,                                  --  OK
             Atomic;                                              --  NS
      type C is null or range 1 .. 5;
      for C'Size use 8;                                           --  NS
      for C'Alignment use 4;                                      --  NS
      type D is null or (X1, Y1);
      for D use (1, 2);                                           --  OK
      type E is null or range 1 .. 5;
      for E use record end record;                                --  NS
      type F is null or range 1 .. 5;
      pragma Atomic (F);                                          --  NS
      pragma Volatile (F);                                        --  NS
      pragma Pack (F);                                            --  NS
      pragma Predicate (F, F /= 3);                               --  OK
      pragma Type_Invariant (F, F /= 3);                          --  NS
      pragma Convention (C, F);                                   --  NS
      pragma Discard_Names (D);                                   --  NS
      type I;
      type I is null or range 1 .. 3;                             --  OK
      type G is private;
      type H (N : Integer) is null or range 1 .. 3;               --  IL
   private
      type G is null or range 1 .. 3;                             --  OK
   end P;

   type T is null or range 1 .. 5;
   subtype S is T range 1 .. 3;
   for S'Size use 8;                                              --  NS
   subtype S2 is T with Object_Size => 32;                        --  NS

   use type P.C;                                                  --  OK
   use all type P.D;                                              --  OK

   type D1 is new T;                                              --  OK
   type D2 is new T range 1 .. 2;                                 --  OK

   function "=" (L, R : T) return Boolean is (True);              --  NS

   X  : T := 3;
   I  : Integer;
   Q  : Boolean;
   N1 : null or T;                                                --  IL
   N2 : null or S;                                                --  IL
   function F1 return null or T is (null);                        --  IL
   procedure P1 (Z : null or P.D) is null;                        --  IL
   B1 : T'Base;                                                   --  NS

   type A1 is array (T) of Integer;                               --  IL
   type R1 (D : T) is null record;                                --  IL

   generic
      type F is new T;                                            --  NS
   package G0 is end G0;

   generic
      type F is private;
   package G1 is
      Z : null or F;
   end G1;
   package I1 is new G1 (T);                                      --  IL

   generic
      type F is (<>);
   package G2 is end G2;
   package I2 is new G2 (T);                                      --  IL

   generic
   package G3 is
      type U is null or range 1 .. 2 with Size => 3;              --  NS
      K : Integer := Integer (U'First);                           --  OK
      Z : null or U;                                              --  IL
   end G3;

begin
   I := Integer (T'First);                                        --  OK
   I := Integer (S'Last);                                         --  OK
   I := T'Pos (X);                                                --  OK
   X := T'Succ (X);                                               --  OK
   X := T'Val (2);                                                --  OK
   X := T'Base (X);                                               --  NS
   for J in T'Range loop null; end loop;                          --  OK
   for J in T loop null; end loop;                                --  IL
   Q := T'Image (X) = "";                                         --  OK
   Q := T'Valid (X);                                              --  NS
end Opt_Type_Reject;

--  TEST: error -gnatX0 -gnatf
--  EXPECT: opt_type_reject.adb:6:43: error: aspect "Size" is not yet supported for a type that includes null
--  EXPECT: opt_type_reject.adb:9:14: error: aspect "Atomic" is not yet supported for a type that includes null
--  EXPECT: opt_type_reject.adb:11:11: error: representation clause is not yet supported for a type that includes null
--  EXPECT: opt_type_reject.adb:12:11: error: representation clause is not yet supported for a type that includes null
--  EXPECT: opt_type_reject.adb:16:11: error: representation clause is not yet supported for a type that includes null
--  EXPECT: opt_type_reject.adb:18:22: error: pragma "Atomic" is not yet supported for a type that includes null
--  EXPECT: opt_type_reject.adb:19:24: error: pragma "Volatile" is not yet supported for a type that includes null
--  EXPECT: opt_type_reject.adb:20:20: error: pragma "Pack" is not yet supported for a type that includes null
--  EXPECT: opt_type_reject.adb:22:30: error: pragma "Type_Invariant" is not yet supported for a type that includes null
--  EXPECT: opt_type_reject.adb:23:29: error: pragma "Convention" is not yet supported for a type that includes null
--  EXPECT: opt_type_reject.adb:24:29: error: pragma "Discard_Names" is not yet supported for a type that includes null
--  EXPECT: opt_type_reject.adb:28:15: error: elementary or array type cannot have discriminants
--  EXPECT: opt_type_reject.adb:35:08: error: representation clause is not yet supported for a type that includes null
--  EXPECT: opt_type_reject.adb:36:25: error: representation clause is not yet supported for a type that includes null
--  EXPECT: opt_type_reject.adb:44:13: error: user-defined equality on optional objects is not yet supported
--  EXPECT: opt_type_reject.adb:49:17: error: null inclusion not allowed for subtype that includes null
--  EXPECT: opt_type_reject.adb:50:17: error: null inclusion not allowed for subtype that includes null
--  EXPECT: opt_type_reject.adb:51:31: error: null inclusion not allowed for subtype that includes null
--  EXPECT: opt_type_reject.adb:52:31: error: null inclusion not allowed for subtype that includes null
--  EXPECT: opt_type_reject.adb:53:09: error: Base attribute is not yet supported for a type that includes null
--  EXPECT: opt_type_reject.adb:55:22: error: discrete type required for index
--  EXPECT: opt_type_reject.adb:56:17: error: discriminants must have a discrete or access type
--  EXPECT: opt_type_reject.adb:59:21: error: derivation from "T" is not yet supported
--  EXPECT: opt_type_reject.adb:67:04: error: instantiation error at line 65
--  EXPECT: opt_type_reject.adb:67:04: error: null inclusion not allowed for subtype that includes null
--  EXPECT: opt_type_reject.adb:72:26: error: expect discrete type in instantiation of "F"
--  EXPECT: opt_type_reject.adb:72:26: error: instantiation abandoned
--  EXPECT: opt_type_reject.adb:76:43: error: aspect "Size" is not yet supported for a type that includes null
--  EXPECT: opt_type_reject.adb:78:19: error: null inclusion not allowed for subtype that includes null
--  EXPECT: opt_type_reject.adb:87:10: error: attribute "Base" is not yet supported for a type that includes null
--  EXPECT: opt_type_reject.adb:89:13: error: expected a discrete type
--  EXPECT: opt_type_reject.adb:89:13: error: found type "T" defined at line 33
--  EXPECT: opt_type_reject.adb:89:13: error: discrete type required for index
--  EXPECT: opt_type_reject.adb:91:10: error: attribute "Valid" is not yet supported for a type that includes null
--  ERRORS: 34
