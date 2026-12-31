--  What use type and use all type for a type declared with a null inclusion
--  do not make visible, and what is not yet supported (NS)

with Opt_Type_Use_P;
procedure Opt_Type_Use_Reject is
   package P renames Opt_Type_Use_P;
   X : P.I := 3;
   N : P.NI := 5;
   Z : P.E := P.Low;
   W : P.W := 1;
   B : Boolean;
   K : Integer;
begin
   B := N < 6;                                   --  no clause
   X := X + 1;                                   --  no clause
   declare
      use type P.I;
   begin
      B := N < 6;
      B := Z = P.Low;
      B := P.Low < P.High;                       --  E is not in use
      B := W < 6;                                --  W is not in use
      Z := High;                                 --  not use all
      Show (X);                                  --  not use all
   end;
   declare
      use all type P.I;
   begin
      Show (X);
      K := Not_Primitive;                        --  not a primitive of I
      Z := High;                                 --  of E
   end;
   B := N < 6;                                   --  after the clause
   Show (X);                                     --  after the clause
   declare
      generic
         use type P.I;                           --  NS
         D : P.I;
      package G is
      end G;
   begin
      null;
   end;
end Opt_Type_Use_Reject;

--  TEST: error -gnatX0 -gnatf -gnatws
--  WITH: support/opt_type_use_p.ads
--  EXPECT: opt_type_use_reject.adb:14:11: error: operator for type not null "I" defined at opt_type_use_p.ads:2 is not directly visible
--  EXPECT: opt_type_use_reject.adb:14:11: error: use clause would make operation legal
--  EXPECT: opt_type_use_reject.adb:15:11: error: invalid operand types for operator "+"
--  EXPECT: opt_type_use_reject.adb:15:11: error: left operand has type not null "I" defined at opt_type_use_p.ads:2
--  EXPECT: opt_type_use_reject.adb:15:11: error: right operand has type universal integer
--  EXPECT: opt_type_use_reject.adb:20:14: error: operator for type not null "E" defined at opt_type_use_p.ads:3 is not directly visible
--  EXPECT: opt_type_use_reject.adb:20:14: error: use clause would make operation legal
--  EXPECT: opt_type_use_reject.adb:21:18: error: operator for type not null "E" defined at opt_type_use_p.ads:3 is not directly visible
--  EXPECT: opt_type_use_reject.adb:21:18: error: use clause would make operation legal
--  EXPECT: opt_type_use_reject.adb:22:14: error: operator for type "W" defined at opt_type_use_p.ads:13 is not directly visible
--  EXPECT: opt_type_use_reject.adb:22:14: error: use clause would make operation legal
--  EXPECT: opt_type_use_reject.adb:23:12: error: "High" is not visible
--  EXPECT: opt_type_use_reject.adb:23:12: error: non-visible declaration at opt_type_use_p.ads:3
--  EXPECT: opt_type_use_reject.adb:24:07: error: "Show" is not visible
--  EXPECT: opt_type_use_reject.adb:24:07: error: non-visible declaration at opt_type_use_p.ads:9
--  EXPECT: opt_type_use_reject.adb:30:12: error: "Not_Primitive" is not visible
--  EXPECT: opt_type_use_reject.adb:30:12: error: non-visible declaration at opt_type_use_p.ads:11
--  EXPECT: opt_type_use_reject.adb:31:12: error: "High" is not visible
--  EXPECT: opt_type_use_reject.adb:31:12: error: non-visible declaration at opt_type_use_p.ads:3
--  EXPECT: opt_type_use_reject.adb:33:11: error: operator for type not null "I" defined at opt_type_use_p.ads:2 is not directly visible
--  EXPECT: opt_type_use_reject.adb:33:11: error: use clause would make operation legal
--  EXPECT: opt_type_use_reject.adb:34:04: error: "Show" is not visible
--  EXPECT: opt_type_use_reject.adb:34:04: error: non-visible declaration at opt_type_use_p.ads:9
--  EXPECT: opt_type_use_reject.adb:37:20: error: use type clause is not yet supported in a generic formal part for a type that includes null
--  ERRORS: 24
