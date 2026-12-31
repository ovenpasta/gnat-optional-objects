--  Aspects, pragmas and clauses of "type T is null or <definition>": those
--  that are not about the values are not supported (NS); the others have the
--  errors of a plain type (IL). Lines marked OK are legal.

procedure Opt_Type_Aspect_Reject is
   package P is
      type A is null or range 1 .. 9
        with Size           => 8,                                 --  NS
             Object_Size    => 8,                                 --  NS
             Value_Size     => 8,                                 --  NS
             Alignment      => 1,                                 --  NS
             Atomic,                                              --  NS
             Volatile,                                            --  NS
             Independent,                                         --  NS
             Default_Value  => 3,                                 --  OK
             Read           => Rd,                                --  NS
             Put_Image      => Pi,                                --  NS
             Type_Invariant => A > 1;                             --  NS

      type B is null or (X, Y);
      for B use (1, 2);                                           --  OK
      for B use (1, 3);                                           --  IL
      for B'Size use 8;                                           --  NS
      for B'Read use Rd;                                          --  NS
      pragma Volatile (B);                                        --  NS
      subtype B1 is B;
      for B1 use (1, 2);                                          --  NS

      type C is null or (X, Y);
      C1 : C;
      for C use (1, 2);                                           --  IL
      type D is null or range 1 .. 9;
      D1 : not null D := 1;
      pragma Predicate (D, D /= 3);                               --  IL
      type E is null or delta 0.1 range 0.0 .. 1.0;
      E1 : E;
      for E'Small use 0.1;                                        --  IL

      type F is null or range 1 .. 9;
      for F use (1, 2);                                           --  IL
      type G is null or range 1 .. 9 with Small => 0.1;           --  IL
      type H is null or range 1 .. 9 with Machine_Radix => 10;    --  IL
      type I is null or range 1 .. 9 with Default_Value => 10;    --  IL
      type J is null or range 1 .. 9 with Default_Value => null;  --  IL
      type K is null or range 1 .. 9
        with Default_Value => 1, Default_Value => 2;              --  IL
      type L is null or range 1 .. 9 with Predicate => L;         --  IL
      type M is null or range 1 .. 9 with Predicate => M = null;  --  IL
      type N is null or range 1 .. 9 with Predicate => Undef (N); --  IL
      type O is null or range 1 .. 9
        with Predicate_Failure => "O";                            --  IL
      type Q is null or range 1 .. 9 with Static_Predicate => Q > 2;
      Q1 : Q := Q'First_Valid;                                    --  OK
      Q2 : Q := Q'First;                                          --  IL
      subtype Qn is not null Q;
      type Q3 is array (Qn) of Integer;                           --  IL
   end P;

begin
   null;
end Opt_Type_Aspect_Reject;

--  TEST: error -gnatX0 -gnatf
--  EXPECT: opt_type_aspect_reject.adb:8:14: error: aspect "Size" is not yet supported for a type that includes null
--  EXPECT: opt_type_aspect_reject.adb:9:14: error: aspect "Object_Size" is not yet supported for a type that includes null
--  EXPECT: opt_type_aspect_reject.adb:10:14: error: aspect "Value_Size" is not yet supported for a type that includes null
--  EXPECT: opt_type_aspect_reject.adb:11:14: error: aspect "Alignment" is not yet supported for a type that includes null
--  EXPECT: opt_type_aspect_reject.adb:12:14: error: aspect "Atomic" is not yet supported for a type that includes null
--  EXPECT: opt_type_aspect_reject.adb:13:14: error: aspect "Volatile" is not yet supported for a type that includes null
--  EXPECT: opt_type_aspect_reject.adb:14:14: error: aspect "Independent" is not yet supported for a type that includes null
--  EXPECT: opt_type_aspect_reject.adb:16:14: error: aspect "Read" is not yet supported for a type that includes null
--  EXPECT: opt_type_aspect_reject.adb:17:14: error: aspect "Put_Image" is not yet supported for a type that includes null
--  EXPECT: opt_type_aspect_reject.adb:18:14: error: aspect "Type_Invariant" is not yet supported for a type that includes null
--  EXPECT: opt_type_aspect_reject.adb:22:07: error: duplicate enumeration rep clause ignored
--  EXPECT: opt_type_aspect_reject.adb:23:11: error: representation clause is not yet supported for a type that includes null
--  EXPECT: opt_type_aspect_reject.adb:24:11: error: representation clause is not yet supported for a type that includes null
--  EXPECT: opt_type_aspect_reject.adb:25:24: error: pragma "Volatile" is not yet supported for a type that includes null
--  EXPECT: opt_type_aspect_reject.adb:27:11: error: representation clause is not yet supported for a type that includes null
--  EXPECT: opt_type_aspect_reject.adb:31:07: error: record representation cannot be specified after the type is frozen
--  EXPECT: opt_type_aspect_reject.adb:31:07: error: move the record representation clause before the freeze point at line 30
--  EXPECT: opt_type_aspect_reject.adb:34:07: error: record representation cannot be specified after the type is frozen
--  EXPECT: opt_type_aspect_reject.adb:34:07: error: move the record representation clause before the freeze point at line 33
--  EXPECT: opt_type_aspect_reject.adb:37:07: error: record representation cannot be specified after the type is frozen
--  EXPECT: opt_type_aspect_reject.adb:37:07: error: move the record representation clause before the freeze point at line 36
--  EXPECT: opt_type_aspect_reject.adb:40:11: error: enumeration type required, found type not null "F" defined at line 39
--  EXPECT: opt_type_aspect_reject.adb:41:43: error: small requires an ordinary fixed point type
--  EXPECT: opt_type_aspect_reject.adb:42:43: error: decimal fixed-point type expected for not null "H"
--  EXPECT: opt_type_aspect_reject.adb:43:60: error: aspect "Default_Value" requires static expression
--  EXPECT: opt_type_aspect_reject.adb:43:60: error: expression raises exception, cannot be static (RM 4.9(34))
--  EXPECT: opt_type_aspect_reject.adb:44:60: error: aspect "Default_Value" requires static expression
--  EXPECT: opt_type_aspect_reject.adb:44:60: error: expected type not null "J" defined at line 44
--  EXPECT: opt_type_aspect_reject.adb:44:60: error: found type universal access
--  EXPECT: opt_type_aspect_reject.adb:46:34: error: aspect "Default_Value" for not null "K" previously given at line 46
--  EXPECT: opt_type_aspect_reject.adb:47:56: error: expected type "Standard.Boolean"
--  EXPECT: opt_type_aspect_reject.adb:47:56: error: found type not null "L" defined at line 47
--  EXPECT: opt_type_aspect_reject.adb:48:58: error: invalid operand types for operator "="
--  EXPECT: opt_type_aspect_reject.adb:48:58: error: left operand has type not null "M" defined at line 48
--  EXPECT: opt_type_aspect_reject.adb:48:58: error: right operand has type universal access
--  EXPECT: opt_type_aspect_reject.adb:49:56: error: "Undef" is undefined
--  EXPECT: opt_type_aspect_reject.adb:51:14: error: Predicate_Failure requires previous predicate specification
--  EXPECT: opt_type_aspect_reject.adb:54:17: error: type not null "Q" has predicates, attribute "First" not allowed
--  EXPECT: opt_type_aspect_reject.adb:54:17: error: use attribute First_Valid instead
--  EXPECT: opt_type_aspect_reject.adb:56:25: error: subtype "Qn" has predicate, not allowed as index subtype
--  NOT-EXPECT: NV
--  NOT-EXPECT: opt_type_aspect_reject.adb:15:
--  NOT-EXPECT: opt_type_aspect_reject.adb:21:
--  NOT-EXPECT: opt_type_aspect_reject.adb:53:
--  ERRORS: 40
